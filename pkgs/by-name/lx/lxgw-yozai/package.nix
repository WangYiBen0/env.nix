{
  lib,
  fetchurl,
  installFonts,
  nix-update-script,
  stdenvNoCC,
}:

stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "lxgw-yozai";
  version = "0.868";

  src = fetchurl {
    url = "https://github.com/lxgw/yozai-font/releases/download/v${finalAttrs.version}/Yozai-Regular.ttf";
    hash = "sha256-JQcZmKD+anL1TCNecUmG0lljPl/2cLGiteJkOH8zFqw=";
  };

  dontUnpack = true;
  # installFonts installs from the build directory, so stage the download
  # under its final name first.
  postPatch = "cp $src Yozai-Regular.ttf";
  nativeBuildInputs = [ installFonts ];

  passthru.updateScript = nix-update-script { };

  meta = {
    description = "Yozai (霞鹜宋), a Chinese serif font";
    homepage = "https://github.com/lxgw/yozai-font";
    license = lib.licenses.ofl;
    platforms = lib.platforms.all;
  };
})
