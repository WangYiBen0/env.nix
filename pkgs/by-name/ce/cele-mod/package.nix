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

  # Point the dependency snapshot at the frontend subdirectory directly
  # instead of using `sourceRoot`. `sourceRoot` is resolved against the
  # *unpacked archive's* top-level directory, while the string here is built
  # from `src.name` (the store path suffix, always "...-source") — the two
  # only agree when the unpacker names the tree after the store path. On the
  # update bot they did not and every run died with
  #   chmod: cannot access 'source/src/celemod-ui': No such file or directory
  # in the pnpm-deps derivation. Passing the subdirectory as `src` lets Nix
  # resolve it at evaluation time, which upstream's own flake does too
  # (nix/tools.nix: `celemodUiDeps (src + "/src/celemod-ui")`).
  pnpmDeps = fetchPnpmDeps {
    pname = "${finalAttrs.pname}-ui-deps";
    inherit (finalAttrs) version;
    src = "${finalAttrs.src}/src/celemod-ui";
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
