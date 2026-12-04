{
  lib,
  fetchurl,
  installFonts,
  nix-update-script,
  stdenvNoCC,
}:

stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "lxgw-zhisong";
  version = "1.003";

  src = fetchurl {
    url = "https://github.com/lxgw/LxgwZhiSong/releases/download/v${finalAttrs.version}/LXGWZhiSongCL.ttf";
    hash = "sha256-lOBzRMLKHN1EqKeP2TonBETzLdfr/GN6hyYfM1Xd0og=";
  };

  dontUnpack = true;
  # installFonts installs from the build directory, so stage the download
  # under its final name first.
  postPatch = "cp $src LXGWZhiSongCL.ttf";
  nativeBuildInputs = [ installFonts ];

  passthru.updateScript = nix-update-script { };

  meta = {
    description = "LXGW ZhiSong (霞鹜紫宸宋), a Chinese serif font";
    homepage = "https://github.com/lxgw/LxgwZhiSong";
    license = lib.licenses.ipa;
    platforms = lib.platforms.all;
  };
})
