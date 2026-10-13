{ pkgs, lib, ... }:

{
  # HEVY_KEY from sops secret (decrypted to /run/secrets/hevy_key at system activation)
  programs.bash.initExtra = ''
    export HEVY_KEY="$(cat /run/secrets/hevy_key 2>/dev/null)"
  '';

  # Generate a default SSH keypair on first activation if none exists
  home.activation.generateSshKey = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    if [ ! -f "$HOME/.ssh/id_ed25519" ]; then
      $DRY_RUN_CMD ${pkgs.openssh}/bin/ssh-keygen -t ed25519 -f "$HOME/.ssh/id_ed25519" -N "" -C "mallain@fractal"
    fi
  '';

  # Hermes LLM agent microVM — host-only bridge network, key regenerates on rebuild
  programs.ssh.settings."hermes" = {
    Hostname = "10.0.0.2";
    User = "root";
    IdentityFile = "~/.ssh/id_ed25519";
    StrictHostKeyChecking = "no";
    UserKnownHostsFile = "/dev/null";
  };

  # WirePlumber - set HDMI (Nvidia GPU / DELL U3417W) as default audio output
  # Node name: alsa_output.pci-0000_01_00.1.hdmi-stereo
  home.file.".config/wireplumber/wireplumber.conf.d/99-default-sink.conf".text = ''
    monitor.alsa.rules = [
      {
        matches = [
          {
            node.name = "alsa_output.pci-0000_01_00.1.hdmi-stereo"
          }
        ]
        actions = {
          update-props = {
            priority.session = 2000
          }
        }
      }
    ]
  '';
}
