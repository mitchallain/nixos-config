{ pkgs, lib, ... }:

{
  home.packages = with pkgs; [
    blender
  ];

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

  # Register MCP for Blender in Pi (~/.pi/agent/mcp.json) if not already present,
  # keeping mcp.json writable for /mcp toggles and future `pi mcp add` commands.
  home.activation.piBlenderMcp = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    if [ ! -f "$HOME/.pi/agent/mcp.json" ] || ! ${pkgs.jq}/bin/jq -e '.mcpServers.blender' "$HOME/.pi/agent/mcp.json" >/dev/null 2>&1; then
      $DRY_RUN_CMD ${pkgs.llm-agents.pi}/bin/pi mcp add blender \
        --description "Create and manipulate 3D scenes in Blender via MCP" \
        -- uvx mcp-for-blender || true
    fi
  '';

  # Install MCP for Blender addon into Blender's user addons directory if missing
  home.activation.blenderMcpAddon = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    addon_dir="$HOME/.config/blender/${lib.versions.majorMinor pkgs.blender.version}/scripts/addons"
    if [ ! -f "$addon_dir/blender_mcp.py" ]; then
      $DRY_RUN_CMD ${pkgs.uv}/bin/uvx mcp-for-blender install-addon --addons-dir "$addon_dir" || true
    fi
  '';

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
