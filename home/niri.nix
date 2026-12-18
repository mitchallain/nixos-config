# home/niri.nix - Niri compositor user configuration
{
  config,
  pkgs,
  lib,
  ...
}:

let
  cfg = config.niriConfig;
  defaultWallpaper = pkgs.fetchurl {
    url = "https://w.wallhaven.cc/full/o3/wallhaven-o3r9p7.png";
    sha256 = "sha256-IN1+5sIyuSOEilxsq/v5gxsSdCYCT3ZGrp0IzY64ICo=";
  };
  # llm-agents.handy only ships x86_64-linux on Linux (upstream .deb artifact).
  hasHandy = pkgs.stdenv.hostPlatform.isx86_64;
  handyWrapped = pkgs.symlinkJoin {
    name = "handy-wrapped";
    paths = [ pkgs.llm-agents.handy ];
    buildInputs = [ pkgs.makeWrapper ];
    postBuild = ''
      wrapProgram $out/bin/handy \
        --set HANDY_DISABLE_UPDATER 1 \
        --set WEBKIT_DISABLE_DMABUF_RENDERER 1 \
        --prefix PATH : ${
          lib.makeBinPath [
            pkgs.wtype
            pkgs.wl-clipboard
          ]
        } \
        --prefix XDG_DATA_DIRS : "${pkgs.gsettings-desktop-schemas}/share/gsettings-schemas/${pkgs.gsettings-desktop-schemas.name}:${pkgs.gtk3}/share/gsettings-schemas/${pkgs.gtk3.name}:${pkgs.hicolor-icon-theme}/share"
    '';
  };

  caffeineToggle = pkgs.writeShellScriptBin "caffeine-toggle" ''
    if pgrep -x swayidle > /dev/null; then
      pkill swayidle
    else
      swayidle -w timeout 300 "${cfg.lockCommand}" ${lib.optionalString cfg.powerOffMonitorsOnLock ''timeout 310 "niri msg action power-off-monitors" resume "niri msg action power-on-monitors" ''}before-sleep "${cfg.lockCommand}" lock "${cfg.lockCommand}" &
    fi
    pkill -RTMIN+8 waybar
  '';
in

{
  options.niriConfig = {
    wallpaper = lib.mkOption {
      type = lib.types.path;
      default = defaultWallpaper;
      description = "Wallpaper image passed to swaybg.";
    };
    lockCommand = lib.mkOption {
      type = lib.types.str;
      default = "swaylock -f";
      description = "Command executed to lock the session (swayidle and Mod+Ctrl+L).";
    };
    extraConfig = lib.mkOption {
      type = lib.types.lines;
      default = "";
      description = "Extra KDL config appended to the niri config (e.g. output blocks or includes).";
    };
    powerOffMonitorsOnLock = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Whether locking the screen also powers off monitors after a delay.";
    };
  };

  config = {
    home.packages = [ caffeineToggle ] ++ lib.optionals hasHandy [ handyWrapped ];

    # Cursor theme - Adwaita 24px is clean and standard
    home.pointerCursor = {
      enable = true;
      gtk.enable = true;
      package = pkgs.adwaita-icon-theme;
      name = "Adwaita";
      size = 24;
    };

    # Niri config.kdl - scrollable-tiling compositor configuration
    home.file.".config/niri/config.kdl".text = ''
          // Niri configuration
          // Mod key = Super (Windows key)

          input {
              keyboard {
                  xkb {
                      layout "us"
                      options "caps:super"
                  }
                  repeat-delay 600
                  repeat-rate 25
              }
              mouse {
                  // natural-scroll (off by default)
              }
              touchpad {
                  tap
                  natural-scroll
                  dwt  // disable-while-typing
              }
          }

          layout {
              gaps 8

              preset-column-widths {
                  proportion 0.33333
                  proportion 0.5
                  proportion 0.66667
              }

              default-column-width { proportion 0.5; }

              focus-ring {
                  off
              }

              border {
                  width 2
                  active-color "#7fc8ff"
                  inactive-color "#404040"
              }

              shadow {
                  on
              }
          }

          // Use server-side decorations (better for tiling)
          prefer-no-csd

          // Window appearance
          window-rule {
              geometry-corner-radius 8
              clip-to-geometry true
              draw-border-with-background false
          }

          // Zoom: float and don't focus popup/notification windows
          window-rule {
              match app-id="^[Zz]oom$" title="^zoom$"
              open-floating true
              open-focused false
          }
          window-rule {
              match app-id="^[Zz]oom$" title="^as_toolbar$"
              open-floating true
              open-focused false
          }
          window-rule {
              match app-id="^[Zz]oom$" title="^Zoom$"
              open-floating true
              open-focused false
          }

          // Screenshot save location
          screenshot-path "~/Pictures/Screenshots/Screenshot from %Y-%m-%d %H-%M-%S.png"

          // Autostart applications
          spawn-at-startup "swaybg" "-m" "fill" "-i" "${cfg.wallpaper}"
          ${lib.optionalString config.programs.waybar.enable ''spawn-at-startup "waybar"''}
      spawn-at-startup "/run/current-system/sw/libexec/polkit-gnome-authentication-agent-1"
          spawn-at-startup "swayidle" "-w" "timeout" "300" "${cfg.lockCommand}" ${lib.optionalString cfg.powerOffMonitorsOnLock ''"timeout" "310" "niri msg action power-off-monitors" "resume" "niri msg action power-on-monitors"''} "before-sleep" "${cfg.lockCommand}" "lock" "${cfg.lockCommand}"

          // Environment variables passed to all spawned processes
          environment {
              DISPLAY ":0"  // Ensure XWayland display is set for X11 apps
          }

          animations {
              slowdown 0.8
          }

          binds {
              // ── Launchers ──────────────────────────────────────────────────────────
              Mod+Return   { spawn "alacritty"; }
              Alt+Shift+T  { spawn "alacritty"; }  // Mirror GNOME terminal shortcut
              Mod+D        { spawn "fuzzel"; }
              Mod+E        { spawn "nautilus"; }

              // ── Window management ──────────────────────────────────────────────────
              Mod+Q           { close-window; }
              Mod+F           { maximize-column; }
              Mod+Shift+F     { fullscreen-window; }
              Mod+C           { center-column; }
              Mod+Shift+Space { toggle-window-floating; }
              Mod+Shift+V     { switch-focus-between-floating-and-tiling; }

              // ── Focus movement (vim keys + arrows) ─────────────────────────────────
              Mod+H     { focus-column-left; }
              Mod+L     { focus-column-right; }
              Mod+J     { focus-window-down; }
              Mod+K     { focus-window-up; }
              Mod+Left  { focus-column-left; }
              Mod+Right { focus-column-right; }
              Mod+Down  { focus-window-down; }
              Mod+Up    { focus-window-up; }

              // First/last column
              Mod+Home { focus-column-first; }
              Mod+End  { focus-column-last; }

              // ── Move windows ───────────────────────────────────────────────────────
              Mod+Shift+H     { move-column-left; }
              Mod+Shift+L     { move-column-right; }
              Mod+Shift+J     { move-window-down; }
              Mod+Shift+K     { move-window-up; }
              Mod+Shift+Left  { move-column-left; }
              Mod+Shift+Right { move-column-right; }
              Mod+Shift+Home  { move-column-to-first; }
              Mod+Shift+End   { move-column-to-last; }

              // ── Resize ─────────────────────────────────────────────────────────────
              Mod+R          { switch-preset-column-width; }
              Mod+Shift+R    { reset-window-height; }
              Mod+Minus      { set-column-width "-10%"; }
              Mod+Equal      { set-column-width "+10%"; }
              Mod+Shift+Minus { set-window-height "-10%"; }
              Mod+Shift+Equal { set-window-height "+10%"; }

              // ── Workspaces ─────────────────────────────────────────────────────────
              Mod+1 { focus-workspace 1; }
              Mod+2 { focus-workspace 2; }
              Mod+3 { focus-workspace 3; }
              Mod+4 { focus-workspace 4; }
              Mod+5 { focus-workspace 5; }
              Mod+6 { focus-workspace 6; }
              Mod+7 { focus-workspace 7; }
              Mod+8 { focus-workspace 8; }
              Mod+9 { focus-workspace 9; }

              Mod+Shift+1 { move-column-to-workspace 1; }
              Mod+Shift+2 { move-column-to-workspace 2; }
              Mod+Shift+3 { move-column-to-workspace 3; }
              Mod+Shift+4 { move-column-to-workspace 4; }
              Mod+Shift+5 { move-column-to-workspace 5; }
              Mod+Shift+6 { move-column-to-workspace 6; }
              Mod+Shift+7 { move-column-to-workspace 7; }
              Mod+Shift+8 { move-column-to-workspace 8; }
              Mod+Shift+9 { move-column-to-workspace 9; }

              Mod+Ctrl+Up    { focus-workspace-up; }
              Mod+Ctrl+Down  { focus-workspace-down; }
              Mod+Ctrl+Shift+Up   { move-column-to-workspace-up; }
              Mod+Ctrl+Shift+Down { move-column-to-workspace-down; }

              // ── Multi-monitor ──────────────────────────────────────────────────────
              Mod+Alt+H     { focus-monitor-left; }
              Mod+Alt+L     { focus-monitor-right; }
              Mod+Alt+Left  hotkey-overlay-title="Focus Monitor Left"  { focus-monitor-left; }
              Mod+Alt+Right hotkey-overlay-title="Focus Monitor Right" { focus-monitor-right; }

              Mod+Alt+Shift+H     { move-column-to-monitor-left; }
              Mod+Alt+Shift+L     { move-column-to-monitor-right; }
              Mod+Alt+Shift+Left  hotkey-overlay-title="Move Column to Monitor Left"  { move-column-to-monitor-left; }
              Mod+Alt+Shift+Right hotkey-overlay-title="Move Column to Monitor Right" { move-column-to-monitor-right; }

              Mod+Alt+Ctrl+H     { move-workspace-to-monitor-left; }
              Mod+Alt+Ctrl+L     { move-workspace-to-monitor-right; }
              Mod+Alt+Ctrl+Left  hotkey-overlay-title="Move Workspace to Monitor Left"  { move-workspace-to-monitor-left; }
              Mod+Alt+Ctrl+Right hotkey-overlay-title="Move Workspace to Monitor Right" { move-workspace-to-monitor-right; }

              // Recovery: force the laptop panel on and restart kanshi (e.g. undocked with kanshi down)
              Mod+Alt+P allow-when-locked=true { spawn "sh" "-c" "niri msg output eDP-1 on; systemctl --user restart kanshi"; }

              // ── Screenshots ────────────────────────────────────────────────────────
              Print             { spawn "flameshot-path"; }
              Mod+Shift+S       { spawn "flameshot-path"; }
              Ctrl+Print        { screenshot-screen; }
              Alt+Print         { screenshot-window; }
              ${lib.optionalString hasHandy ''

              // ── Dictation (Handy) ──────────────────────────────────────────────────
              Mod+T      hotkey-overlay-title="Handy: Toggle Dictation"                 { spawn "${handyWrapped}/bin/handy" "--toggle-transcription"; }
              Mod+Ctrl+T hotkey-overlay-title="Handy: Toggle Dictation (Post-Process)"  { spawn "${handyWrapped}/bin/handy" "--toggle-post-process"; }
              ''}

              // ── Audio ──────────────────────────────────────────────────────────────
              XF86AudioRaiseVolume  allow-when-locked=true { spawn "wpctl" "set-volume" "@DEFAULT_AUDIO_SINK@" "0.1+"; }
              XF86AudioLowerVolume  allow-when-locked=true { spawn "wpctl" "set-volume" "@DEFAULT_AUDIO_SINK@" "0.1-"; }
              XF86AudioMute         allow-when-locked=true { spawn "wpctl" "set-mute" "@DEFAULT_AUDIO_SINK@" "toggle"; }
              XF86AudioMicMute                             { spawn "wpctl" "set-mute" "@DEFAULT_AUDIO_SOURCE@" "toggle"; }

              // ── Brightness ─────────────────────────────────────────────────────────
              XF86MonBrightnessUp   { spawn "brightnessctl" "set" "+10%"; }
              XF86MonBrightnessDown { spawn "brightnessctl" "set" "10%-"; }

              // ── Session ────────────────────────────────────────────────────────────
              Mod+Ctrl+L { spawn "sh" "-c" "${
                if cfg.powerOffMonitorsOnLock then
                  "${cfg.lockCommand} & sleep 10 && pgrep swaylock && niri msg action power-off-monitors"
                else
                  cfg.lockCommand
              }"; }
              Mod+Shift+C { spawn "caffeine-toggle"; }
              Mod+Shift+E { quit; }

              // ── Help ───────────────────────────────────────────────────────────────
              Mod+Shift+Slash { show-hotkey-overlay; }
          }

          ${cfg.extraConfig}
    '';

    # Handy offline speech-to-text daemon (starts hidden in StatusNotifier tray)
    systemd.user.services.handy = lib.mkIf hasHandy {
      Unit = {
        Description = "Handy offline speech-to-text";
        Documentation = "https://handy.computer/";
        After = [
          "graphical-session.target"
          "lattice-shell.service"
        ];
        PartOf = [ "graphical-session.target" ];
        ConditionEnvironment = "WAYLAND_DISPLAY";
      };
      Service = {
        Type = "simple";
        ExecStart = "${handyWrapped}/bin/handy --start-hidden";
        Restart = "on-failure";
        RestartSec = 5;
      };
      Install = {
        WantedBy = [ "graphical-session.target" ];
      };
    };

    # udiskie - auto-mount removable storage
    services.udiskie = {
      enable = true;
      automount = true;
      notify = true;
      tray = "auto";
      settings = {
        device_config = [
          {
            id_type = "partition_type";
            id_usage = "other";
            ignore = true;
          }
          {
            id_fs_type = "zfs_member";
            ignore = true;
          }
        ];
      };
    };

    # Mako notification daemon
    services.mako = {
      enable = lib.mkDefault true;
      settings = {
        default-timeout = 10000;
        font = "MesloLGMDZ Nerd Font Mono 9";
        width = 340;
        height = 180;
        padding = "8";
        margin = "8";
        border-radius = "8";
        background-color = "#0c0c10e0";
        text-color = "#d0d0d0";
        border-color = "#404040";
        border-size = "1";
      };
    };

    # Ensure Screenshots directory exists
    home.file."Pictures/Screenshots/.keep".text = "";

    # Waybar
    programs.waybar = {
      enable = lib.mkDefault true;
      settings = [
        {
          layer = "top";
          position = "top";
          margin-top = 8;
          margin-left = 12;
          margin-right = 12;
          height = 36;

          modules-left = [ "wlr/taskbar" ];
          modules-right = [
            "custom/caffeine"
            "tray"
            "bluetooth"
            "network"
            "wireplumber"
            "cpu"
            "memory"
            "battery"
            "clock"
          ];

          "custom/caffeine" = {
            exec = ''pgrep -x swayidle > /dev/null && echo '{"text":"󰒲","tooltip":"Auto-lock on","class":"on"}' || echo '{"text":"☕","tooltip":"Auto-lock off","class":"off"}' '';
            return-type = "json";
            interval = "once";
            signal = 8;
            on-click = "caffeine-toggle";
          };

          "wlr/taskbar" = {
            format = "{icon}";
            icon-size = 22;
            icon-theme = "Adwaita";
            tooltip-format = "{title}";
            on-click = "activate";
            on-click-middle = "close";
          };

          "tray" = {
            icon-size = 16;
            spacing = 6;
          };

          "network" = {
            format-wifi = "󰤨  {essid}";
            format-ethernet = "󰈀";
            format-disconnected = "󰤭";
            tooltip-format-wifi = "{essid} — {signalStrength}%";
            tooltip-format-ethernet = "{ifname} — {ipaddr}";
            on-click = "alacritty -e nmtui";
          };

          "bluetooth" = {
            format = "󰂯";
            format-on = "󰂯";
            format-off = "󰂲";
            format-disabled = "󰂲";
            format-connected = "󰂱";
            format-connected-battery = "󰂱";
            tooltip-format-connected = "{device_enumerate}";
            tooltip-format-enumerate-connected = "{device_alias} {device_battery_percentage}%";
            on-click = "overskride";
          };

          "wireplumber" = {
            format = "󰕾  {volume}%";
            format-muted = "󰖁  muted";
            on-click = "wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle";
            scroll-step = 5;
            tooltip-format = "{node_name}";
          };

          "cpu" = {
            interval = 5;
            format = "<span size='large'>󰻠</span>  {usage}%";
          };

          "memory" = {
            interval = 10;
            format = "<span size='large'>󰍛</span>  {used:0.1f}G";
          };

          "battery" = {
            interval = 10;
            states = {
              warning = 30;
              critical = 15;
            };
            format = "{icon}  {capacity}%";
            format-charging = "󰂄  {capacity}%";
            format-plugged = "󰚥  {capacity}%";
            format-full = "󰁹  {capacity}%";
            format-icons = [
              "󰁺"
              "󰁻"
              "󰁼"
              "󰁽"
              "󰁾"
              "󰁿"
              "󰂀"
              "󰂁"
              "󰂂"
              "󰁹"
            ];
            tooltip-format = "{timeTo} — {power:.1f}W";
          };

          "clock" = {
            format = "<span size='large'>󰥔</span>  {:%a %b %d  %H:%M}";
            format-alt = "{:%Y-%m-%d %H:%M}";
            tooltip-format = "<tt>{calendar}</tt>";
          };
        }
      ];

      style = ''
        * {
          font-family: "MesloLGMDZ Nerd Font Mono", monospace;
          font-size: 14px;
          border: none;
          border-radius: 0;
          min-height: 0;
          padding: 0;
          margin: 0;
        }

        window#waybar {
          background: rgba(12, 12, 16, 0.82);
          border-radius: 10px;
          color: #d0d0d0;
        }

        #taskbar {
          padding: 0 4px;
        }

        #taskbar button {
          padding: 0 5px;
          margin: 6px 4px;
          border-radius: 6px;
          background: transparent;
          box-shadow: none;
          transition: background 0.15s ease;
        }

        #taskbar button:hover {
          background: rgba(255, 255, 255, 0.08);
        }

        #taskbar button.active {
          background: rgba(255, 255, 255, 0.12);
        }

        #network,
        #bluetooth,
        #wireplumber,
        #wireplumber.muted,
        #cpu,
        #cpu.warning,
        #cpu.critical,
        #memory,
        #memory.warning,
        #memory.critical,
        #battery,
        #custom-caffeine,
        #clock {
          color: #d0d0d0;
          background: transparent;
          padding: 0 10px;
        }

        #tray {
          padding: 0 10px;
        }

        #tray > * {
          margin: 0 4px;
        }

        #bluetooth,
        #network,
        #custom-caffeine {
          font-size: 18px;
        }

        #cpu,
        #memory,
        #clock {
          font-size: 13px;
        }

        #bluetooth.connected {
          color: #7fc8ff;
        }

        #bluetooth.off,
        #bluetooth.disabled {
          color: #555555;
        }

        #battery.warning {
          color: #f0c674;
        }

        #battery.critical {
          color: #cc6666;
        }

        #battery.charging,
        #battery.plugged {
          color: #8abeb7;
        }

        #custom-caffeine {
          color: #555555;
        }

        #custom-caffeine.off {
          color: #f5a97f;
        }

        #clock {
          padding-right: 14px;
        }
      '';
    };
  };
}
