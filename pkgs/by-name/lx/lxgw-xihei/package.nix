{
  lib,
  fetchurl,
  installFonts,
  nix-update-script,
  stdenvNoCC,
}:

stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "lxgw-xihei";
  version = "1.003";

  src = fetchurl {
    url = "https://github.com/lxgw/LxgwXiHei/releases/download/v${finalAttrs.version}/LXGWXiHeiCL.ttf";
    hash = "sha256-PA6EAdrJCFUdJyquHuMIkXWdrGQtDSqFSqMF3tN0v+E=";
  };

  dontUnpack = true;
  # installFonts installs from the build directory, so stage the download
  # under its final name first.
  postPatch = "cp $src LXGWXiHeiCL.ttf";
  nativeBuildInputs = [ installFonts ];

  passthru.updateScript = nix-update-script { };

  meta = {
    description = "LXGW XiHei (霞鹜溪黑), a Chinese sans-serif font";
    homepage = "https://github.com/lxgw/LxgwXiHei";
    license = lib.licenses.ipa;
    platforms = lib.platforms.all;
  };
})
