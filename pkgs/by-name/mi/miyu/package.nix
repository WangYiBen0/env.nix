{
  lib,
  rustPlatform,
  fetchFromGitHub,
  nix-update-script,
  pkg-config,
  alsa-lib,
  openssl,
  sqlite,
  zstd,
}:

rustPlatform.buildRustPackage (finalAttrs: {
  pname = "miyu";
  version = "0.7.4";

  src = fetchFromGitHub {
    owner = "SHORiN-KiWATA";
    repo = "Miyu";
    rev = "v${finalAttrs.version}";
    hash = "sha256-l6bxYQeQivgleCagk2WQg9P5exVJv73e0C3v2JQTztA=";
  };

  cargoHash = "sha256-cEjBtE10L+wEi6yAaPnIDZ8+Fa5nRxJk9YQpF02AVWE=";

  nativeBuildInputs = [ pkg-config ];
  buildInputs = [
    alsa-lib
    openssl
    sqlite
    zstd
  ];

  # The test suite expects to reach live LLM endpoints.
  doCheck = false;

  # Upstream's newest tag is a release candidate (v2026.11.0-rc.10), and
  # nix-update rejects pre-releases unless told otherwise:
  #   VersionError: Found an unstable version v2026.11.0-rc.10, which is being
  #   ignored. To update to unstable version, please use '--version=unstable'
  # nix-update-script expands to a nested nix-update invocation, so the flag
  # belongs here: the bot's outer command line cannot reach that inner run.
  passthru.updateScript = nix-update-script {
    extraArgs = [
      "--version"
      "unstable"
    ];
  };

  meta = with lib; {
    description = "Command-line AI assistant with TUI diff display";
    homepage = "https://github.com/SHORiN-KiWATA/Miyu";
    license = licenses.mit;
    platforms = lib.platforms.linux;
    mainProgram = "miyu";
  };
})
