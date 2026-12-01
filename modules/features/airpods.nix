# modules/features/airpods.nix - BlueZ host settings for AirPods + podsd
{ config, lib, ... }:
with lib;
{
  options.mySystem.airpods = {
    enable = mkEnableOption "BlueZ settings for AirPods (Experimental BLE adverts + no unsolicited reconnect)";
  };

  config = mkIf config.mySystem.airpods.enable {
    hardware.bluetooth.settings = {
      General = {
        # Enables BlueZ BLE advertisement monitoring so podsd can read in-case
        # battery levels while disconnected and auto-connect on ear insertion.
        Experimental = true;
      };
      Policy = {
        # Don't actively page audio devices on boot/wake/BT-reset (prevents stealing
        # AirPods already connected to a phone/Mac; podsd handles intentional connect).
        ReconnectAttempts = mkDefault 0;
      };
    };
  };
}
