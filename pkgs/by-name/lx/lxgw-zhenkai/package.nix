{
  lib,
  fetchurl,
  installFonts,
  nix-update-script,
  stdenvNoCC,
}:

stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "lxgw-zhenkai";
  version = "0.828";

  src = fetchurl {
    url = "https://github.com/lxgw/LxgwZhenKai/releases/download/v${finalAttrs.version}/LXGWZhenKaiSlabGB-Regular.ttf";
    hash = "sha256-PO8Ef7GM7uUnDJbKH0Qub7hoRf2mYf512RIwGpm/zVs=";
  };

  dontUnpack = true;
  # installFonts installs from the build directory, so stage the download
  # under its final name first.
  postPatch = "cp $src LXGWZhenKaiSlabGB-Regular.ttf";
  nativeBuildInputs = [ installFonts ];

  passthru.updateScript = nix-update-script { };

  meta = {
    description = "Slab variant of a bolder weight, AI-assisted font derived from LXGW Wenkai";
    homepage = "https://github.com/lxgw/LxgwZhenKai";
    license = lib.licenses.ofl;
    platforms = lib.platforms.all;
  };
})
