{
  config,
  inputs,
  pkgs,
  theme,
  ...
}:
{
  programs.wezterm = {
    package =
      if pkgs.stdenv.hostPlatform.isDarwin then
        pkgs.wezterm
      else
        inputs.wezterm.packages.${pkgs.system}.default;
    enable = true;
    extraConfig = builtins.readFile ./wezterm.lua;
    # シェル統合はプロンプトのたびに id, hostname, wezterm, base64 を起動し、1 回で約 70ms かかる。
    # 標準では他の端末 (Rex, Ghostty) でも読み込まれるので、WezTerm の中でだけ読み込む。
    enableZshIntegration = false;
  };
  programs.zsh.initContent = ''
    if [[ "$TERM_PROGRAM" == "WezTerm" ]]; then
      source "${config.programs.wezterm.package}/etc/profile.d/wezterm.sh"
    fi
  '';
  home.file = {
    ".config/wezterm/colors/MyTheme.toml".text = theme.wezterm;

    # ranger config - enable image preview on wezterm
    ".config/ranger/rc.conf".text = ''
      set preview_images true
      set preview_images_method iterm2
    '';
  };
}
