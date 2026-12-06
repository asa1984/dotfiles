{ pkgs, ... }:
{
  fonts.packages = with pkgs; [
    hackgen-nf-font
    # HackGen NF に無い新しめの Nerd Font グリフ (cod-claude など) のフォールバック
    nerd-fonts.symbols-only
    # herdr のサイドバーに出すエージェントのロゴと状態の記号 (herdr-glance が使う)
    herdr-agent-icons
  ];
  # compinit は home-manager の programs.zsh.enableCompletion に任せる。
  # /etc/zshrc でも呼ぶと fpath が異なる 2 回の compinit で .zcompdump が毎回作り直され、起動が数百 ms 遅くなる。
  programs.zsh.enableGlobalCompInit = false;
  security.pam.services.sudo_local = {
    touchIdAuth = true;
    reattach = true;
  };
}
