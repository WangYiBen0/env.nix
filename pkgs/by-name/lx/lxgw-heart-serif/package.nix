{
  lib,
  fetchurl,
  installFonts,
  nix-update-script,
  stdenvNoCC,
}:

stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "lxgw-heart-serif";
  version = "1.011";

  src = fetchurl {
    url = "https://github.com/lxgw/LxgwHeartSerif/releases/download/v${finalAttrs.version}/LXGWHeartSerif.ttf";
    hash = "sha256-wxrRWxs+7mM/90rD17ZECnO+coalCK0ZD/u1SzzWHDE=";
  };

  dontUnpack = true;
  # installFonts installs from the build directory, so stage the download
  # under its final name first.
  postPatch = "cp $src LXGWHeartSerif.ttf";
  nativeBuildInputs = [ installFonts ];

  passthru.updateScript = nix-update-script { };

  meta = {
    description = "LXGW Heart Serif (霞鹜文楷心宋), a Chinese serif font";
    homepage = "https://github.com/lxgw/LxgwHeartSerif";
    license = lib.licenses.ipa;
    platforms = lib.platforms.all;
    # Upstream repository is archived and no longer maintained.
    problems.deprecated = {
      message = "Upstream repository is archived and no longer maintained";
    };
  };
})
