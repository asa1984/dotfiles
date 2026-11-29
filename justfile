# Per-host flakes live in ./hosts/<host>.
# Usage: just update endfield [input] / just switch endfield

# Update flake inputs of a host (optionally a single input)
update host input="":
    cd ./hosts/{{ host }} && nix flake update {{ input }}

# nix-darwin: apply system configuration
switch host:
    nh darwin switch ./hosts/{{ host }} --hostname {{ host }}

# CI (check-flake.yaml) 相当のビルドをローカルで実行
build host:
    nh darwin build ./hosts/{{ host }} --hostname {{ host }} --show-trace

# 評価だけを素早く確認する (ビルドはしない)
check host:
    nix eval ./hosts/{{ host }}#darwinConfigurations."{{ host }}".config.system.build.toplevel.drvPath --show-trace
