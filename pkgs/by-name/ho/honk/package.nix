{
  lib,
  stdenv,
  fetchurl,
  rustPackages_1_100,
  bpf-linker,
  clang,
  cmake,
  git,
  linkFarm,
  llvmPackages,
  nix-update,
  pkg-config,
  writeShellScript,
  zlib,
}:

# Upstream packaging contract:
#   * daeuniverse/honk is a Cargo workspace. The workspace root is a virtual
#     manifest, so feature names must be qualified with the crate that owns
#     them: `honk-core/ebpf,honk-core/native-api` is the set the NixOS module
#     needs (real eBPF backend plus the control plane doona talks to).
#   * The eBPF objects are a nested cross-build: crates/honk-ebpf pins its own
#     toolchain in rust-toolchain.toml (currently nightly-2026-10-20) because
#     it needs -Zbuild-std=core for bpfel-unknown-none. That toolchain is
#     honoured as-is instead of being swapped for nixpkgs' rustc: as of beta.8
#     ci/ebpf-objects.sh stamps each object with a receipt binding the channel
#     string and input hashes, so rewriting one without the other makes every
#     build treat the object as stale and shell out to rustup, which the
#     sandbox does not have.
#   * Because the objects cannot be produced by honk-core's build.rs (it calls
#     ci/ebpf-objects.sh, which spawns `cargo +channel`), they are built here
#     first with that pinned nightly and handed over through
#     HONK_EBPF_PREBUILT_DIR, which the script verifies against its receipts.
#   * doona is served from pkgs.doona by the NixOS module
#     (experimental.native_api.ui), so the `native-ui` feature — which would
#     embed a copy at build time from HONK_DOONA_DIR — is deliberately off.
#   * The root workspace pins its own stable Rust in rust-toolchain.toml
#     (currently 1.100.0); beta.8 relies on `Once: Default`, which nixpkgs'
#     default 1.99.1 does not provide, so the matching nixpkgs package set is
#     used for the workspace build.
let
  inherit (rustPackages_1_100) rustPlatform;

  version = "0.1.0-beta.8";

  # crates/honk-ebpf pins the nightly that compiles the eBPF objects; keep the
  # date in step with rust-toolchain.toml in that crate.
  nightlyDate = "2026-10-20";

  rustNightly = fetchurl {
    url = "https://static.rust-lang.org/dist/${nightlyDate}/rust-nightly-x86_64-unknown-linux-gnu.tar.xz";
    hash = "sha256-BohyGBMzHsk2bkUhjR6frsgeFTa7zR0NbSKgGrJTIDg=";
  };
  rustNightlySrc = fetchurl {
    url = "https://static.rust-lang.org/dist/${nightlyDate}/rust-src-nightly.tar.xz";
    hash = "sha256-Ie8iCu/xBqHdEdkExpPY9ZZrepTbs2lfUjmr4naxJeI=";
  };
in
rustPlatform.buildRustPackage (finalAttrs: {
  pname = "honk";
  inherit version;

  src = fetchurl {
    url = "https://github.com/daeuniverse/honk/archive/v${finalAttrs.version}.tar.gz";
    hash = "sha256-RzO2hA1tKN7IXYhC4mmvChZS+M573QxpNDTijCUDlkc=";
  };
  # Prefixed (not `Cargo.lock`) so GitHub's dependency graph does not treat this
  # Nix vendor input as a standalone Rust project and open Dependabot alerts.
  cargoDeps = rustPlatform.importCargoLock {
    lockFile = ./honk-Cargo.lock;
    outputHashes = {
      "boring-sys-5.2.0" = "sha256-VG0POjZdA2JazFt1jFe4UfdO01Pw7E1EC/7u8fOmfBs=";
      "octets-0.3.7" = "sha256-J91ton+HOjZKh9NOia3n5HYd3cpM1gcLMtIgRI9tqJs=";
    };
  };

  # honk-ebpf is excluded from the workspace and carries its own lockfile
  # (registry-only dependencies, so no outputHashes).
  ebpfCargoDeps = rustPlatform.importCargoLock {
    lockFile = ./ebpf-Cargo.lock;
  };

  # -Zbuild-std also resolves the sysroot's own registry dependencies, and
  # that graph is unrelated to the eBPF crate's (50 packages, 6 of them in
  # common), so it needs its own lockfile and its own vendor. The lockfile is
  # not committed: it belongs to the pinned nightly, not to this repository,
  # and the rust-src tarball above already contains it. Extracting it here
  # means a nightly bump cannot leave a stale sysroot lock behind, and the
  # package directory stays one lockfile lighter.
  sysrootLock = stdenv.mkDerivation {
    pname = "honk-sysroot-lock";
    inherit (finalAttrs) version;
    dontUnpack = true;
    dontBuild = true;
    dontFixup = true;
    installPhase = ''
      runHook preInstall
      tar -xJf ${rustNightlySrc} -C . \
        --wildcards "rust-src-nightly/rust-src/lib/rustlib/src/rust/library/Cargo.lock"
      install -Dm644 \
        rust-src-nightly/rust-src/lib/rustlib/src/rust/library/Cargo.lock \
        $out
      runHook postInstall
    '';
  };

  sysrootCargoDeps = rustPlatform.importCargoLock {
    lockFile = finalAttrs.sysrootLock;
  };

  # Cargo accepts exactly one directory source, so merge the two vendors.
  mergedEbpfVendor = linkFarm "honk-ebpf-vendor" (
    lib.concatMap
      (
        dir:
        lib.mapAttrsToList (name: _: {
          inherit name;
          path = "${dir}/${name}";
        }) (builtins.readDir dir)
      )
      [
        finalAttrs.ebpfCargoDeps
        finalAttrs.sysrootCargoDeps
      ]
  );

  # The eBPF objects cannot come from honk-core's build.rs: ci/ebpf-objects.sh
  # invokes `cargo +channel`, which presumes rustup. Build them up front with
  # the pinned nightly and hand them to honk-core's embed run through
  # HONK_EBPF_PREBUILT_DIR, which skips its own rebuild and verifies receipts.
  ebpfObject = stdenv.mkDerivation {
    pname = "honk-ebpf-object";
    inherit (finalAttrs) version src;

    unpackPhase = ''
      runHook preUnpack
      unpackFile "$src"
      unpackFile ${rustNightly}
      unpackFile ${rustNightlySrc}
      mv honk-* source
      chmod -R +w source
      runHook postUnpack
    '';

    buildPhase = ''
      runHook preBuild

      toolchain="$PWD/toolchain"
      # The installers carry a /usr/bin/env shebang, which the sandbox lacks;
      # invoke them through stdenv's shell explicitly. llvm-tools supplies the
      # llvm-objcopy the script uses to shrink the host object, matching the
      # components listed in rust-toolchain.toml.
      bash rust-nightly-*/install.sh --prefix="$toolchain" \
        --components=rustc,cargo,rust-std-x86_64-unknown-linux-gnu,llvm-tools-preview \
        --disable-ldconfig
      (cd rust-src-nightly* && bash ./install.sh --prefix="$toolchain" --disable-ldconfig)

      # The rustup tarballs link against /lib64/ld-linux, absent in the
      # sandbox; retarget the interpreter at stdenv's loader and give the
      # bundled librustc_driver / libLLVM an rpath that covers libz.
      toolchainRpath="\$ORIGIN:$toolchain/lib:${lib.makeLibraryPath [ zlib ]}"
      # find runs the rewrite itself instead of piping into a while-read loop:
      # a NUL delimiter argument needs an empty quote literal, which is
      # awkward to keep intact inside a Nix indented string.
      find "$toolchain" -type f -exec sh -c '
        f="$1"
        # Read the magic number without command substitution: a non-ELF file
        # can hold a NUL in its first four bytes and $() drops it with an
        # "ignored null byte in input" warning.
        magic=$(dd if="$f" bs=1 count=4 2>/dev/null | od -An -tx1 | tr -d " \n")
        [ "$magic" = "7f454c46" ] || exit 0
        if patchelf --print-interpreter "$f" >/dev/null 2>&1; then
          patchelf --set-interpreter "$2" --set-rpath "$3" "$f"
        else
          patchelf --set-rpath "$3" "$f"
        fi
      ' sh {} "$(cat "$NIX_CC"/nix-support/dynamic-linker)" "$toolchainRpath" \;

      # ci/ebpf-objects.sh calls `cargo +channel` and `rustc +channel`; there
      # is no rustup here, so shim both to strip the selector and force cargo
      # offline. The wrapper config below supplies the vendored sources.
      shim="$PWD/shim"
      mkdir -p "$shim"
      cat > "$shim/cargo" <<EOF
      #!/bin/sh
      [ "\''${1#+}" = "\$1" ] || shift
      exec "$toolchain/bin/cargo" --offline "\$@"
      EOF
      cat > "$shim/rustc" <<EOF
      #!/bin/sh
      [ "\''${1#+}" = "\$1" ] || shift
      exec "$toolchain/bin/rustc" "\$@"
      EOF
      chmod +x "$shim/cargo" "$shim/rustc"

      export PATH="$shim:$toolchain/bin:$PATH"
      export CARGO_HOME="$PWD/cargo-home"
      mkdir -p "$CARGO_HOME"
      cat > "$CARGO_HOME/config.toml" <<EOF
      [source.crates-io]
      replace-with = "vendored-sources"
      [source.vendored-sources]
      directory = "${finalAttrs.mergedEbpfVendor}"
      EOF

      # honk-core/ebpf enables legacy-tc, so the prebuilt set must include the
      # legacy honk-ebpf object alongside honk-host and honk-tun.
      # The crate's own .cargo/config.toml supplies the BTF-generating
      # bpf-linker invocation; RUSTFLAGS is deliberately left untouched.
      cd source
      sh ci/ebpf-objects.sh build legacy-tc

      runHook postBuild
    '';

    installPhase = ''
      runHook preInstall
      install -d "$out"
      cp -r crates/honk-ebpf/target/bpfel-unknown-none/release/prebuilt/. "$out/"
      runHook postInstall
    '';

    nativeBuildInputs = [ bpf-linker ];

    # Stripping would destroy the .BTF section the receipts verify.
    dontStrip = true;
  };
  # cmake is here only so boring-sys's build script can drive BoringSSL;
  # the crate itself has no configure step, so skip stdenv's cmake phase.
  dontConfigure = true;

  nativeBuildInputs = [
    clang
    cmake
    # boring-sys's build script runs `git init` inside the vendored
    # BoringSSL tree to stamp a revision.
    git
    pkg-config
  ];

  # boring-sys runs bindgen against BoringSSL headers at build time.
  env.LIBCLANG_PATH = lib.makeLibraryPath [ llvmPackages.libclang.lib ];

  # honk-core's build.rs runs ci/ebpf-objects.sh embed, which verifies the
  # objects and their receipts under this directory and skips rebuilding.
  env.HONK_EBPF_PREBUILT_DIR = finalAttrs.ebpfObject;

  cargoBuildFlags = [
    "--features"
    "honk-core/ebpf,honk-core/native-api"
  ];

  # Upstream tests expect network access and a live kernel.
  doCheck = false;

  # honk-tool is a diagnostics CLI (subscription checks, pinned-map reads,
  # geo data search) that nobody runs from a boot path, and it is 20 MB of the
  # 58 MB tree. Splitting it into its own output keeps the daemon closure and
  # the installed system closure from carrying it: `cfg.package` in the NixOS
  # module resolves to `out`, so `tool` is only built when something names it.
  # It saves disk, not dependencies — both binaries reference exactly the same
  # store paths.
  outputs = [
    "out"
    "tool"
  ];

  postInstall = ''
    moveToOutput "bin/honk-tool" "$tool"
  '';

  doInstallCheck = true;
  installCheckPhase = ''
    runHook preInstallCheck
    "$out/bin/honk-core" --version
    "$tool/bin/honk-tool" --version
    runHook postInstallCheck
  '';

  # Upstream tags every release, so the generic release-feed path works; the
  # flags are the same two the package needed when it consumed release assets.
  # It is wrapped because the eBPF subcrate has its own Cargo.lock, which
  # nix-update does not know to copy: beta.8 bumped anyhow to 1.0.105 there
  # while ./ebpf-Cargo.lock stayed on 1.0.104, so the post-bump build failed
  # with "failed to select a version ... locked to 1.0.105". Bump the source
  # first with --src-only, sync the lockfile from that source, then let
  # nix-update update the main Cargo.lock and outputHashes against a vendor
  # directory that now matches.
  passthru.updateScript = writeShellScript "update-honk" ''
    set -euo pipefail

    expr=pkgs/by-name/ho/honk/package.nix
    [ -f "$expr" ] || { echo "run this from the flake root" >&2; exit 1; }

    old_version=$(nix eval --raw .#packages.x86_64-linux.honk.version)

    # releases.atom also lists rolling debug tags, which sort above every
    # v0.1.0-beta.N because a numeric segment outranks an alpha one.
    # TODO: drop --version unstable once the first non-prerelease tag exists;
    # every published tag so far is a pre-release.
    ${nix-update}/bin/nix-update --flake honk \
      --version-regex 'v?([0-9.]+(?:-[a-z]+\.[0-9.]+)*)' \
      --version unstable \
      --src-only

    new_version=$(nix eval --raw .#packages.x86_64-linux.honk.version)
    if [ "$new_version" = "$old_version" ]; then
      exit 0
    fi

    # upstream's source tarball contains the eBPF crate lockfile; keep the
    # Nix-side vendor input in sync with the tree cargo --locked will build.
    src=$(nix build --no-link --print-out-paths .#packages.x86_64-linux.honk.src)
    tar -xOf "$src" "honk-$new_version/crates/honk-ebpf/Cargo.lock" \
      > pkgs/by-name/ho/honk/ebpf-Cargo.lock

    # --version skip keeps update_hash true without re-fetching the release:
    # this run only regenerates Cargo.lock and refreshes outputHashes.
    ${nix-update}/bin/nix-update --flake honk --version skip --no-src
  '';

  meta = {
    description = "eBPF transparent proxy engine with the doona native API";
    homepage = "https://github.com/daeuniverse/honk";
    changelog = "https://github.com/daeuniverse/honk/releases";
    license = lib.licenses.gpl3Only;
    platforms = lib.platforms.linux;
    mainProgram = "honk-core";
  };
})
