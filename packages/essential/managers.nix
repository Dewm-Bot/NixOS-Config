{ config, pkgs, ... }:

{
    environment.systemPackages = with pkgs; [
        monitor
        resources
	xwayland-satellite
    ];

    xdg.portal = {
        enable = true;
        xdgOpenUsePortal = true;
	wlr.enable = true;

        config = {
            common = {
            default = [ "hyprland" "gtk" ];
            };
        };

        extraPortals = [
            pkgs.xdg-desktop-portal-gtk
	    pkgs.xdg-desktop-portal-gnome
        ];
    };

    security.polkit.enable = true;
    
    #move the following junk to home-manager at some point. It has a simple flag you can enable.
    systemd.user.services.hyprpolkitagent = {
    description = "Hyprland Polkit Authentication Agent";
    wantedBy = [ "graphical-session.target" ];
    wants = [ "graphical-session.target" ];
    after = [ "graphical-session.target" ];
    serviceConfig = {
      Type = "simple";
      ExecStart = "${pkgs.hyprpolkitagent}/libexec/hyprpolkitagent";
      Restart = "on-failure";
      RestartSec = 1;
      TimeoutStopSec = 10;
    };
  };
}


