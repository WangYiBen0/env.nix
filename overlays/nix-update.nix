_inputs: _final: prev: {
  # nix-update used to be overlaid here to carry a patch: it evaluated a local
  # flake via `nix flake metadata --json`, whose reported store path Nix 2.35
  # no longer materialises (NixOS/nix#15711), so every post-rewrite eval died
  # with `opening file "...-source": No such file or directory`.
  #
  # nix-update 1.17.0 fixed that upstream — `get_flake_store_path` now runs
  # `nix flake prefetch` and returns its storePath, so the tree is copied as
  # part of the call. The overlay export is kept because the workflow and
  # `outputs/packages.nix` resolve `.#nix-update` and that attribute has to
  # keep existing, but it is now a plain re-export with nothing to override.
  #
  # Do not drop the attribute: the update bot runs `.#nix-update` rather than
  # `nixpkgs#nix-update` so that a future workaround has somewhere to live.
  inherit (prev) nix-update;
}
