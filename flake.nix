{
  description = "naps62's nix config";

  nixConfig = {
    experimental-features = [
      "nix-command"
      "flakes"
    ];
  };

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
    systems.url = "github:nix-systems/default-linux";
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nvchad4nix = {
      url = "github:nix-community/nix4nvchad";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.nvchad-starter.follows = "nvchad-starter";
    };
    nvchad-starter = {
      url = "git+https://git.naps.pt/naps62/nvim-config.git";
      flake = false;
    };
    foundry = {
      url = "github:shazow/foundry.nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    hardware = {
      url = "github:NixOS/nixos-hardware/master";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    # Declarative disk partitioning, used for fw's install.
    disko = {
      url = "github:nix-community/disko";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    # Workspace overview plugin source, newer than nixpkgs' hyprspace. Built
    # against nixpkgs' Hyprland in home/common/programs/hyprland/switching.nix.
    hyprspace = {
      url = "github:KZDKM/Hyprspace";
      flake = false;
    };
    # Catppuccin ports for apps we don't hand-theme (fuzzel, mako, ...).
    catppuccin = {
      url = "github:catppuccin/nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    spicetify-nix = {
      url = "github:Gerg-L/spicetify-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    claude-code = {
      url = "github:sadjow/claude-code-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    # Pinned to the tag, and pins its own nixpkgs — it is a verified Rust build.
    # Bump deliberately, not via `flake update`.
    # Semantic-diff tool rev calls via REV_SEM_BIN. NOT nixpkgs' `sem`, which is
    # the unrelated Semaphore CI cli.
    sem.url = "github:Ataraxy-Labs/sem/v0.26.0";
    # Claude Code + Codex skills, commands, hooks and CLAUDE.md fragments.
    agent-skills.url = "git+https://git.naps.pt/yolo/agent-skills.git";
    # Always-on local code review server. Follows nixpkgs, unlike the Rust
    # inputs above: it is a plain node bundle, and a second nixpkgs would put a
    # second node 26 in the closure for nothing.
    rev = {
      url = "git+https://git.naps.pt/yolo/rev.git";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    # Declarative flatpak remotes and packages; nixpkgs' services.flatpak only
    # exposes `enable`. Has no nixpkgs input to follow.
    nix-flatpak.url = "github:gmodena/nix-flatpak/?ref=latest";
    # SteamOS gaming-mode session (gamescope + Steam Deck UI) for konishi.
    # Its NixOS module applies an overlay that swaps in its own steam,
    # gamescope and mangohud, so only import it on hosts that want that.
    jovian = {
      url = "github:Jovian-Experiments/Jovian-NixOS";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    # NapsSlicer (PrusaSlicer 3.0 fork). Not cached anywhere, so every host that installs
    # it compiles it (~20 min on yolo). Test a local checkout without pushing:
    #   nh home switch . -- --override-input slicer ~/tea/slicer
    slicer = {
      url = "git+https://git.naps.pt/yolo/slicer.git?ref=main";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    # Hot corners. Patched in home/common/programs/hyprland for Hyprland 0.57.
    waygaps = {
      url = "github:Ind-E/waygaps";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    # Nous Research's Hermes Agent: CLI and Home Manager module. Pinned to a
    # release tag because main moves several times an hour. Keeps its own
    # nixpkgs: its packaging patches nixpkgs' patchelf and breaks on ours.
    hermes-agent = {
      url = "github:NousResearch/hermes-agent/v0.23.5";
      inputs.home-manager.follows = "home-manager";
    };
    nix-index-database = {
      url = "github:nix-community/nix-index-database";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    {
      self,
      systems,
      nixpkgs,
      home-manager,
      ...
    }@inputs:
    let
      inherit (self) outputs;
      localPackages = import ./overlays;
      pkgsFor = nixpkgs.lib.genAttrs (import systems) (
        system:
        import nixpkgs {
          inherit system;
          config.allowUnfree = true;
          config.android_sdk.accept_license = true;
          overlays = [
            inputs.foundry.overlay
            # Upstream forge/cast binaries link libudev; foundry.nix doesn't provide it yet.
            (final: prev: {
              foundry-bin = prev.foundry-bin.overrideAttrs (o: {
                buildInputs = (o.buildInputs or [ ]) ++ [ final.udev ];
              });
            })
            localPackages
          ];
        }
      );

      site = import ./lib/site.nix;
      hosts = nixpkgs.lib.mapAttrs (name: h: site.hostDefaults // h // { inherit name; }) site.hosts;

      mkNixOS =
        host:
        nixpkgs.lib.nixosSystem {
          modules = [
            ./hosts/${host.name}
          ];
          specialArgs = {
            inherit
              inputs
              outputs
              site
              host
              ;
          };
        };

      mkHome =
        host:
        home-manager.lib.homeManagerConfiguration {
          pkgs = pkgsFor.${host.system};
          modules = [
            ./home/${host.name}
          ];
          extraSpecialArgs = {
            inherit
              inputs
              outputs
              self
              site
              host
              ;
          };
        };
    in
    {
      # Both sets come from the host table in lib/site.nix.
      nixosConfigurations = nixpkgs.lib.mapAttrs (_: mkNixOS) hosts;

      # Named "<user>@<host>" so `nh home switch` auto-detects them
      # (nh home tries "$USER@$(hostname)", not the bare hostname).
      homeConfigurations = nixpkgs.lib.mapAttrs' (
        name: host: nixpkgs.lib.nameValuePair "${site.user}@${name}" (mkHome host)
      ) hosts;

      # Everything in ./overlays, buildable on its own: `nix build .#pi`.
      packages = nixpkgs.lib.genAttrs (import systems) (
        system:
        nixpkgs.lib.genAttrs (builtins.attrNames (localPackages null null)) (name: pkgsFor.${system}.${name})
      );

      # `nix flake check --no-build` evaluates every host's system and home
      # config; CI runs exactly that.
      checks = nixpkgs.lib.genAttrs (import systems) (
        system:
        nixpkgs.lib.concatMapAttrs (
          name: host:
          nixpkgs.lib.optionalAttrs (host.system == system) {
            "${name}-system" = self.nixosConfigurations.${name}.config.system.build.toplevel;
            "${name}-home" = self.homeConfigurations."${site.user}@${name}".activationPackage;
          }
        ) hosts
      );

      devShells =
        let
          forEachSystem = nixpkgs.lib.genAttrs [
            "x86_64-linux"
            "aarch64-linux"
          ];
          forEachPkg = f: forEachSystem (sys: f pkgsFor.${sys});
        in
        forEachPkg (pkgs: import ./shell.nix { inherit pkgs; });
    };
}
