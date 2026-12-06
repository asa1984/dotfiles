{ lib, pkgs, ... }:
let
  # Rex 本体と CLI は Homebrew cask (rex-app) で入れている。CLI は cask が /opt/homebrew/bin にリンクする
  rex = "/opt/homebrew/bin/rex";

  # init.lua は Rex のサーバーが起動時と `rex config reload` のときしか読まないので、switch のたびに読ませる。
  # 読み込みに失敗してもサーバーは直前に読めた設定を使い続けるので、switch は止めずに警告だけ出す。
  reloadRexConfig = pkgs.writeShellApplication {
    name = "rex-reload-config";
    bashOptions = [
      "nounset"
      "pipefail"
    ];
    text = ''
      if [ ! -x ${rex} ]; then
        exit 0
      fi
      # サーバーが動いていなければ何もしない (次の起動で新しい設定を読む)
      out=$(${rex} config reload --autostart=false 2>&1)
      case $? in
        0) ;;
        4) exit 0 ;;
        *) printf 'warning: Rex の設定の再読込で問題が見つかりました:\n%s\n' "$out" >&2 ;;
      esac
    '';
  };
in
{
  home.file.".config/rex/init.lua".source = ./init.lua;

  home.activation.rexReloadConfig = lib.hm.dag.entryAfter [ "linkGeneration" ] ''
    run ${lib.getExe reloadRexConfig}
  '';
}
