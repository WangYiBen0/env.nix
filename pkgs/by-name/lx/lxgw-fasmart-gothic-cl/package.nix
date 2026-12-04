{
  lib,
  fetchurl,
  installFonts,
  nix-update-script,
  stdenvNoCC,
}:

stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "lxgw-fasmart-gothic-cl";
  version = "1.201";

  src = fetchurl {
    url = "https://github.com/lxgw/LxgwFasmartGothic/releases/download/v${finalAttrs.version}/LXGWFasmartGothicCL.ttf";
    hash = "sha256-/wKE1aYre/DfarCffcqzjMK/ilvQO3BcotNjxqd+6MA=";
  };

  dontUnpack = true;
  # installFonts installs from the build directory, so stage the download
  # under its final name first.
  postPatch = "cp $src LXGWFasmartGothicCL.ttf";
  nativeBuildInputs = [ installFonts ];

  passthru.updateScript = nix-update-script { };

  meta = {
    description = "LXGW Fasmart Gothic (霞鹜灰明), a Chinese sans-serif font";
    homepage = "https://github.com/lxgw/LxgwFasmartGothic";
    license = lib.licenses.ipa;
    platforms = lib.platforms.all;
    # Upstream repository is archived and no longer maintained.
    problems.deprecated = {
      message = "Upstream repository is archived and no longer maintained";
    };
  };
})
