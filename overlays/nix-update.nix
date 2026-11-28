_inputs: _final: prev:
let
  # nix-update evaluated a local flake by asking `nix flake metadata --json`
  # for the source store path (`get_flake_store_path` in
  # nix_update/options.py) and then handed that path to `builtins.getFlake`.
  # Up to Nix 2.34 the path was materialised as a side effect of the metadata
  # call; Nix 2.35 dropped the copy (NixOS/nix#15711), so the path was
  # reported but never written and every eval died with:
  #
  #   error: opening file "/nix/store/...-source": No such file or directory
  #
  # In this repository that is what broke `Update pkgs`: the update script
  # nix-update builds for a package (`nix-update --flake`) is itself a
  # nix-update invocation, and that inner run rewrites the tree first and then
  # re-evaluates — on a path that no longer existed.
  #
  # 1.17.0 fixed this upstream: `get_flake_store_path` now runs
  # `nix flake prefetch` and returns its storePath, so the tree is copied as
  # part of the call. The patch below therefore only applies to 1.16.0, which
  # is the last release carrying the metadata-based implementation. Once
  # nixpkgs ships 1.17.0 or newer this branch is dead code and can be deleted
  # together with nix-update-lazy-source.patch.
  nix-update =
    if prev.nix-update.version == "1.16.0" then
      prev.nix-update.overrideAttrs (old: {
        patches = (old.patches or [ ]) ++ [ ./nix-update-lazy-source.patch ];
      })
    else
      prev.nix-update;
in
{
  inherit nix-update;
}
