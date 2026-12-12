{ config, pkgs, inputs, self, system, lib, ... }:

{
    security.wrappers.fusermount = {
          source = "${pkgs.fuse3}/bin/fusermount3";
          owner = "root";
          group = "root";
          setuid = true;
        };

    environment.systemPackages = with pkgs; [
        nix-ld
        glibc
        libogg
        #(self.inputs.nix-alien.packages.${system}.default)
        libxml2
        gtk3
        gtk3-x11
        iconv
        glibc_multi
        gobject-introspection
        gnumake
        cmake
        gcc
        libgcc
        clang
        libusb1
        particle-cli
        libusbp
        #swiftshader
        icu
        icu78
        dotnet-aspnetcore_9
        yad
        unzip
        xdotool
        xwininfo
        zstd
        openjdk25
        pkgsi686Linux.glibc
    ];

    systemd.mounts = [
      {
        what = "/run/current-system/sw/bin";
        where = "/home/dewm/.local/current-system-sw-bin";
        type = "none";
        options = "bind,ro";
        wantedBy = [ "multi-user.target" ];
      }
      {
        what = "/run/current-system/sw/share/dotnet";
        where = "/home/dewm/.local/current-system-dotnet";
        type = "none";
        options = "bind,ro";
        wantedBy = [ "multi-user.target" ];
      }
    ];


    programs.nix-ld = {
      enable = true;
      libraries = lib.mkForce (with pkgs; [
        gtk3
        webkitgtk_6_0
        webkitgtk_4_1
        libsoup_3
        libepoxy
        #cxxtools
        sdl3
        sdl3-ttf
        sdl3-net
        sdl3-image
        sdl3-mixer
        libGL
        #libz
        zlib
        #swiftshader
        zstd
        libgbm
        cxxopts
        xdg-utils-cxx
        gnumake
        cmake
        gcc
        libgcc
        libgccjit
        gtk3-x11
        mono5
        # msbuild
        libbsd
        libx11
        gperftools
        libxml2
        protobuf
        libxkbfile
        gfxstream
        abseil-cpp
        pulseaudio
        glib
        libcxx
        mesa
        SDL
        SDL2
        SDL2_image
        SDL2_mixer
        SDL2_ttf
        SDL_image
        SDL_mixer
        SDL_ttf
        alsa-lib
        at-spi2-atk
        at-spi2-core
        atk
        bzip2
        cairo
        cups
        curlWithGnuTls
        dbus
        dbus-glib
        desktop-file-utils
        e2fsprogs
        expat
        flac
        fontconfig
        freeglut
        freetype
        fribidi
        fuse2
        fuse3
        gdk-pixbuf
        glew_1_10
        glib
        gmp
        gst_all_1.gst-plugins-base
        gst_all_1.gst-plugins-ugly
        gst_all_1.gstreamer
        harfbuzz
        icu
        keyutils.lib
        libcaca
        libcanberra
        libcap
        libclang.lib
        libdbusmenu
        libdrm
        libgcrypt
        libgpg-error
        libidn
        libjack2
        libjpeg
        libmikmod
        libogg
        libpng
        libpulseaudio
        librsvg
        libsamplerate
        libthai
        libtheora
        libtiff
        libudev0-shim
        libusb1
        libusbp
        libusb-compat-0_1
        libuuid
        libvorbis
        libvpx
        libxcrypt-legacy
        libxkbcommon
        libxml2
        mesa
        nspr
        nss
        openssl
        p11-kit
        pango
        pixman
        python3
        speex
        stdenv.cc.cc
        tbb
        udev
        vulkan-loader
        wayland
        libICE
        libSM
        libxcomposite
        libxcursor
        libxdamage
        libxext
        libxfixes
        libxft
        libxi
        libxinerama
        libxmu
        libxrandr
        libxrender
        libxt
        libxtst
        libxxf86vm
        libpciaccess
        libxcb
        xcbutil
        xcbutilimage
        xcbutilkeysyms
        xcbutilrenderutil
        xcbutilwm
        xkeyboardconfig
        xz
        zlib
    ]);
  };

environment.sessionVariables = {
  DOTNET_ROOT = "${pkgs.dotnet-aspnetcore_9}/share/dotnet/";
};

  systemd.tmpfiles.rules = [
    "L+ /lib - - - - ${pkgs.pkgsi686Linux.glibc}/lib"
  ];

}


