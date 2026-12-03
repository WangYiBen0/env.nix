{
  lib,
  fetchurl,
  installFonts,
  nix-update-script,
  stdenvNoCC,
}:

stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "lxgw-b5-xihei";
  version = "1.003";

  src = fetchurl {
    url = "https://github.com/lxgw/B5XiZhi/releases/download/v${finalAttrs.version}/B5XiHei.ttf";
    hash = "sha256-6+78rPnY4eMu1Q3tWFrTG1a6rne+MIUERgukZdpo3II=";
  };

  dontUnpack = true;
  # installFonts installs from the build directory, so stage the download
  # under its final name first.
  postPatch = "cp $src B5XiHei.ttf";
  nativeBuildInputs = [ installFonts ];

  passthru.updateScript = nix-update-script { };

  meta = {
    description = "B5 XiHei (B5溪黑), a Chinese sans-serif font";
    homepage = "https://github.com/lxgw/B5XiZhi";
    license = lib.licenses.ipa;
    platforms = lib.platforms.all;
    # Upstream repository is archived and no longer maintained.
    problems.deprecated = {
      message = "Upstream repository is archived and no longer maintained";
    };
  };
})
