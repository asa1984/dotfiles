{ config, lib, ... }:
let
  cfg = config.homebrew;
in
{
  options.homebrew.pinnedCasks = lib.mkOption {
    type = with lib.types; listOf str;
    default = [ ];
    example = [ "rex-app" ];
    description = ''
      Casks to `brew pin` before `brew bundle` runs during activation, so that
      `homebrew.onActivation.upgrade` never upgrades or reinstalls them.
      Use it for casks that update themselves and whose uninstall steps would
      disrupt the running session (e.g. stopping a terminal's server).
      Removing a cask from this list does not unpin it.
    '';
  };

  config = lib.mkIf (cfg.enable && cfg.pinnedCasks != [ ]) {
    system.activationScripts.homebrew.text = lib.mkBefore ''
      if [ -f "${cfg.prefix}/bin/brew" ]; then
        ${lib.concatMapStringsSep "\n  " (cask: ''
          if [ -d ${lib.escapeShellArg "${cfg.prefix}/Caskroom/${cask}"} ]; then
            sudo --user=${lib.escapeShellArg cfg.user} --set-home "${cfg.prefix}/bin/brew" pin --cask ${lib.escapeShellArg cask} 2>/dev/null \
              || echo ${lib.escapeShellArg "warning: brew pin --cask ${cask} に失敗しました"} >&2
          fi'') cfg.pinnedCasks}
      fi
    '';
  };
}
