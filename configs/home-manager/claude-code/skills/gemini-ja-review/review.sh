# PROMPT_FILE は Nix (writeShellApplication の runtimeEnv) から渡される。

usage() {
  cat <<'EOF'
Usage: gemini-ja-review [-e EFFORT] [-c CONTEXT] [FILE]

日本語の文章を antigravity-cli (Gemini 4 Hydrogen) にヘッドレスで読ませ、
編集者としてのレビューを出力する。FILE を省略すると標準入力から読む。
agy は FILE が属するリポジトリのルート (なければカレントディレクトリ) で
読み取り専用で起動し、文脈の確認のためにリポジトリを参照できる。

Options:
  -e EFFORT   推論の強さ: low | medium | high | xhigh (default: high)
  -c CONTEXT  文章の種類、想定読者、目的などの補足
  -h          このヘルプを表示する
EOF
}

effort=high
context=""
while getopts "e:c:h" opt; do
  case "$opt" in
    e) effort="$OPTARG" ;;
    c) context="$OPTARG" ;;
    h)
      usage
      exit 0
      ;;
    *)
      usage >&2
      exit 2
      ;;
  esac
done
shift $((OPTIND - 1))

case "$effort" in
  low | medium | high | xhigh) ;;
  *)
    echo "error: unknown effort: $effort" >&2
    exit 2
    ;;
esac

if [ $# -gt 1 ]; then
  usage >&2
  exit 2
elif [ $# -eq 1 ]; then
  text="$(cat -- "$1")"
else
  text="$(cat)"
fi

if [ -z "${text//[[:space:]]/}" ]; then
  echo "error: input is empty" >&2
  exit 1
fi

# 本文はプロンプト引数に埋め込む (agy -p は標準入力を本文として読まない)。
# 引数長の上限 (macOS の ARG_MAX は 1 MiB) に余裕を持たせて弾く。
if [ "$(printf '%s' "$text" | wc -c)" -gt 512000 ]; then
  echo "error: input is too large (over 500 KB); split it and review each part" >&2
  exit 1
fi

prompt="$(cat "$PROMPT_FILE")"
if [ -n "$context" ]; then
  prompt+=$'\n\n## 文章についての補足\n\n'"$context"
fi
prompt+=$'\n\n<document>\n'"$text"$'\n</document>'

# Gemini が文脈を確かめるためにリポジトリを読めるよう、対象ファイルが属する
# リポジトリのルートで起動する。リポジトリ外のファイル (scratchpad に書き出した
# 会話中の文章など) や標準入力のときは、呼び出し元のディレクトリで起動する。
workdir="$PWD"
if [ $# -eq 1 ]; then
  if root="$(git -C "$(dirname -- "$1")" rev-parse --show-toplevel 2>/dev/null)"; then
    workdir="$root"
  fi
fi
cd "$workdir" || exit 1

# ヘッドレス起動でもファイルの書き込みとコマンド実行は確認なしに通るため、
# 拒否ルールで読み取り専用にする。
settings='{"permissions":{"deny":["write_file(*)","command(*)","mcp(*)"]}}'

agy \
  --settings "$settings" \
  --model "gemini-4-hydrogen-$effort" \
  --disable-slash-commands \
  --print-timeout 540s \
  -p "$prompt"
