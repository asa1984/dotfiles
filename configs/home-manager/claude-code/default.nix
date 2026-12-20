{
  config,
  lib,
  pkgs,
  ...
}:
let
  claudeDir = "${config.home.homeDirectory}/.claude";

  statusline = pkgs.writeShellApplication {
    name = "claude-statusline";
    runtimeInputs = with pkgs; [
      coreutils
      git
      jq
    ];
    bashOptions = [
      "nounset"
      "pipefail"
    ];
    text = builtins.readFile ./statusline.sh;
  };

  # ここで定義したフィールドは activate 時に settings.json にマージされる。
  settings = {
    "$schema" = "https://json.schemastore.org/claude-code-settings.json";

    permissions.defaultMode = "auto";
    skipDangerousModePermissionPrompt = true;

    env = {
      # auto モードで Read/Edit/Write より bash を優先させ、その分ツール説明を
      # 短縮版に差し替えてトークンを節約する feature flag を無効化する。
      # デフォルトで有効化されているが、挙動が不安定になる。
      CLAUDE_CODE_THRIFTY_SONIC = "false";
    };

    tui = "fullscreen";
    editorMode = "vim";
    agentPushNotifEnabled = true;
    voiceEnabled = true;

    statusLine = {
      type = "command";
      command = lib.getExe statusline;
    };

    hooks = {
      # スクリプト本体 (hooks/herdr-agent-state.sh) は herdr が所有する
      # (`herdr integration install claude` が設置し、更新時に上書きする)。
      SessionStart = [
        {
          matcher = "*";
          hooks = [
            {
              type = "command";
              command = "bash '${claudeDir}/hooks/herdr-agent-state.sh' session";
              timeout = 10;
            }
          ];
        }
      ];
    };

    # LSP は下の programs.claude-code.lspServers で store パス固定にしたため、
    # PATH 上のバイナリを前提とする公式 LSP プラグインは無効化する。
    enabledPlugins = {
      "clangd-lsp@claude-plugins-official" = false;
      "gopls-lsp@claude-plugins-official" = false;
      "lua-lsp@claude-plugins-official" = false;
      "rust-analyzer-lsp@claude-plugins-official" = false;
    };
  };

  herdrSkill = pkgs.runCommand "herdr-skill.md" { } ''
    ${pkgs.llm-agents.herdr}/bin/herdr --skill > $out
    # 出力が空でもビルドは成功するので、SKILL.md の体裁になっているかを確かめる
    grep -q '^name: herdr$' $out
  '';

  geminiJaReview = pkgs.writeShellApplication {
    name = "gemini-ja-review";
    runtimeInputs = with pkgs; [
      coreutils
      git
      llm-agents.antigravity-cli
    ];
    runtimeEnv.PROMPT_FILE = ./skills/gemini-ja-review/prompt.md;
    text = builtins.readFile ./skills/gemini-ja-review/review.sh;
  };

  geminiJaReviewSkill = pkgs.runCommand "gemini-ja-review-skill" { } ''
    mkdir -p $out/scripts
    cp ${./skills/gemini-ja-review/SKILL.md} $out/SKILL.md
    ln -s ${lib.getExe geminiJaReview} $out/scripts/review
  '';

  jsonFormat = pkgs.formats.json { };

  denyPathFlake = pkgs.writeShellApplication {
    name = "claude-deny-path-flake";
    runtimeInputs = with pkgs; [
      gnugrep
      jq
    ];
    text = builtins.readFile ./hooks/deny-path-flake.sh;
  };

  nixGuardPlugin = pkgs.runCommand "claude-code-nix-guard-plugin" { } ''
    install -Dm644 ${
      jsonFormat.generate "plugin.json" {
        name = "nix-guard";
        description = "Block nix commands that copy whole directories into the store via path: flake refs";
      }
    } $out/.claude-plugin/plugin.json
    install -Dm644 ${
      jsonFormat.generate "hooks.json" {
        hooks.PreToolUse = [
          {
            matcher = "Bash";
            hooks = [
              {
                type = "command";
                command = lib.getExe denyPathFlake;
                timeout = 10;
              }
            ];
          }
        ];
      }
    } $out/hooks/hooks.json
  '';

  settingsFile = jsonFormat.generate "claude-code-settings.json" settings;

  mergeSettings = pkgs.writeShellApplication {
    name = "claude-code-merge-settings";
    runtimeInputs = with pkgs; [
      coreutils
      jq
    ];
    text = builtins.readFile ./merge-settings.sh;
  };
in
{
  programs.claude-code = {
    enable = true;
    package = pkgs.llm-agents.claude-code;

    # settings は敢えて空にしておく。
    # home-manager モジュールは settings を home.file 経由で nix store への
    # シンボリックリンクとして配置するが、Claude Code は settings.json を
    # 実行時に書き換える。書き込みは realpath の隣に `.tmp.<pid>.<rand>`
    # を作ってから rename する実装なので、リンク先が読み取り専用の store だと
    # EACCES で失敗し設定を保存できなくなる。
    # そのため実体ファイルを持たせ、activation でマージする。
    settings = { };

    plugins.nix-guard = nixGuardPlugin;

    skills = {
      japanese-tech-writing = ./skills/japanese-tech-writing;

      # 上流 (github/gh-stack) が同梱している公式スキル。
      # configs/home-manager/gh が入れる gh 拡張と同じソースから取るので、
      # スキルの記述と実際に動く `gh stack` のバージョンがずれない。
      gh-stack = "${pkgs.gh-stack.src}/skills/gh-stack";

      herdr = "${herdrSkill}";

      gemini-ja-review = "${geminiJaReviewSkill}";
    };

    lspServers = {
      clangd = {
        command = "${pkgs.clang-tools}/bin/clangd";
        args = [ "--background-index" ];
        extensionToLanguage = {
          ".c" = "c";
          ".h" = "c";
          ".cc" = "cpp";
          ".cpp" = "cpp";
          ".cxx" = "cpp";
          ".hpp" = "cpp";
          ".hxx" = "cpp";
        };
      };

      gopls = {
        command = lib.getExe pkgs.gopls;
        extensionToLanguage.".go" = "go";
      };

      lua = {
        command = lib.getExe pkgs.lua-language-server;
        extensionToLanguage.".lua" = "lua";
      };

      rust-analyzer = {
        command = lib.getExe pkgs.rust-analyzer;
        extensionToLanguage.".rs" = "rust";
      };

      nil = {
        command = lib.getExe pkgs.nil;
        extensionToLanguage.".nix" = "nix";
      };

      tsc = {
        command = "${pkgs.typescript}/bin/tsc";
        args = [
          "--lsp"
          "--stdio"
        ];
        extensionToLanguage = {
          ".ts" = "typescript";
          ".mts" = "typescript";
          ".cts" = "typescript";
          ".tsx" = "typescriptreact";
          ".js" = "javascript";
          ".mjs" = "javascript";
          ".cjs" = "javascript";
          ".jsx" = "javascriptreact";
        };
      };

      pyright = {
        command = "${pkgs.pyright}/bin/pyright-langserver";
        args = [ "--stdio" ];
        extensionToLanguage = {
          ".py" = "python";
          ".pyi" = "python";
        };
      };

      bash = {
        command = lib.getExe pkgs.bash-language-server;
        args = [ "start" ];
        # diagnostics には shellcheck が必要
        env.PATH = lib.makeBinPath [ pkgs.shellcheck ];
        extensionToLanguage = {
          ".sh" = "shellscript";
          ".bash" = "shellscript";
        };
      };

      terraform-ls = {
        command = lib.getExe pkgs.terraform-ls;
        args = [ "serve" ];
        extensionToLanguage = {
          ".tf" = "terraform";
          ".tfvars" = "terraform-vars";
        };
      };
    };
  };

  home.activation.claudeCodeSettings = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    run ${lib.getExe mergeSettings} ${settingsFile} ${lib.escapeShellArg "${claudeDir}/settings.json"}
  '';
}
