{
  lib,
  fetchurl,
  installFonts,
  nix-update-script,
  stdenvNoCC,
}:

stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "lxgw-pengli-wenkai";
  version = "1.034";

  src = fetchurl {
    url = "https://github.com/lxgw/Pengli/releases/download/v${finalAttrs.version}/PengliWenKai-Regular.ttf";
    hash = "sha256-6CyUaRZSb20wuPzNE3wnaLAqA4E7Nn1Mh7iOwTV1DRo=";
  };

  dontUnpack = true;
  # installFonts installs from the build directory, so stage the download
  # under its final name first.
  postPatch = "cp $src PengliWenKai-Regular.ttf";
  nativeBuildInputs = [ installFonts ];

  passthru.updateScript = nix-update-script { };

  meta = {
    description = "Pengli WenKai (鹏丽文楷), a Chinese kai-style font";
    homepage = "https://github.com/lxgw/Pengli";
    license = lib.licenses.ofl;
    platforms = lib.platforms.all;
  };
})
