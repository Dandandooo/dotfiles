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

      bar.default = {
        position = "top";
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
