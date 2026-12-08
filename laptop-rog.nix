{ config, pkgs, lib,  ... }:

{
    boot.kernelParams = [
        "i915.enable_dpcd_backlight=1"
        "nvidia-drm.modeset=1"
        "nvidia-drm.fbdev=1"
        "nova.disable=1"
        "nvidia.NVreg_RegistryDwords=RMUseSwI2c=0x01"
    ];

    hardware.nvidia.modesetting.enable = true;
    hardware.graphics.enable32Bit = true;
    services.supergfxd.enable = true;
    systemd.services.supergfxd.path = [ pkgs.pciutils ];

    # Load NVIDIA DRM modules in Stage 2 (after initrd asus-thermal-target)
    # so card2/fb0 is ready before SDDM starts.
    boot.kernelModules = [ "nvidia" "nvidia_modeset" "nvidia_uvm" "nvidia_drm" ];

    boot.blacklistedKernelModules = [
        "nova"
        "nova_core"
        "nova_drm"
        "nouveau"
    ];

    services.asusd.enable = true;

    services.tlp.enable = false;

    boot.kernel.sysctl = { 
        "vm.watermark_boost_factor" = 0;
        "vm.watermark_scale_factor" = 125;
        "vm.dirty_bytes" = 268435456;
        "vm.dirty_background_bytes" = 134217728;
        "vm.page-cluster" = 0;
        "vm.vfs_cache_pressure" = 50;
    };

    # XFS journal buffer and NVMe latency tuning
    fileSystems."/".options = [ "logbufs=8" "logbsize=256k" ];

    services.udev.extraRules = ''
      ACTION=="add|change", SUBSYSTEM=="block", ENV{DEVTYPE}=="disk", KERNEL=="nvme[0-9]*n[0-9]*", ATTR{queue/rotational}=="0", ATTR{queue/scheduler}="adios"
    '';

    hardware.nvidia.prime = {
       offload = {
          enable = true;
          enableOffloadCmd = true;
    };
          intelBusId = "PCI:0:2:0";
          nvidiaBusId = "PCI:1:0:0";
    };

    
    hardware.cpu.intel.updateMicrocode = lib.mkDefault config.hardware.enableRedistributableFirmware;

    hardware.graphics.extraPackages = with pkgs; [ intel-media-driver ];

    services.power-profiles-daemon.enable = false;

    # Intel DPTF / thermal management (runs thermald --adaptive by default)
    services.thermald.enable = true;

    # Enable Intel HWP dynamic boost for faster single-thread / I/O-interactive ramp-up
    systemd.tmpfiles.rules = [
      "w /sys/devices/system/cpu/intel_pstate/hwp_dynamic_boost - - - - 1"
    ];

    # Hybrid P-core / E-core aware sched_ext scheduler (autopilot mode adapts without fighting asusd)
    services.scx-loader = {
      enable = true;
      config = {
        default_sched = "scx_lavd";
        default_mode = "Auto";
      };
    };

    # CPU power/frequency diagnostic tools (use standard linuxPackages so they stay cached in cache.nixos.org)
    environment.systemPackages = [
      pkgs.linuxPackages.turbostat
      pkgs.linuxPackages.cpupower
    ];

    hardware.nvidia.dynamicBoost.enable = true;

    boot.extraModprobeConfig = ''
        options snd-hda-intel power_save=0 power_save_controller=N
    '';

    # Proxy PPD requests through tuned to asusd without applying stock tuned CPU/ACPI/audio plugins
    services.tuned = {
      enable = true;
      ppdSupport = true;
      # Do NOT override settings.profile_dirs — NixOS defaults it to /etc/tuned/profiles
      # where services.tuned.profiles.* are generated.

      profiles = {
        "asus-performance" = {
          main = { summary = "ASUS Performance Proxy"; };
          script = {
            script = "${pkgs.writeShellScript "asus-perf.sh" ''
              if [ "$1" = "start" ]; then
                export DBUS_SYSTEM_BUS_ADDRESS=unix:path=/run/dbus/system_bus_socket
                ${pkgs.asusctl}/bin/asusctl profile set Performance
              fi
            ''}";
          };
        };

        "asus-balanced" = {
          main = { summary = "ASUS Balanced Proxy"; };
          script = {
            script = "${pkgs.writeShellScript "asus-bal.sh" ''
              if [ "$1" = "start" ]; then
                export DBUS_SYSTEM_BUS_ADDRESS=unix:path=/run/dbus/system_bus_socket
                ${pkgs.asusctl}/bin/asusctl profile set Balanced
              fi
            ''}";
          };
        };

        "asus-quiet" = {
          main = { summary = "ASUS Quiet Proxy"; };
          script = {
            script = "${pkgs.writeShellScript "asus-quiet.sh" ''
              if [ "$1" = "start" ]; then
                export DBUS_SYSTEM_BUS_ADDRESS=unix:path=/run/dbus/system_bus_socket
                ${pkgs.asusctl}/bin/asusctl profile set Quiet
              fi
            ''}";
          };
        };
      };

      recommend = {
        "asus-balanced" = { };
      };

      ppdSettings = {
        main = {
          default = "balanced";
          # Let asusd own AC/battery profile switching so tuned-ppd does not race
          # with asusd or fall back to stock balanced-battery on unplug.
          battery_detection = false;
        };
        profiles = {
          performance = "asus-performance";
          balanced    = "asus-balanced";
          power-saver = "asus-quiet";
        };
        battery = {
          balanced = "asus-balanced";
        };
      };
    };

  # Ensure asusd is on D-Bus before tuned or tuned-ppd run asusctl proxy scripts.
  # Acyclic order: nvidia-powerd -> asusd -> tuned -> tuned-ppd -> nvidia-powerd-refresh
  systemd.services.tuned = {
    after = [ "asusd.service" ];
  };

  systemd.services.tuned-ppd = {
    after = [ "tuned.service" "asusd.service" ];
    requires = [ "tuned.service" ];
  };

  # Upstream asusd.service already declares After=nvidia-powerd.service, so
  # ordering nvidia-powerd after asusd creates a boot-time cycle that causes
  # systemd to drop asusd.service. Instead, keep the boot DAG acyclic and
  # refresh nvidia-powerd once asusd and tuned-ppd have finished applying the
  # Performance ACPI table.
  systemd.services.nvidia-powerd = {
    serviceConfig = {
      ExecStartPre = "${pkgs.coreutils}/bin/sleep 3";
    };
  };

  systemd.services.nvidia-powerd-refresh = {
    description = "Restart nvidia-powerd after asusd and tuned-ppd apply ACPI tables";
    after = [ "asusd.service" "tuned-ppd.service" "nvidia-powerd.service" ];
    wants = [ "asusd.service" "tuned-ppd.service" "nvidia-powerd.service" ];
    wantedBy = [ "multi-user.target" ];
    serviceConfig = {
      Type = "oneshot";
      ExecStart = "${pkgs.systemd}/bin/systemctl try-restart --no-block nvidia-powerd.service";
    };
  };

  # Keep bootvine active until Stage 2 finishes, then stop it synchronously so
  # it cannot yank the active VT back to tty12 while SDDM/labwc claim VT 1.
  systemd.services.display-manager.serviceConfig.ExecStartPre = lib.mkIf config.services.bootvine.enable [
    "-${pkgs.systemd}/bin/systemctl stop bootvine.service"
  ];

}


