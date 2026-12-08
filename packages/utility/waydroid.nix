{ config, pkgs, inputs, lib, ... }:

{
  imports = [
    inputs.waydroid-nvidia-nix.nixosModules.waydroid-nvidia
  ];

  services.waydroid-nvidia = {
    enable = true;
    package = inputs.waydroid-nvidia-nix.packages.${pkgs.stdenv.hostPlatform.system}.waydroid-nvidia-full;
    mode = "nvidia-prolapse"; # disables the unused wd-venus background user service

    # Optional flags passed to `sudo waydroid-nvidia-setup`:
    # nativeGl = "off";         # "on" | "off"
    # refreshRate = 165;
  };

  # Don't start waydroid-container at boot; start/stop on demand via wd-start / wd-stop
  systemd.services.waydroid-container.wantedBy = lib.mkForce [ ];

  # Clipboard sharing between host Wayland and Waydroid, plus e2fsprogs (debugfs)
  # needed by `waydroid upgrade -o` / `waydroid-script` in nvidia-prolapse mode
  environment.systemPackages = with pkgs; [
    wl-clipboard
    e2fsprogs
  ];
}
