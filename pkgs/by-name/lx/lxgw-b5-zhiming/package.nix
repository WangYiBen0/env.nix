{
  lib,
  fetchurl,
  installFonts,
  nix-update-script,
  stdenvNoCC,
}:

stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "lxgw-b5-zhiming";
  version = "1.003";

  src = fetchurl {
    url = "https://github.com/lxgw/B5XiZhi/releases/download/v${finalAttrs.version}/B5ZhiMing.ttf";
    hash = "sha256-eyZKFt9O7WYIQYXnFrdtkqYSNwf5iO5Nds7PeIx3Trs=";
  };

  dontUnpack = true;
  # installFonts installs from the build directory, so stage the download
  # under its final name first.
  postPatch = "cp $src B5ZhiMing.ttf";
  nativeBuildInputs = [ installFonts ];

  passthru.updateScript = nix-update-script { };

  meta = {
    description = "B5 ZhiMing (B5知明), a Chinese sans-serif font";
    homepage = "https://github.com/lxgw/B5XiZhi";
    license = lib.licenses.ipa;
    platforms = lib.platforms.all;
    # Upstream repository is archived and no longer maintained.
    problems.deprecated = {
      message = "Upstream repository is archived and no longer maintained";
    };
  };
})
