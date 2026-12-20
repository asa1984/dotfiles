#!/usr/bin/env bash

cmd="$(jq -r '.tool_input.command // empty')"

# nix の呼び出しを含むか (/nix/store/... のようなパスは除く)
grep -Eq '(^|[^[:alnum:]_./-])nix[[:space:]]' <<<"$cmd" || exit 0
# path: の flake 参照を含むか
grep -Eq "(^|[[:space:]\"'=])path:" <<<"$cmd" || exit 0

# shellcheck disable=SC2016 # バッククォートは文面の一部
reason='`path:` の flake 参照は .gitignore を無視してディレクトリ全体を Nix store にコピーする。target/ や node_modules/ を抱えたディレクトリでは、それらの内容が変わるたびに数 GB の store object が新しく作られディスクが圧迫される。代わりに git 管理下の flake 参照 (`.` や `.#attr`) を使用し、未追跡のファイルはステージすること。'

jq -n --arg reason "$reason" '{
  hookSpecificOutput: {
    hookEventName: "PreToolUse",
    permissionDecision: "deny",
    permissionDecisionReason: $reason
  }
}'
