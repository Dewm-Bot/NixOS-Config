{ config, pkgs, inputs, lib, ... }:

let
    sunshineResize = pkgs.writeShellScriptBin "sunshine-resize" ''
        set -euo pipefail
        W="''${1:-''${SUNSHINE_CLIENT_WIDTH:-1920}}"
        H="''${2:-''${SUNSHINE_CLIENT_HEIGHT:-1080}}"
        FPS="''${3:-''${SUNSHINE_CLIENT_FPS:-60}}"

        [[ "$W" =~ ^[1-9][0-9]*$ ]] || W=1920
        [[ "$H" =~ ^[1-9][0-9]*$ ]] || H=1080
        [[ "$FPS" =~ ^[1-9][0-9]*$ ]] || FPS=60

        exec ${pkgs.wlr-randr}/bin/wlr-randr --output HEADLESS-1 --custom-mode "''${W}x''${H}@''${FPS}Hz"
        '';

    sunshineHeadlessSession = pkgs.writeShellScriptBin "sunshine-headless-session" ''
        set -euo pipefail
        export PATH="$HOME/.local/bin:$PATH"

        BG_PIDS=()
        cleanup() {
            for pid in "''${BG_PIDS[@]}"; do
                kill "$pid" 2>/dev/null || true
            done
        }
        trap cleanup EXIT INT TERM

        ${sunshineResize}/bin/sunshine-resize 1920 1080 60 || true

        ${pkgs.swaybg}/bin/swaybg -o HEADLESS-1 -c 1e2430 &
        BG_PIDS+=($!)

        if [ -f "$HOME/.config/labwc-headless/waybar-config.jsonc" ]; then
            ${pkgs.waybar}/bin/waybar \
                -c "$HOME/.config/labwc-headless/waybar-config.jsonc" \
                -s "$HOME/.config/labwc-headless/waybar-style.css" &
            BG_PIDS+=($!)
        fi

        sleep 0.5
        exec /run/wrappers/bin/sunshine
    '';

    sunshineHeadless = pkgs.writeShellScriptBin "sunshine-headless" ''
        set -euo pipefail

        if ! ${pkgs.pulseaudio}/bin/pactl list short sinks 2>/dev/null | ${pkgs.gawk}/bin/awk '{print $2}' | ${pkgs.gnugrep}/bin/grep -qx 'sunshine-virtual-sink'; then
            ${pkgs.pulseaudio}/bin/pactl load-module module-null-sink sink_name=sunshine-virtual-sink sink_properties=device.description=Sunshine-Virtual-Sink >/dev/null 2>&1 || true
        fi

        RENDER_DEV=""
        if [ -r /dev/dri/renderD128 ]; then
            RENDER_DEV="/dev/dri/renderD128"
        else
            for dev in /dev/dri/renderD*; do
                if [ -r "$dev" ]; then
                    RENDER_DEV="$dev"
                    break
                fi
            done
        fi

        unset DISPLAY WAYLAND_DISPLAY

        export WLR_BACKENDS=headless,libinput
        export LIBSEAT_BACKEND=noop
        export WLR_RENDERER=gles2
        if [ -n "$RENDER_DEV" ]; then
            export WLR_RENDER_DRM_DEVICE="$RENDER_DEV"
        fi
        export WLR_HEADLESS_OUTPUTS=1
        export XDG_CURRENT_DESKTOP=labwc:wlroots
        export XDG_SESSION_TYPE=wayland
        export XDG_SESSION_DESKTOP=labwc
        export XCURSOR_SIZE=24
        export QT_QPA_PLATFORM="wayland;xcb"
        export MOZ_ENABLE_WAYLAND=1

        exec ${pkgs.labwc}/bin/labwc -V -C "$HOME/.config/labwc-headless" -S ${sunshineHeadlessSession}/bin/sunshine-headless-session
    '';

    sunshineSinkCleanup = pkgs.writeShellScriptBin "sunshine-sink-cleanup" ''
        set -euo pipefail

        ${pkgs.pulseaudio}/bin/pactl list short modules 2>/dev/null \
            | ${pkgs.gawk}/bin/awk '$2 == "module-null-sink" && $0 ~ /sink_name=sunshine-virtual-sink/ { print $1 }' \
            | while read -r mod_id; do
                ${pkgs.pulseaudio}/bin/pactl unload-module "$mod_id" >/dev/null 2>&1 || true
            done
    '';

    sunshineCtl = pkgs.writeShellScriptBin "sunshine-ctl" ''
        set -euo pipefail

        UNIT="sunshine-headless.service"
        cmd="''${1:-}"
        shift || true

        case "$cmd" in
            start|stop|restart)
                exec systemctl --user "$cmd" "$UNIT"
                ;;
            status)
                exec systemctl --user status "$UNIT" --no-pager "$@"
                ;;
            logs)
                exec journalctl --user -u "$UNIT" -n 50 --no-pager "$@"
                ;;
            *)
                echo "Usage: sunshine-ctl {start|stop|restart|status|logs}" >&2
                exit 1
                ;;
        esac
    '';
in
{
    services.sunshine = {
        enable = true;
        autoStart = false;
        capSysAdmin = true;
        openFirewall = true;
    };

    # Allow user-space Sunshine to create virtual mouse/keyboard devices via uinput
    services.udev.extraRules = ''
    KERNEL=="uinput", SUBSYSTEM=="misc", TAG+="uaccess", OPTIONS+="static_node=uinput", GROUP="input", MODE="0660"
    '';

    services.avahi = {
        enable = true;
        nssmdns4 = true;
        publish = {
            enable = true;
            addresses = true;
            userServices = true;
        };
    };

    # Prevent WirePlumber from saving/restoring an attenuated capture volume on Sunshine's input stream
    services.pipewire.wireplumber.extraConfig."51-sunshine-audio" = {
        "stream.rules" = [
            {
                matches = [
                    {
                        "application.name" = "sunshine";
                    }
                ];
                actions = {
                    update-props = {
                        "state.restore-props" = false;
                    };
                };
            }
        ];
    };

    # Prevent Sunshine virtual input devices from leaking into SDDM/X11 on tty1
    services.xserver.inputClassSections = [
        ''
            Identifier "Ignore Sunshine virtual input on X11"
            MatchProduct "libvirtualhid|Sunshine"
            Option "Ignore" "on"
        ''
    ];

    # Allow the headless streaming user service to run without an active local login
    users.users.dewm.linger = true;

    systemd.user.services.sunshine-headless = {
        description = "Headless labwc + Sunshine streaming session";
        after = [ "pipewire-pulse.service" ];
        wants = [ "pipewire-pulse.service" ];
        serviceConfig = {
            ExecStart = "${sunshineHeadless}/bin/sunshine-headless";
            ExecStopPost = "${sunshineSinkCleanup}/bin/sunshine-sink-cleanup";
            Restart = "on-failure";
            RestartSec = "5s";
            KillMode = "control-group";
        };
    };

    environment.systemPackages = with pkgs; [
        moonlight-qt
        labwc
        wlr-randr
        swaybg
        grim
        sunshineResize
        sunshineHeadlessSession
        sunshineHeadless
        sunshineCtl
    ];
}
