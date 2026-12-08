{ config, pkgs, inputs, ... }:
{


    # The Hyprland flake no longer ships a NixOS module; use the nixpkgs
    # module and point it at the upstream flake's packages instead.
    programs.hyprland = {
        enable = true;
        package = inputs.hyprland.packages.${pkgs.stdenv.hostPlatform.system}.hyprland;
        portalPackage = inputs.hyprland.packages.${pkgs.stdenv.hostPlatform.system}.xdg-desktop-portal-hyprland;
        xwayland.enable = true;
        withUWSM = true;
    };

    environment.systemPackages = with pkgs; [
        hyprlock
        hyprpaper
        hyprshot
        brightnessctl
        wofi
        rofi
        hyprpolkitagent
        grimblast
        ashell
        waypaper
        ironbar
        nwg-panel
        nwg-drawer
    ];

}
