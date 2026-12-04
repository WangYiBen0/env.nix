{
  lib,
  fetchurl,
  installFonts,
  nix-update-script,
  stdenvNoCC,
}:

stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "lxgw-fanmei-ming";
  version = "1.000";

  src = fetchurl {
    url = "https://github.com/lxgw/Fanmei/releases/download/v${finalAttrs.version}/Fanmei-Ming.ttf";
    hash = "sha256-cB4KYwhE26CIZBSvLQy3XUDA81ACHmACDUmzoWGp620=";
  };

  dontUnpack = true;
  # installFonts installs from the build directory, so stage the download
  # under its final name first.
  postPatch = "cp $src Fanmei-Ming.ttf";
  nativeBuildInputs = [ installFonts ];

  passthru.updateScript = nix-update-script { };

  meta = {
    description = "Fanmei (梵米), a Chinese sans-serif font";
    homepage = "https://github.com/lxgw/Fanmei";
    license = lib.licenses.bsd0;
    platforms = lib.platforms.all;
    # Upstream repository is archived and no longer maintained.
    problems.deprecated = {
      message = "Upstream repository is archived and no longer maintained";
    };
  };
})
