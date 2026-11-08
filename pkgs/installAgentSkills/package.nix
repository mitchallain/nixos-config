# Vendored from nixpkgs pkgs/by-name/in/installAgentSkills (not yet backported
# to our stable nixpkgs channel; llm-agents-nix's newer packages require it).
# Remove once our nixpkgs pin includes it upstream.
{ lib, makeSetupHook }:

makeSetupHook {
  name = "install-agent-skills";
  meta = {
    description = "Tools to install Agent skills into the correct directories";
    license = lib.licenses.mit;
  };
} ./setup-hook.sh
