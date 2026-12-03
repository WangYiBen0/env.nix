{
  lib,
  fetchurl,
  installFonts,
  nix-update-script,
  stdenvNoCC,
}:

stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "lxgw-neo-xi-hei-code";
  version = "26.11.10";

  src = fetchurl {
    url = "https://github.com/lxgw/NeoXiHei-Code/releases/download/26.11.10/NeoXiHeiCode-Regular.ttf";
    hash = "sha256-bsD3xvR6tQ9Jw89bpB2yjpSRZvLmnWiW5vlIW+9RrRo=";
  };

  dontUnpack = true;
  # installFonts installs from the build directory, so stage the download
  # under its final name first.
  postPatch = "cp $src NeoXiHeiCode-Regular.ttf";
  nativeBuildInputs = [ installFonts ];

  passthru.updateScript = nix-update-script { };

  meta = {
    description = "LXGW Neo XiHei Code (霞鹜新溪黑代码), a monospace Chinese sans-serif font";
    homepage = "https://github.com/lxgw/NeoXiHei-Code";
    license = lib.licenses.ipa;
    platforms = lib.platforms.all;
    # Upstream repository is archived and no longer maintained.
    problems.deprecated = {
      message = "Upstream repository is archived and no longer maintained";
    };
  };
})
