{ ... }:

# Shared login flow: greetd runs noctalia-greeter, where you pick a user and a Wayland session.
{
  programs.hyprland.enable = true;

  # The lock screen is Noctalia's (home-manager); it authenticates against the stock
  # `login` PAM service, so nothing to set up here.

  # Secret Service (org.freedesktop.secrets) for apps that store credentials in the keyring (Zed, etc.).
  # Unlocked with the login password via greetd's PAM.
  services.gnome.gnome-keyring.enable = true;
  security.pam.services.greetd.enableGnomeKeyring = true;

  # Sets up greetd (default_session), AccountsService and Polkit for the greeter.
  # session.default matches the .desktop Name=; other sessions stay selectable in the picker.
  services.displayManager.noctalia-greeter = {
    enable = true;
    settings.session.default = "Hyprland";
  };

  # The greeter lists sessions from /run/current-system/sw/share/wayland-sessions, which
  # isn't linked by default. Any installed compositor (Hyprland, ...) shows up in its picker.
  environment.pathsToLink = [ "/share/wayland-sessions" ];
}
