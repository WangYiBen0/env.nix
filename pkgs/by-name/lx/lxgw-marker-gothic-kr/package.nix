{
  lib,
  fetchurl,
  installFonts,
  nix-update-script,
  stdenvNoCC,
}:

stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "lxgw-marker-gothic-kr";
  version = "1.001-fix.1";

  src = fetchurl {
    url = "https://github.com/lxgw/LxgwMarkerGothicKR/releases/download/v${finalAttrs.version}/LXGWMarkerGothicKR-Regular.ttf";
    hash = "sha256-DnX0Z96cMhgqL+jHY/zKreW1YJ1DoX79ZlOv8+LS1W0=";
  };

  dontUnpack = true;
  # installFonts installs from the build directory, so stage the download
  # under its final name first.
  postPatch = "cp $src LXGWMarkerGothicKR-Regular.ttf";
  nativeBuildInputs = [ installFonts ];

  passthru.updateScript = nix-update-script { };

  meta = {
    description = "LXGW Marker Gothic KR (霞鹜文楷 仿手写 KR), Korean variant";
    homepage = "https://github.com/lxgw/LxgwMarkerGothicKR";
    license = lib.licenses.ofl;
    platforms = lib.platforms.all;
  };
})
