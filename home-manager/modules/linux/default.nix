{config, pkgs, inputs, lib, ...}:

{

  home.homeDirectory = "/home/dani";

  imports = [
    # ./ags
    ./hyprland
    ./noctalia
    ./claude
    ./rex.nix
    ./stylix.nix
  ];


  home.packages = with pkgs; [
    conda
    clang

    dotnet-sdk_8
    amdgpu_top
  ] ++ lib.optionals stdenv.hostPlatform.isx86_64 [
    # OneClient Minecraft launcher (official flake, x86_64 only). Update: `nix flake update oneclient`.
    inputs.oneclient.packages.${stdenv.hostPlatform.system}.default
  ];

  # Linux only: on macOS (dani@brick) Zed is the self-updating Zed.app, and the
  # nixpkgs build has auto-update disabled, so don't install it there.
  programs.zed-editor.enable = true;

  home.sessionVariables = {
    DOTNET_ROOT = "${pkgs.dotnet-sdk_8}";
  };

  home.file = {
    # ".config/hypr" = {
    #   source = ../../../raw/.config/hypr;
    #   target = ".config/hypr";
    # };
    prism-catppuccin = {
      source = pkgs.fetchzip {
        url = "https://github.com/PrismLauncher/Themes/releases/download/2025-06-06_1749223820/Catppuccin-Mocha-theme.zip";
        sha256 = "wJCz8NVfxwPpUM+DqeCBrych0DB/9GgDR3psBAE+/pc=";
      } + "/Catppuccin-Mocha";
      target = ".local/share/PrismLauncher/themes/Catppuccin-Mocha";
    };
    prism-kanagawa = {
      source = pkgs.fetchzip {
        url = "https://github.com/PrismLauncher/Themes/releases/download/2025-06-06_1749223820/Kanagawa-theme.zip";
        sha256 = "MV05AlnEh0tfSlZvoOgohH85djX+rkY/uTB4BtCaCEI=";
      } + "/Kanagawa";
      target = ".local/share/PrismLauncher/themes/Kanagawa";
    };
  };

  # Maintain legacy
  gtk.gtk4.theme = lib.mkDefault config.gtk.theme;

}
