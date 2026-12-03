{
  lib,
  fetchurl,
  installFonts,
  nix-update-script,
  stdenvNoCC,
}:

stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "lxgw-975-hei";
  version = "26.06.20";

  src = fetchurl {
    url = "https://github.com/lxgw/975Hei/releases/download/${finalAttrs.version}/LXGW975HeiSC-200W.ttf";
    hash = "sha256-nxuHw8UoQSf4F3qlFHY6ZHfqJTse5LBZIzorMb6bfsA=";
  };

  dontUnpack = true;
  # installFonts installs from the build directory, so stage the download
  # under its final name first.
  postPatch = "cp $src LXGW975HeiSC-200W.ttf";
  nativeBuildInputs = [ installFonts ];

  passthru.updateScript = nix-update-script { };

  meta = {
    description = "LXGW 975 Hei (霞鹜 975 黑), a Chinese sans-serif font family";
    homepage = "https://github.com/lxgw/975Hei";
    license = lib.licenses.ofl;
    platforms = lib.platforms.all;
  };
})
