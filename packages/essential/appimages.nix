{ config, pkgs, inputs, ... }:

{
    programs.appimage = {
        enable = true;
        binfmt = false;
        # Optional: adds extra libraries if certain AppImages fail to launch
        package = pkgs.appimage-run.override {
            extraPkgs = pkgs: [
                pkgs.icu
                pkgs.libxcrypt-legacy
		pkgs.zstd
            ];
        };
    };

    environment.sessionVariables = {
        XKB_CONFIG_ROOT = "${pkgs.xkeyboard_config}/etc/X11/xkb";
    };
}


