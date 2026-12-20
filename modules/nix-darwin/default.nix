# nix-darwin modules: option definitions only.
# Concrete settings live in ../../configs/nix-darwin/.
{
  imports = [
    ./homebrew-pinned-casks.nix
  ];
}
