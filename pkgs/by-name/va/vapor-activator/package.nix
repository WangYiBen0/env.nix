{
  lib,
  rustPlatform,
  fetchFromGitHub,
  nix-update-script,
  pkg-config,
  libxkbcommon,
  libxcursor,
  libxi,
  libxrandr,
  libx11,
  libxcb,
  wayland,
  libGL,
  zstd,
}:

# Upstream packaging contract:
#   * The repository is a single Rust 2021 crate with no workspace or
#     submodules.  Release tags are bare versions (`1.0.8`, no `v` prefix),
#     even though the Cargo.toml version has stayed at 0.1.0; the release tag
#     is the version the updater tracks.
#   * eframe/egui (winit + glutin) load the X11, Wayland, xkbcommon and OpenGL
#     libraries at runtime with dlopen rather than linking them, so the binary
#     needs an rpath covering them in addition to the pkg-config build inputs.
#   * SmokeAPI and Koaloader are downloaded by the app at runtime; no bundled
#     binaries or Steam data are shipped in the package.
#   * zip enables zstd, and nixpkgs' cargo setup hook forces zstd-sys through
#     pkg-config, so the system zstd library is a build input.
let
  runtimeLibs = [
    libGL
    libxkbcommon
    wayland
    libx11
    libxcursor
    libxi
    libxrandr
    libxcb
  ];
in
rustPlatform.buildRustPackage (finalAttrs: {
  pname = "vapor-activator";
  version = "1.0.8";

  src = fetchFromGitHub {
    owner = "Steinzu";
    repo = "vapor-activator";
    rev = finalAttrs.version;
    hash = "sha256-a+RhFk3zaysYLRsi3AfRcJeqTBcpIOmF7TpE5qMg7KE=";
  };

  cargoLock.lockFile = ./Cargo.lock;

  nativeBuildInputs = [ pkg-config ];
  buildInputs = runtimeLibs ++ [ zstd ];

  postFixup = ''
    patchelf --add-rpath ${lib.makeLibraryPath runtimeLibs} $out/bin/vapor-activator
  '';

  passthru.updateScript = nix-update-script { };

  meta = {
    description = "Selective Steam DLC manager using SmokeAPI and Koaloader";
    homepage = "https://github.com/Steinzu/vapor-activator";
    license = lib.licenses.mit;
    platforms = lib.platforms.linux;
    mainProgram = "vapor-activator";
  };
})
