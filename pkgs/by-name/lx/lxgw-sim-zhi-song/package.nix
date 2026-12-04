{
  lib,
  fetchurl,
  installFonts,
  nix-update-script,
  stdenvNoCC,
}:

stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "lxgw-sim-zhi-song";
  version = "1.103";

  src = fetchurl {
    url = "https://github.com/lxgw/SimXiZhi/releases/download/v${finalAttrs.version}/SimZhiSong.ttf";
    hash = "sha256-Q/l68d9ck8RVDZlJrIXuurdhsXUH7NRrArU3aCtuaxM=";
  };

  dontUnpack = true;
  # installFonts installs from the build directory, so stage the download
  # under its final name first.
  postPatch = "cp $src SimZhiSong.ttf";
  nativeBuildInputs = [ installFonts ];

  passthru.updateScript = nix-update-script { };

  meta = {
    description = "Sim XiZhi (细溪知), a Chinese font";
    homepage = "https://github.com/lxgw/SimXiZhi";
    license = lib.licenses.ipa;
    platforms = lib.platforms.all;
    # Upstream repository is archived and no longer maintained.
    problems.deprecated = {
      message = "Upstream repository is archived and no longer maintained";
    };
  };
})
