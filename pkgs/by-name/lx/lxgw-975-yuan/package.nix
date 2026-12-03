{
  lib,
  fetchurl,
  installFonts,
  nix-update-script,
  stdenvNoCC,
}:

stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "lxgw-975-yuan";
  version = "26.07.26";

  src = fetchurl {
    url = "https://github.com/lxgw/975Yuan/releases/download/${finalAttrs.version}/LXGW975YuanSC-400W.ttf";
    hash = "sha256-0U9aRToiFSXw20iHQScSy8A6hNDcRM4tItUdHBNu2aE=";
  };

  dontUnpack = true;
  # installFonts installs from the build directory, so stage the download
  # under its final name first.
  postPatch = "cp $src LXGW975YuanSC-400W.ttf";
  nativeBuildInputs = [ installFonts ];

  passthru.updateScript = nix-update-script { };

  meta = {
    description = "LXGW 975 Yuan (霞鹜 975 元), a Chinese sans-serif font family";
    homepage = "https://github.com/lxgw/975Yuan";
    license = lib.licenses.ofl;
    platforms = lib.platforms.all;
  };
})
