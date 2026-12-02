{
  lib,
  rustPlatform,
  fetchFromGitHub,
  fetchPnpmDeps,
  cargo-tauri,
  nix-update-script,
  nodejs,
  pnpm,
  pnpmConfigHook,
  pkg-config,
  cmake,
  glib-networking,
  openssl,
  webkitgtk_4_1,
  wrapGAppsHook4,
}:

# Disable the frontend build that `cargo tauri build` would trigger via
# `beforeBuildCommand`; the UI is built beforehand in src/celemod-ui.
let
  tauriOverrides = builtins.toFile "tauri-overrides.json" (
    builtins.toJSON {
      build.beforeBuildCommand = "";
    }
  );
in

rustPlatform.buildRustPackage (finalAttrs: {
  pname = "cele-mod";
  version = "1.3.1";

  src = fetchFromGitHub {
    owner = "std-microblock";
    repo = "CeleMod";
    rev = "v${finalAttrs.version}";
    hash = "sha256-qYDA8kdb6ixWFtAFJWX73PPe6AqCEJLbFg7bW++KgLM=";
  };

  # The Cargo.toml/Cargo.lock of the tauri workspace live in the repo root;
  # keep cargoRoot at "." so fetchCargoVendor finds the lockfile.
  cargoRoot = ".";
  buildAndTestSubdir = "src-tauri";
  cargoDepsName = "cele-mod";
  cargoHash = "sha256-a1f5064sRMUq+8wdw5q+8eBFFMgiV5wzWp218u7NGKc=";

  # The pnpm lockfile lives in src/celemod-ui, not at the repository root,
  # so the dependency snapshot must be taken from that subdirectory.
  # Two spellings that look right do not work:
  #
  #   sourceRoot = "${src.name}/src/celemod-ui"
  #     is resolved against the *unpacked* tree, but src.name is the store
  #     path suffix (always "source"), not the directory the archive unpacks
  #     to. It only agrees locally; the bot died with
  #       chmod: cannot access 'source/src/celemod-ui': No such file or directory
  #
  #   src = "${src}/src/celemod-ui"
  #     is a string, which stdenv passes to unpackFile; that only handles
  #     archives and refuses a directory. Upstream's
  #     src + "/src/celemod-ui" works only because their src is a path, which
  #     stdenv copies instead of unpacking.
  #
  # Instead, unpack the repository normally and keep just the frontend
  # directory. fetchPnpmDeps forwards unknown arguments to mkDerivation, so
  # postUnpack is enough; dontUnpack cannot be used here because it makes
  # stdenv skip unpackPhase entirely.
  pnpmDeps = fetchPnpmDeps {
    pname = "${finalAttrs.pname}-ui-deps";
    inherit (finalAttrs) version src;
    postUnpack = ''
      runHook prePostUnpack
      echo DIAG_PWD="$PWD" DIAG_SRC="$sourceRoot" >&2
      echo DIAG_TOPLEVEL: >&2
      ls -a "$PWD/$sourceRoot" >&2 || true
      mv "$PWD/$sourceRoot" "$PWD/repo"
      echo DIAG_AFTER_MV: >&2
      ls -a "$PWD/repo" >&2 || true
      if [ ! -d "$PWD/repo/src/celemod-ui" ]; then
        echo DIAG_NO_FRONTEND >&2
        find "$PWD/repo" -maxdepth 2 >&2 | head -40
        exit 1
      fi
      mkdir "$PWD/frontend"
      cp -a "$PWD/repo/src/celemod-ui/." "$PWD/frontend/"
      sourceRoot=$PWD/frontend
      runHook postPostUnpack
    '';
    fetcherVersion = 4;
    hash = "sha256-425ZsZww7FCOhXvBiVzpbO8zFBQc3wzJkQNd2q/gmRc=";
  };

  pnpmRoot = "src/celemod-ui";

  nativeBuildInputs = [
    cargo-tauri.hook
    pnpmConfigHook
    nodejs
    pnpm
    pkg-config
    cmake
    wrapGAppsHook4
  ];

  buildInputs = [
    glib-networking
    openssl
    webkitgtk_4_1
  ];

  tauriBuildFlags = [
    "-c"
    tauriOverrides
  ];

  preBuild = ''
    pnpm --dir src/celemod-ui build
  '';

  # The cargo tests drive the tauri GUI.
  doCheck = false;

  env = {
    CMAKE_POLICY_VERSION_MINIMUM = "3.5";
    # The crate relies on the nightly-only `try_blocks` feature
    # (see .rust-toolchain.toml / src-tauri/src/lib.rs).
    RUSTC_BOOTSTRAP = "1";
  };

  passthru.updateScript = nix-update-script { };

  meta = {
    description = "CeleMod - An alternative mod manager for Celeste";
    homepage = "https://github.com/std-microblock/CeleMod";
    license = lib.licenses.gpl3Plus;
    platforms = [ "x86_64-linux" ];
    mainProgram = "cele-mod";
  };
})
