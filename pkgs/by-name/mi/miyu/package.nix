{
  lib,
  rustPlatform,
  fetchurl,
  nix-update-script,
  pkg-config,
  sqlite,
  zstd,
}:

# Upstream packaging contract:
#   * Since v2026.12.x, Miyu splits the core and its frontends (miyu-tui,
#     miyu-web, miyu-applet) into separate repositories pinned by heads.toml.
#     The core binary requires resources/ at <exe>/resources or
#     <exe>/../share/miyu (otherwise it aborts with resources_not_found), and
#     running `miyu` without a subcommand requires the `tui` head alongside
#     resources/packages/tui/.
#   * Upstream's dist target compiles the four core binaries from the Rust
#     workspace (miyu, miyu-sandbox, miyu-extract, miyu-watchdog), builds
#     miyu-tui from the pinned heads.toml checkout, places the TUI binary next
#     to the core binaries, and ships only the TUI package manifest and
#     licenses in resources/packages/tui/ (the TUI's own resources are
#     compiled in). We reproduce that layout from source.
let
  tuiRev = "4e68abb8c867ee5a8786cb38d5e49fc508e8a6d0";
  tuiSrc = fetchurl {
    url = "https://github.com/miyu-agent/miyu-tui/archive/${tuiRev}.tar.gz";
    hash = "sha256-Uxkk/aFD17/iAOppueMnmCVyz/5epzdcz+NEE3oZB1s=";
  };

  tui = rustPlatform.buildRustPackage {
    pname = "miyu-tui";
    version = "2026.12.6";

    src = tuiSrc;

    cargoRoot = ".";
    cargoBuildFlags = [
      "--package"
      "miyu-tui"
      "--bin"
      "miyu-tui"
    ];
    # Upstream's Cargo.lock pins the core workspace at 454744c, which is the
    # revision heads.toml asks this TUI head to build against.
    cargoLock = {
      lockFile = ./miyu-tui-Cargo.lock;
      outputHashes = {
        "miyu-client-2026.12.5" = "sha256-AF3/ZZ4J1v/dPydU3/Q4G2xk1VNKM4D0Somx6VNzN3o=";
      };
    };

    # rusqlite is built against the system SQLite (-lsqlite3).
    buildInputs = [ sqlite ];

    doCheck = false;
  };
in
rustPlatform.buildRustPackage (finalAttrs: {
  pname = "miyu";
  version = "2026.12.10";

  src = fetchurl {
    url = "https://github.com/miyu-agent/miyu/archive/refs/tags/v${finalAttrs.version}.tar.gz";
    hash = "sha256-jZF9x0a17IhCsxXZMW/78HXt76/nZSg4UueEfRIGjZU=";
  };

  cargoRoot = ".";
  cargoBuildFlags = [
    "--package"
    "miyu"
    "--package"
    "miyu-sandbox"
    "--package"
    "miyu-extract"
    "--package"
    "miyu-watchdog"
    "--bins"
  ];
  # Prefixed (not `Cargo.lock`) so GitHub's dependency graph does not treat this
  # Nix vendor input as a standalone Rust project and open Dependabot alerts.
  cargoLock.lockFile = ./miyu-Cargo.lock;

  # nixpkgs' cargo setup hook forces rusqlite and zstd-sys through pkg-config
  # (LIBSQLITE3_SYS_USE_PKG_CONFIG / ZSTD_SYS_USE_PKG_CONFIG) so builds link
  # against the source-built system libraries instead of vendored C copies.
  nativeBuildInputs = [ pkg-config ];
  buildInputs = [
    sqlite
    zstd
  ];

  doCheck = false;

  postInstall = ''
    install -Dm755 ${tui}/bin/miyu-tui "$out/bin/miyu-tui"

    mkdir -p "$out/share/miyu"
    cp -r resources/. "$out/share/miyu/"

    # `tui.src` is the fetched tarball rather than its unpacked tree; pull
    # the manifest and license files straight out of the archive.
    mkdir -p "$TMPDIR/miyu-tui"
    tar -xf ${tuiSrc} -C "$TMPDIR/miyu-tui" --strip-components=1 \
      "miyu-tui-${tuiRev}/tui/package.toml" \
      "miyu-tui-${tuiRev}/LICENSE" \
      "miyu-tui-${tuiRev}/THIRD-PARTY-LICENSES.txt"

    install -Dm644 "$TMPDIR/miyu-tui/tui/package.toml" \
      "$out/share/miyu/packages/tui/package.toml"
    install -Dm644 "$TMPDIR/miyu-tui/LICENSE" \
      "$out/share/miyu/packages/tui/LICENSE"
    install -Dm644 "$TMPDIR/miyu-tui/THIRD-PARTY-LICENSES.txt" \
      "$out/share/miyu/packages/tui/THIRD-PARTY-LICENSES.txt"

    install -Dm644 LICENSE "$out/share/licenses/miyu/LICENSE"
    install -Dm644 THIRD-PARTY-LICENSES.txt \
      "$out/share/licenses/miyu/THIRD-PARTY-LICENSES.txt"
    install -Dm644 "$TMPDIR/miyu-tui/LICENSE" "$out/share/licenses/miyu-tui/LICENSE"
    install -Dm644 "$TMPDIR/miyu-tui/THIRD-PARTY-LICENSES.txt" \
      "$out/share/licenses/miyu-tui/THIRD-PARTY-LICENSES.txt"
  '';

  doInstallCheck = true;
  installCheckPhase = ''
    runHook preInstallCheck

    # Verify the binary resolves $out/share/miyu (no MIYU_RESOURCES override)
    # and can start against an isolated MIYU_HOME.
    test -x "$out/bin/miyu-tui"
    test -f "$out/share/miyu/packages/tui/package.toml"
    HOME="$TMPDIR" MIYU_HOME="$TMPDIR/miyu-home" "$out/bin/miyu" --version
    HOME="$TMPDIR" MIYU_HOME="$TMPDIR/miyu-home" "$out/bin/miyu" check

    runHook postInstallCheck
  '';

  passthru.updateScript = nix-update-script { };

  meta = {
    description = "User-friendly, RAM-efficient, extensible AI agent harness with TUI";
    homepage = "https://github.com/miyu-agent/miyu";
    license = lib.licenses.agpl3Plus;
    platforms = [ "x86_64-linux" ];
    mainProgram = "miyu";
  };
})
