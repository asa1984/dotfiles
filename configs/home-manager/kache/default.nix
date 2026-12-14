{
  config,
  lib,
  pkgs,
  ...
}:
let
  kache = lib.getExe' pkgs.kache "kache";
  # launchd does not create parent directories for log files.
  logPath = "${config.home.homeDirectory}/Library/Logs/kache-daemon.log";
in
{
  home.packages = [ pkgs.kache ];

  programs.cargo = {
    enable = true;
    # Toolchains come from each project's devShell.
    package = null;
    # `kache init` would also set HOST_CC/HOST_CXX to route C/C++ through kache; only Rust is cached here.
    # Use the store path so the wrapper resolves even inside pure devShells.
    settings.build.rustc-wrapper = kache;
  };

  # Equivalent of `kache daemon install`, which cannot be used because it writes its own plist.
  launchd.agents.kache = {
    enable = true;
    config = {
      ProgramArguments = [
        kache
        "daemon"
        "run"
      ];
      RunAtLoad = true;
      KeepAlive.SuccessfulExit = false;
      ThrottleInterval = 5;
      ProcessType = "Background";
      EnvironmentVariables.KACHE_LOG = "kache=info";
      StandardOutPath = logPath;
      StandardErrorPath = logPath;
    };
  };
}
