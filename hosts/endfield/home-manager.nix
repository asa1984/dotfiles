{
  pkgs,
  username,
  ...
}:
{
  imports = [
    ../../modules/home-manager

    ../../configs/home-manager/claude-code
    ../../configs/home-manager/cli-utilities
    ../../configs/home-manager/direnv
    ../../configs/home-manager/gh
    ../../configs/home-manager/ghostty
    ../../configs/home-manager/git
    ../../configs/home-manager/gnu-userland
    ../../configs/home-manager/herdr
    ../../configs/home-manager/kache
    ../../configs/home-manager/lazygit
    ../../configs/home-manager/nh
    ../../configs/home-manager/neovim
    ../../configs/home-manager/rex
    ../../configs/home-manager/starship
    ../../configs/home-manager/tmux
    ../../configs/home-manager/wezterm
    ../../configs/home-manager/zsh
  ];

  home = {
    inherit username;
    homeDirectory = "/Users/${username}";
    stateVersion = "24.11";
    enableNixpkgsReleaseCheck = false;
  };

  home.packages = with pkgs; [
    _1password-cli
    vscode
  ];

  programs.home-manager.enable = true;

  # Development
  programs.git.enable = true;
}
