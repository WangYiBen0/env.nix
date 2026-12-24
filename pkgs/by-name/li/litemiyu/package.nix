{
  lib,
  rustPlatform,
  fetchurl,
  nix-update-script,
}:

# Upstream packaging contract:
#   * LiteMiyu is a single Rust workspace; the `lm2` crate builds the public
#     `litemiyu` binary. Its release tooling pins a nightly Rust toolchain with
#     -Zbuild-std and uses two unstable features (`process_setsid` and
#     `optimize_attribute`). We build with nixpkgs' stable rustc under
#     RUSTC_BOOTSTRAP=1 (same as the other nightly-using packages in this
#     flake), without rebuilding the standard library: that changes size and
#     scheduling, not behaviour.
#   * The standalone `web` tool is deliberately not embedded in the binary;
#     it lives in `assets/tools/web` and is looked up at
#     `<exe dir>/tools` or `<exe parent>/share/litemiyu/tools`.
rustPlatform.buildRustPackage (finalAttrs: {
  pname = "litemiyu";
  version = "2026.12.3";

  src = fetchurl {
    url = "https://github.com/miyu-agent/litemiyu/archive/refs/tags/v${finalAttrs.version}.tar.gz";
    hash = "sha256-PcHINZ9xwPsvl9tkTpKM1JgRTwkAVxYnnyHdyATyIIA=";
  };

  cargoRoot = ".";
  cargoBuildFlags = [
    "--package"
    "lm2"
    "--bin"
    "litemiyu"
  ];
  cargoHash = "sha256-rC+Xj4/fv7mDFVnFhhL5TdVr+oFyL+Z7Ry5/rsFE5RQ=";

  env.RUSTC_BOOTSTRAP = "1";

  postPatch = ''
    # The source declares `#![feature(process_setsid)]` but relies on the
    # nightly toolchain's `#[optimize(size)]` gate without declaring it at the
    # crate roots. Stable rustc under RUSTC_BOOTSTRAP still requires the
    # feature gate to be named.
    substituteInPlace crates/lm2-core/src/lib.rs crates/lm2-ui/src/lib.rs \
      --replace-fail '#![feature(process_setsid)]' \
        $'#![feature(process_setsid)]\n#![feature(optimize_attribute)]'
  '';

  # Upstream's test suite drives the full TUI and PTYs; building the release
  # binary is enough for packaging.
  doCheck = false;

  postInstall = ''
    install -Dm755 assets/tools/web "$out/share/litemiyu/tools/web"
    install -Dm644 LICENSE "$out/share/licenses/litemiyu/LICENSE"
    install -Dm644 THIRD-PARTY-LICENSES.txt "$out/share/licenses/litemiyu/THIRD-PARTY-LICENSES.txt"
  '';

  doInstallCheck = true;
  installCheckPhase = ''
    runHook preInstallCheck
    "$out/bin/litemiyu" --version
    test -x "$out/share/litemiyu/tools/web"
    runHook postInstallCheck
  '';

  passthru.updateScript = nix-update-script { };

  meta = {
    description = "Extremely lightweight TUI Agent Harness";
    homepage = "https://github.com/miyu-agent/litemiyu";
    license = lib.licenses.agpl3Plus;
    platforms = [ "x86_64-linux" ];
    mainProgram = "litemiyu";
  };
})
