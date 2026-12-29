{
  lib,
  rustPackages_1_100,
  fetchFromGitHub,
  nix-update-script,
  pkg-config,
  fontconfig,
  freetype,
  expat,
  aws-lc,
  zlib,
  libxkbcommon,
  libx11,
  libxcb,
  wayland,
  vulkan-loader,
  libGL,
}:

# Upstream packaging contract:
#   * `creamlinux` is a Cargo workspace (app/ + crates/core/) that pins Rust
#     1.100.0 in rust-toolchain.toml, so build with nixpkgs' matching
#     rustPackages_1_100 instead of the default toolchain.
#   * The workspace pulls piece-native through the relative path
#     `../placeholder/piece-native`, because upstream's release workflow checks
#     it out beside the repository at the commit recorded in
#     packaging/piece-native.rev.  Recreate that layout below.
#   * The default Cargo.toml enables piece-native's `pro-icons` feature, which
#     embeds the private smol-org/piece-icons repository.  Strip the feature so
#     the build uses the free icon set shipped in piece-native.
#   * gpui (and the rest of its workspace) is a git dependency pinned by rev in
#     Cargo.lock.  `allowBuiltinFetchGit` avoids maintaining per-rev
#     outputHashes for all those crates.
#   * gpui loads its windowing/graphics libraries at runtime, so give the
#     binary an rpath covering them.
let
  inherit (rustPackages_1_100) rustPlatform;

  # Keep in sync with packaging/piece-native.rev at the packaged tag.
  pieceNative = fetchFromGitHub {
    owner = "smol-org";
    repo = "piece-native";
    rev = "37809d8fdc976a0067aa3eac77961e5b3db86eb0";
    hash = "sha256-cfmkkbo4uZCR2C2tcNPQ4dWWeawE/xdVcV80rD58rLU=";
  };

  # gpui loads these at runtime instead of linking them.
  runtimeLibs = [
    vulkan-loader
    wayland
    libGL
    libxkbcommon
    libx11
    libxcb
  ];
in
rustPlatform.buildRustPackage (finalAttrs: {
  pname = "creamlinux";
  version = "2.0.0";

  src = fetchFromGitHub {
    owner = "Novattz";
    repo = "creamlinux-installer";
    rev = "v${finalAttrs.version}";
    hash = "sha256-dtp+APQrzWVfUW6FbcCjWGR5kcDpKsNiPTf+7klW1B4=";
  };

  # The workspace's Cargo.toml expects the piece-native checkout at
  # ../placeholder/piece-native relative to the unpacked `source` directory.
  postUnpack = ''
    mkdir -p placeholder
    cp -r ${pieceNative} placeholder/piece-native
    chmod -R u+w placeholder
  '';

  # Prefixed (not `Cargo.lock`) so GitHub's dependency graph does not treat this
  # Nix vendor input as a standalone Rust project and open Dependabot alerts.
  cargoLock = {
    lockFile = ./creamlinux-Cargo.lock;
    allowBuiltinFetchGit = true;
  };

  postPatch = ''
    substituteInPlace Cargo.toml --replace-fail ', features = ["pro-icons"]' ""
  '';

  cargoBuildFlags = [
    "-p"
    "creamlinux"
  ];

  nativeBuildInputs = [ pkg-config ];
  buildInputs = [
    # rustls' crypto; nixpkgs builds aws-lc-sys against the system library.
    aws-lc
    fontconfig
    freetype
    expat
    zlib
  ]
  ++ runtimeLibs;

  postInstall = ''
    install -Dm644 packaging/dev.tickbase.creamlinux.desktop -t $out/share/applications
    install -Dm644 packaging/creamlinux.png $out/share/icons/hicolor/256x256/apps/creamlinux.png
  '';

  postFixup = ''
    patchelf --add-rpath ${lib.makeLibraryPath runtimeLibs} $out/bin/creamlinux
  '';

  passthru.updateScript = nix-update-script { };

  meta = {
    description = "Desktop app for installing DLC unlockers into Steam games on Linux";
    homepage = "https://github.com/Novattz/creamlinux-installer";
    license = lib.licenses.mit;
    platforms = lib.platforms.linux;
    mainProgram = "creamlinux";
  };
})
