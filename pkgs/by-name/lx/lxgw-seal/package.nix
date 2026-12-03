{
  lib,
  fetchurl,
  installFonts,
  nix-update-script,
  stdenvNoCC,
}:

stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "lxgw-seal";
  version = "0.001-alpha.10.8";

  src = fetchurl {
    url = "https://github.com/lxgw/LxgwSeal/releases/download/v${finalAttrs.version}/LXGWSeal-Regular.ttf";
    hash = "sha256-BhAMnQr9eWEtwM9++N3vmXzOTsIr99k/fPI4ygi6wp4=";
  };

  dontUnpack = true;
  # installFonts installs from the build directory, so stage the download
  # under its final name first.
  postPatch = "cp $src LXGWSeal-Regular.ttf";
  nativeBuildInputs = [ installFonts ];

  passthru.updateScript = nix-update-script { };

  meta = {
    description = "LXGW Seal (霞鹜篆书), a Chinese seal-script font";
    homepage = "https://github.com/lxgw/LxgwSeal";
    license = lib.licenses.ofl;
    platforms = lib.platforms.all;
  };
})
