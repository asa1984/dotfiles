{
  hostname,
  inputs,
  pkgs-stable,
  theme,
  username,
  ...
}:
{
  imports = [
    inputs.home-manager.darwinModules.home-manager

    ../../configs/nix-darwin/aerospace.nix
    ../../configs/nix-darwin/comin.nix
    ../../configs/nix-darwin/homebrew.nix
    ../../configs/nix-darwin/macos-defaults.nix
    ../../configs/nix-darwin/misc.nix
    ../../configs/nix-darwin/nix-linux-builder.nix
    ../../configs/nix-darwin/nix.nix
  ];

  # System
  system.stateVersion = 5;
  networking.hostName = hostname;
  users.users.${username}.home = "/Users/${username}";
  system.primaryUser = username;

  # home-manager
  home-manager = {
    useGlobalPkgs = true;
    useUserPackages = true;
    backupFileExtension = "hm-backup"; # Move pre-existing files aside instead of refusing to clobber
    users.${username} = import ./home-manager.nix;
    extraSpecialArgs = {
      inherit
        hostname
        inputs
        pkgs-stable
        theme
        username
        ;
    };
  };

  homebrew = {
    enable = true;
    onActivation = {
      autoUpdate = true;
      upgrade = true;
      cleanup = "uninstall";
    };
    casks = [
      "1password"
      "ableton-live-lite"
      "azookey"
      "blender"
      "claude"
      "discord"
      "ghostty"
      "google-chrome"
      "helium-browser"
      "kicad"
      "obs"
      "orbstack"
      "parsec"
      "raycast"
      "rex-app"
      "slack"
      "spotify"
      "steam"
      "zoom"
    ];
    # Rex は自分でアップデートする。brew が upgrade すると cask の uninstall 手順で
    # Rex のサーバーが止まり、Rex 上のセッション (switch を実行しているシェルを含む) が全部落ちる。
    pinnedCasks = [ "rex-app" ];
  };

  # Misc
  programs.gnupg.agent.enable = true;
  services.tailscale.enable = true;
}
