{
  description = "Dewm's NixOS Flake";

  nixConfig = {
    extra-substituters = [
      "https://nyx-cache.chaotic.cx/"
      "https://hyprland.cachix.org"
      "https://nix-gaming.cachix.org"
      "https://nix-citizen.cachix.org"
      "https://wvhulle.cachix.org"
    ];
    extra-trusted-public-keys = [
      "nyx-cache.chaotic.cx:dJxTrgMC3V3cFfyIiBQDQorG6k1LsqurH/srpMSq7qk="
      "hyprland.cachix.org-1:a7pgxzMz7+chwVL3/pzj6jIBMioiJM7ypFP8PwtkuGc="
      "nix-gaming.cachix.org-1:nbjlureqMbRAxR1gJ/f3hxemL9svXaZF/Ees8vCUUs4="
      "nix-citizen.cachix.org-1:lPMkWc2X8XD4/7YPEEwXKKBg+SVbYTVrAaLA2wQTKCo="
      "wvhulle.cachix.org-1:heXx8DZMiRsKUx6l1TxNoF+Nmtmz66QEdsonQzc1ir0="
    ];
  };

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs?ref=nixos-unstable";
    #nixpkgs.url = "github:nixos/nixpkgs/5dcf5e8";
    chaotic.url = "github:chaotic-cx/nyx/nyxpkgs-unstable"; #CachyOS Kernel & bleeding-edge packages
    nixos-hardware.url = "github:NixOS/nixos-hardware/master"; #Hardware specific fixes
    nix-alien.url = "github:thiagokokada/nix-alien"; #Probably unused now? Nix-LD seems to be better
    nix-software-center.url = "github:snowfallorg/nix-software-center";
    #dolphin-overlay.url = "github:rumboon/dolphin-overlay"; #Fixes dolphin "Open With" menu without KDE-Plasma
    hyprland.url = "github:hyprwm/Hyprland";
    nix-citizen.url = "github:LovingMelody/nix-citizen";
    nix-gaming.url = "github:fufexan/nix-gaming";
    nix-citizen.inputs.nix-gaming.follows = "nix-gaming";
    prefixer.url = "github:wojtmic/prefixer/1.3.8";
    hermes-agent.url = "github:NousResearch/hermes-agent";
    comfyui-nix.url = "github:utensils/comfyui-nix";

    llama-cpp.url = "github:ggml-org/llama.cpp";
    llama-cpp.inputs.nixpkgs.follows = "nixpkgs";

    llama-loop.url = "github:blueswhen/llama.cpp/sensenova-loop";
    llama-loop.inputs.nixpkgs.follows = "nixpkgs";
    
    prism.url = "github:PrismML-Eng/llama.cpp";
    prism.inputs.nixpkgs.follows = "nixpkgs";

    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nix4vscode = {
      url = "github:nix-community/nix4vscode";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    caelestia-shell = {
      url = "github:caelestia-dots/shell";
      #url = "github:caelestia-dots/shell/b334406";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    caelestia-cli = {
      url = "github:caelestia-dots/cli";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nox = {
      url = "github:madsbv/nix-options-search";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nix-search-tv = {
      url = "github:3timeslazy/nix-search-tv";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    yeetmouse = {
      url = "github:Dewm-Bot/YeetMouse-Nix?dir=nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    zen-browser = {
      url = "github:0xc000022070/zen-browser-flake";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    sls-steam = {
      url = "github:AceSLS/SLSsteam";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    jackify = {
      url = "github:keygenesis/Jackify";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    bootvine = {
      url = "git+https://codeberg.org/wvhulle/bootvine";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    kernel-anvil = {
      url = "github:apollosenvy/kernel-anvil";
      flake = false;
    };

    waydroid-nvidia-nix = {
      url = "github:yigexuanmu/waydroid-nvidia-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    #Hyprland plugin repos
    #hyprland-plugins = {
    #  url = "github:hyprwm/hyprland-plugins";
    #  inputs.hyprland.follows = "hyprland";
    #};

    #smw = {
    #  url = "github:Duckonaut/split-monitor-workspaces";
    #  inputs.hyprland.follows = "hyprland";
    #};
    #hyprsplit = {
    #  url = "github:shezdy/hyprsplit";
    #  inputs.hyprland.follows = "hyprland";
    #};
  };

  outputs = inputs@{
    self,
    nixpkgs,
    nixos-hardware,
    chaotic,
    nix-alien,
    zen-browser,
    nix4vscode,
    #dolphin-overlay,
    yeetmouse,
    nix-citizen,
    nix-gaming,
    prefixer,
    llama-cpp,
    llama-loop,
    hermes-agent,
    kernel-anvil,
    prism,
    comfyui-nix,
    ...
  }:
  let
    system = "x86_64-linux";

    globalOverlays = [
        inputs.nix4vscode.overlays.default
        #inputs.dolphin-overlay.overlays.default
        (import ./overlay.nix inputs) # Uncomment if you still use this file
      ];

      sharedModules = [
        inputs.chaotic.nixosModules.default
        inputs.yeetmouse.nixosModules.default
        inputs.home-manager.nixosModules.home-manager
        inputs.bootvine.nixosModules.default
        {
          nixpkgs.overlays = globalOverlays;
          nixpkgs.config.allowUnfree = true;

          # Home Manager Setup
          home-manager.useGlobalPkgs = true;
          home-manager.useUserPackages = true;

          #Backup Old Configs
          home-manager.backupFileExtension = "backup";

          # Binary Cache
          # Build locally (kernel + zfs_cachyos) if the cache is down/unreachable
          nix.settings.trusted-users = [ "root" "dewm" ]; # Lets flake nixConfig (extra-substituters) apply
          nix.settings.fallback = true;
          nix.settings.connect-timeout = 5; # Don't hang long on a dead cache
          nix.settings.substituters = [
          "https://nyx-cache.chaotic.cx/"
          "https://nix-citizen.cachix.org"
          "https://nix-gaming.cachix.org"
          "https://hyprland.cachix.org"
          "https://wvhulle.cachix.org"
          ];
          nix.settings.trusted-public-keys = [
          "nyx-cache.chaotic.cx:dJxTrgMC3V3cFfyIiBQDQorG6k1LsqurH/srpMSq7qk="
          "nix-citizen.cachix.org-1:lPMkWc2X8XD4/7YPEEwXKKBg+SVbYTVrAaLA2wQTKCo="
          "nix-gaming.cachix.org-1:nbjlureqMbRAxR1gJ/f3hxemL9svXaZF/Ees8vCUUs4="
          "hyprland.cachix.org-1:a7pgxzMz7+chwVL3/pzj6jIBMioiJM7ypFP8PwtkuGc="
          "wvhulle.cachix.org-1:heXx8DZMiRsKUx6l1TxNoF+Nmtmz66QEdsonQzc1ir0="
          ];
        }
      ];

    in
  {
    nixosConfigurations = {

      # --- DESKTOP ---
      DewmBox-Nix = nixpkgs.lib.nixosSystem {
        inherit system;
        specialArgs = { inherit  inputs; };
        modules = sharedModules ++ [
          ./dewmbox-conf.nix #Main Entry (Desktop)
          ({ pkgs, config, ... }: {
            home-manager.extraSpecialArgs = { inherit inputs; deviceType = "desktop"; }; #Device Flag
            home-manager.users.dewm = import ./home.nix; #Base Home Manager Config

            boot.kernelPackages = pkgs.linuxPackages_cachyos; #CachyOS Kernel
            boot.zfs.package = pkgs.zfs_cachyos; #Use Chaotic-Nyx ZFS modules
          })
        ];
      };

        # --- LAPTOP-M16 ---
        DewmM16-Nix = nixpkgs.lib.nixosSystem {
          inherit system;
          specialArgs = { inherit inputs; };
          modules = sharedModules ++ [
            ./dewm-m16-conf.nix #Main Entry (Laptop)
            inputs.nixos-hardware.nixosModules.asus-zephyrus-gu603h

            ({ pkgs, config, ... }: {
              home-manager.extraSpecialArgs = { inherit inputs; deviceType = "laptop"; }; #Device Flag
              home-manager.users.dewm = import ./home.nix; #Base Home Manager Config

              boot.kernelPackages = pkgs.linuxPackages_cachyos; #CachyOS Kernel
              boot.zfs.package = pkgs.zfs_cachyos; #Use Chaotic-Nyx ZFS modules

              environment.systemPackages = [ pkgs.sbctl ]; #Secure Boot Signature Software
            })
          ];
        };

        # --- LAPTOP-T14 ---
        DewmT14-Nix = nixpkgs.lib.nixosSystem {
          inherit system;
          specialArgs = { inherit inputs; };
          modules = sharedModules ++ [
            ./dewm-t14-conf.nix #Main Entry (Laptop)
            inputs.nixos-hardware.nixosModules.lenovo-thinkpad-t14-amd-gen2

            ({ pkgs, config, ... }: {
              home-manager.extraSpecialArgs = { inherit inputs; deviceType = "laptop"; }; #Device Flag
              home-manager.users.dewm = import ./home.nix; #Base Home Manager Config

              boot.kernelPackages = pkgs.linuxPackages_cachyos; #CachyOS Kernel
              boot.zfs.package = pkgs.zfs_cachyos; #Use Chaotic-Nyx ZFS modules
              environment.systemPackages = [ pkgs.sbctl ]; #Secure Boot Signature Software
            })
          ];
        };
    };
  };
}
