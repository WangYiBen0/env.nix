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
  version = "1.4.0";

  src = fetchFromGitHub {
    owner = "std-microblock";
    repo = "CeleMod";
    rev = "v${finalAttrs.version}";
    hash = "sha256-+JFYmfH9AM1UDh3km7bl9jvK6kq8qJZlBjY8nRj1ik8=";
  };

  # The Cargo.toml/Cargo.lock of the tauri workspace live in the repo root;
  # keep cargoRoot at "." so fetchCargoVendor finds the lockfile.
  cargoRoot = ".";
  buildAndTestSubdir = "src-tauri";
  cargoDepsName = "cele-mod";
  cargoHash = "sha256-a1f5064sRMUq+8wdw5q+8eBFFMgiV5wzWp218u7NGKc=";

  # v1.4.0 moved the frontend from src/celemod-ui/ up to the repository root:
  # package.json, pnpm-lock.yaml and pnpm-workspace.yaml now sit next to
  # Cargo.toml. That also means the dependency snapshot no longer needs a
  # subdirectory, so none of the path juggling this package used to do is
  # required any more.
  pnpmDeps = fetchPnpmDeps {
    pname = "${finalAttrs.pname}-ui-deps";
    inherit (finalAttrs) version src;
    fetcherVersion = 4;
    hash = "sha256-ue2W+/CSQBgat8pAeS/8+/xYHQrj/ZBG1lWB9YpuyzY=";
  };

  pnpmRoot = ".";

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
