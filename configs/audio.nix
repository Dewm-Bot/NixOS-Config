{ config, pkgs, ... }:

let
  # Keep 256-sample default quantum on desktop (DewmBox-Nix, hostname "nixos")
  # for low-latency audio interfaces, and 512 on laptops to prevent EasyEffects/Bluetooth xruns.
  isDesktop = config.networking.hostName == "nixos";
  defaultQuantum = if isDesktop then 256 else 512;
  defaultLatency = "${toString defaultQuantum}/48000";
in
{
  boot.kernelParams = [ "preempt=full" ];

  # Enable sound with pipewire.
  services.pulseaudio.enable = false;
  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
    # jack.enable is deprecated as it introduces global impurity via LD_LIBRARY_PATH.
    # Use pw-jack from pkgs.pipewire.jack where necessary instead.

#    extraConfig.pipewire."91-sunshine-sink" = {
#      "context.objects" = [
#        {
#          factory = "adapter";
#          args = {
#            "factory.name" = "support.null-audio-sink";
#            "node.name" = "sunshine-virtual-sink"; # The name you'll use in Sunshine
#            "node.description" = "Sunshine Virtual Audio Sink";
#            "media.class" = "Audio/Sink";
#            "audio.position" = "FL,FR";
#            "node.latency" = "512/48000";
#            "audio.min-latency" = "128/48000";
#            "audio.max-latency" = "1024/48000";
#            "node.pause-on-idle" = false;
#            "resample.quality" = "1";
#            "audio.rate" = "48000";
#            "audio.channels" = "2";
#            "clock.min-quantum" = "128"
#            "clock.max-quantum" = "1024"
#          };
#        }
#      ];
#    };
  };

  services.pipewire.extraConfig.pipewire."92-low-latency" = {
    "context.properties" = {
      "default.clock.rate" = 48000;
      "default.allowed-rates" = [ 48000 192000 ];
      "default.clock.quantum" = defaultQuantum;
      "default.clock.min-quantum" = 128;
      "default.clock.max-quantum" = 2048;
      "node.latency" = defaultLatency;
      "audio.min-latency" = "128/48000";
      "audio.max-latency" = "2048/48000";
      "node.pause-on-idle" = false;
      "audio.rate" = "48000";
      "clock.min-quantum" = "128";
      "clock.max-quantum" = "2048";
      "api.acp.auto-profile" = true;
      "api.acp.auto-port" = true;
    };
  };

  services.pipewire.extraConfig.pipewire-pulse."92-low-latency" = {
    "pulse.properties" = {
      "pulse.min.req" = "128/48000";
      "pulse.default.req" = defaultLatency;
      "pulse.max.req" = "2048/48000";
      "pulse.min.quantum" = "128/48000";
      "pulse.max.quantum" = "2048/48000";
    };
  };

  services.pipewire.extraConfig.client."92-low-latency" = {
    "stream.properties" = {
      "node.latency" = defaultLatency;
      "resample.quality" = 1;
    };
  };

  # Bluetooth: avoid the high-bitrate aptX HD/FastStream codecs, which drop
  # out when Wi-Fi shares the 2.4 GHz band. aptX is the default (lower latency
  # than AAC); aptX LL is selectable by hand; AAC/SBC-XQ are fallbacks.
  services.pipewire.wireplumber.extraConfig."51-bluez-stable" = {
    "monitor.bluez.properties" = {
      "bluez5.enable-sbc-xq" = true;
      "bluez5.codecs" = [ "aptx" "aptx_ll" "aac" "sbc_xq" "sbc" ];
    };
    "monitor.bluez.rules" = [
      {
        matches = [ { "node.name" = "~bluez_output.*"; } ];
        actions.update-props = {
          # larger buffer = survives radio interference; don't suspend the link
          "node.latency" = "1024/48000";
          "session.suspend-timeout-seconds" = 0;
          "priority.session" = 3000;
        };
      }
    ];
  };

  # Keep the Bluetooth USB controller from being runtime-suspended
  services.udev.extraRules = ''
    ACTION=="add|change", SUBSYSTEM=="usb", ATTR{idVendor}=="8087", ATTR{idProduct}=="0033", TEST=="power/control", ATTR{power/control}="on"
  '';

  environment.systemPackages = [
    pkgs.pavucontrol
    pkgs.pipewire.jack # pw-jack wrapper
  ];

}
