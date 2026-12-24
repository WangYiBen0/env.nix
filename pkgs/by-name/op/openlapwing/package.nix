{
  lib,
  buildGoModule,
  buildNpmPackage,
  fetchFromGitHub,
  nix-update-script,
}:

# Upstream packaging contract:
#   * Go backend embeds the Vite-built frontend directly via web/embed.go:
#       //go:embed all:dist
#     So index.html and assets/ must sit directly inside web/dist/ (not nested
#     under web/dist/dist/). When web/dist/index.html is missing, the server
#     silently falls back to serving a bare "<h2>Lapwing Dashboard</h2>".
#   * Upstream Makefile compiles ./cmd/server into bin/lapwing and stamps
#     internal/server.{Version,Commit,BuildTime,ReleaseRepo} via -ldflags.
let
  version = "0.1.16-unstable-2026-12-20";
  rev = "583fc7e5e08b685fb8ae622b1503bce3e93a7f28";
  shortRev = builtins.substring 0 7 rev;

  src = fetchFromGitHub {
    owner = "open-free-llm-api";
    repo = "openlapwing";
    inherit rev;
    hash = "sha256-2fXXNLV/rliccmYb0Tu2GSF+beKBJEJIfu0GHKMSITk=";
  };

  frontend = buildNpmPackage {
    pname = "openlapwing-frontend";
    inherit version src;
    sourceRoot = "${src.name}/web";
    npmDepsHash = "sha256-CsV9GGoSkv9vL6hCbno4Ukb1FXAAeblGb2Njwj3ZUjM=";

    installPhase = ''
      runHook preInstall
      mkdir -p "$out"
      cp -r dist/. "$out/"
      test -f "$out/index.html"
      runHook postInstall
    '';
  };
in
buildGoModule {
  pname = "openlapwing";
  inherit version src;

  vendorHash = "sha256-Q8rDSstHCWZOpDinJAEQarq6aBokiH7rFkYcGoue1Uw=";

  subPackages = [ "cmd/server" ];

  ldflags = [
    "-s"
    "-w"
    "-X github.com/open-free-llm-api/lapwing/internal/server.Version=${version}"
    "-X github.com/open-free-llm-api/lapwing/internal/server.Commit=${shortRev}"
    "-X github.com/open-free-llm-api/lapwing/internal/server.ReleaseRepo=open-free-llm-api/openlapwing"
  ];

  preBuild = ''
    rm -rf web/dist
    cp -r ${frontend} web/dist
    test -f web/dist/index.html
    test -d web/dist/assets
  '';

  postInstall = ''
    mv "$out/bin/server" "$out/bin/lapwing"
  '';

  # Verify the embedded frontend assets actually made it into the binary.
  checkFlags = [ "-run=TestEmbedded" ];

  passthru.updateScript = nix-update-script {
    extraArgs = [
      "--version"
      "branch"
    ];
  };

  meta = {
    description = "Local multi-protocol AI gateway and unified manager for coding agents";
    homepage = "https://github.com/open-free-llm-api/openlapwing";
    license = lib.licenses.mit;
    platforms = lib.platforms.linux;
    mainProgram = "lapwing";
  };
}
