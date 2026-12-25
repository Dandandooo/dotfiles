{ config, ... }:

# Noctalia: bar, launcher, notifications, wallpaper, lock screen and idle handling.
# Hyprland starts `noctalia` on login (hyprland/default.nix).
#
# These settings land in ~/.config/noctalia/config.toml (read-only). Anything
# changed in Noctalia's Settings window is saved to
# ~/.local/state/noctalia/settings.toml and wins over this file; delete a key
# there if a change here seems to be ignored.
#
# Colors come from stylix (its noctalia target sets theme + palette).
{
  programs.noctalia = {
    enable = true;
    settings = {
      wallpaper.default.path = toString config.stylix.image;

      shell.panel.transparency_mode = "glass";

      bar.default = {
        position = "top";
        thickness = 35;
        padding = 15;
        margin_ends = 0;
        radius = 0;
        font_family = "scientifica";
        # scientifica is an 11px pixel font: it's only sharp at whole multiples
        # of 11 *physical* px. Bar text is 14 logical px x font_scale x monitor
        # scale (1.5), so 22/14 gives 22 logical = 33 physical = 3x. Recompute
        # if the monitor scale changes (e.g. scale 1 -> use 11/14 or 22/14).
        font_scale = 22.0 / 14.0;
        capsule = true;
        capsule_radius = 8;
        capsule_border = "on_primary_container";
        start = [ "workspaces" ];
        center = [ "active_window" ];
        end = [
          "media"
          "volume"
          "cpu"
          "gpu"
          "ram"
          "power"
          "tray"
          "notifications"
          "suspend"
          "clock"
        ];
      };

      widget = {
        cpu = { type = "sysmon"; stat = "cpu_usage"; };
        gpu = { type = "sysmon"; stat = "gpu_usage"; };
        ram = { type = "sysmon"; stat = "ram_pct"; };

        # Each bar lists only its own monitor's workspaces; which ones live where
        # (odd left / even right) is set by Hyprland in hyprland/monitors.nix,
        # where they're also made persistent so empty ones still show.
        workspaces = {
          hide_when_empty = false;
          focused_color = "primary";
          occupied_color = "tertiary";
          empty_color = "outline_variant";
        };

        # CPU (RAPL) + GPU power draw: local plugin in ./plugins/power.
        power.type = "dani/power:power";

        suspend = {
          type = "custom_button";
          glyph = "zzz";
          tooltip = "Suspend";
          actions.left = "session suspend";
        };

        clock = {
          format = "{:%I:%M %p}";
          tooltip_format = "{:%A, %B %d, %Y}";
          actions.left = "panel-toggle control-center calendar";
        };
      };

      # Replaces hypridle: lock after 10 min. Locking before sleep is on by default
      # ([lockscreen].lock_before_suspend).
      idle.behavior.lock = {
        action = "lock";
        timeout = 600;
        enabled = true;
      };

      plugins.enabled = [ "dani/power" ];
    };
  };

  # Plugins in ~/.local/share/noctalia/plugins are picked up as the built-in
  # "local" source (the official/community store sources stay as they are).
  # Out-of-store symlink so .luau edits hot-reload without a home-manager switch.
  xdg.dataFile."noctalia/plugins".source = config.lib.file.mkOutOfStoreSymlink
    "${config.home.homeDirectory}/.dotfiles/home-manager/modules/linux/noctalia/plugins";
}
