{
  lib,
  fetchurl,
  installFonts,
  nix-update-script,
  stdenvNoCC,
}:

stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "lxgw-xiaolai";
  version = "3.126";

  src = fetchurl {
    url = "https://github.com/lxgw/kose-font/releases/download/v${finalAttrs.version}/Xiaolai-Regular.ttf";
    hash = "sha256-4vaNrw5yd3qM9YvIPeG5hjSyUeU33b/KJLCuUNGALaI=";
  };

  dontUnpack = true;
  # installFonts installs from the build directory, so stage the download
  # under its final name first.
  postPatch = "cp $src Xiaolai-Regular.ttf";
  nativeBuildInputs = [ installFonts ];

  passthru.updateScript = nix-update-script { };

  meta = {
    description = "Xiaolai (霞鹜小来), a Chinese handwriting-style font";
    homepage = "https://github.com/lxgw/kose-font";
    license = lib.licenses.ofl;
    platforms = lib.platforms.all;
  };
})
