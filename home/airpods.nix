# home/airpods.nix - Pods (podsd) AirPods user daemon & 64 kHz AAP PipeWire mic
{ pods }:
{
  config,
  lib,
  pkgs-unstable,
  ...
}:
let
  cfg = config.myHome.airpods;
  podsPkg = (pkgs-unstable.callPackage "${pods}/packaging/nix/package.nix" { }).overrideAttrs (old: {
    # pods Cargo.toml declares rust-version = "1.100" while nixpkgs-unstable
    # ships 1.99.1; self-retires once nixpkgs-unstable reaches rustc 1.100+.
    cargoBuildFlags =
      (old.cargoBuildFlags or [ ])
      ++ lib.optional (lib.versionOlder pkgs-unstable.rustc.version "1.100") "--ignore-rust-version";
  });
in
{
  imports = [ pods.homeManagerModules.default ];

  options.myHome.airpods = {
    enable = lib.mkEnableOption "Pods (podsd) AirPods user daemon and 64 kHz AAP PipeWire microphone";
    suppressTray = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = "Set PODS_TRAY=0 on podsd.service (use when a desktop shell like Lattice Shell owns the UI).";
    };
  };

  config = lib.mkIf cfg.enable {
    services.pods = {
      enable = true;
      package = podsPkg;
    };

    # pods' upstream Home Manager module installs podsd.service via xdg.configFile
    # directly rather than systemd.user.services; use a drop-in to avoid collisions.
    xdg.configFile."systemd/user/podsd.service.d/no-tray.conf" = lib.mkIf cfg.suppressTray {
      text = ''
        [Service]
        Environment=PODS_TRAY=0
      '';
    };
  };
}
