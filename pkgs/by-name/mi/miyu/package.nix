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
  version = "2026.12.0-rc.12";

  src = fetchFromGitHub {
    owner = "miyu-agent";
    repo = "miyu";
    rev = "v${finalAttrs.version}";
    hash = "sha256-ypzfKe1Iz++vOmUz6pvWcedUWa3cKeT06Q3w4uGxdLk=";
  };

  cargoHash = "sha256-vc/yBVw+WcOk01Kr+KeMwB85ikEKKefJABdNAXQrHz8=";

  nativeBuildInputs = [ pkg-config ];
  buildInputs = [
    alsa-lib
    openssl
    sqlite
    zstd
  ];

  # The test suite expects to reach live LLM endpoints.
  doCheck = false;

  # Upstream's newest tag is a release candidate (v2026.12.0-rc.12), and
  # nix-update rejects pre-releases unless told otherwise:
  #   VersionError: Found an unstable version v2026.12.0-rc.12, which is being
  #   ignored. To update to unstable version, please use '--version=unstable'
  # nix-update-script expands to a nested nix-update invocation, so the flag
  # belongs here: the bot's outer command line cannot reach that inner run.
  passthru.updateScript = nix-update-script {
    # TODO: drop --version unstable once a non-prerelease tag exists.
    extraArgs = [
      "--version"
      "unstable"
    ];
  };

  meta = with lib; {
    description = "Command-line AI assistant with TUI diff display";
    homepage = "https://github.com/miyu-agent/miyu";
    license = licenses.mit;
    platforms = lib.platforms.linux;
    mainProgram = "miyu";
  };
})
