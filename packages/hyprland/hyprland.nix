{ config, pkgs, ... }:
{
    programs.hyprland = {
        enable = true;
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
