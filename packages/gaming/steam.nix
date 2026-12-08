{ config, pkgs, inputs, ... }:
{
    #Okay, so if no matter what you do, gamescope isn't working. Toss in this junk:
    #env -u LD_PRELOAD /run/current-system/sw/bin/gamescope -- env LD_PRELOAD="$LD_PRELOAD" %command%

    programs.steam = {
        enable = true;
        extest.enable = true;
        gamescopeSession.enable = true;
        dedicatedServer.openFirewall = true;
        remotePlay.openFirewall = true;
        protontricks.enable = true;
        extraCompatPackages = with pkgs; [
            proton-ge-bin
        ];
        extraPackages = [
            pkgs.gamemode
            pkgs.jdk
            pkgs.mangohud
            pkgs.libkrb5
            pkgs.keyutils
            pkgs.nss
            pkgs.nspr
            pkgs.dbus
        ];
        package = pkgs.steam.override {
            extraEnv = {
                LD_AUDIT = "${
                    inputs.sls-steam.packages.${pkgs.stdenv.hostPlatform.system}.sls-steam
                 }/library-inject.so:${
                     inputs.sls-steam.packages.${pkgs.stdenv.hostPlatform.system}.sls-steam
                 }/SLSsteam.so";
            };
        };
    };

  services.udev.packages = [
    pkgs.game-devices-udev-rules
  ];


    environment.systemPackages = with pkgs; [
        steamtinkerlaunch
        libxcb
        #steamcmd
        protonplus
        evtest
        sdl-jstest
        linuxConsoleTools
        interception-tools
        umu-launcher
        goldberg-emu
        mangohud
        sgdboop
        winetricks
        inputs.prefixer.packages.${pkgs.stdenv.hostPlatform.system}.default
        gamescope-wsi
        me3
        extest
    ];

    programs.gamemode = {
        enable = true;
        enableRenice = true;
        settings = {
            general = {
                renice = 10;
                ioprio = 0;
                inhibit_screensaver = 1;
                # Prevent GameMode from flipping governor back to powersave based on iGPU RAPL readings
                igpu_power_threshold = -1;
            };
            cpu = {
                # Let scx_lavd handle hybrid P-core / E-core placement instead of hard-pinning
                park_cores = "no";
                pin_cores = "no";
            };
        };
    };

    users.users.dewm.extraGroups = [ "gamemode" ];

    programs.gamescope =
    {
        enable = true;
        capSysNice = true;
    };


   hardware.xone.enable = false;

    programs.java.enable = true;


    hardware.steam-hardware.enable = true;

    boot.kernelModules = [ "uinput" ];
}


