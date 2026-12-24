{
  lib,
  stdenvNoCC,
  flutter350,
  fetchFromGitHub,
  fetchzip,
  applyPatches,
  patchelf,
  nodejs_22,
  xdg-utils,
  gtk3,
  glib,
  libsecret,
  libayatana-appindicator,
  libpulseaudio,
  libdrm,
  libgbm,
  libGL,
  libx11,
  libxcomposite,
  libxdamage,
  libxext,
  libxfixes,
  libxrandr,
  sherpa-onnx,
  onnxruntime,
  sqlite,
  sqlcipher,
  writeScript,
}:

let
  pubspecLock = lib.importJSON ./pubspec.lock.json;

  # flutter_webrtc 1.6.3 vendors libwebrtc m150.7871.07, newer than the
  # versions nixpkgs' built-in source builder knows about. The libwebrtc
  # release is upstream's official prebuilt WebRTC SDK; rebuilding WebRTC
  # itself is not practical inside a Nix build.
  libwebrtcVersion = "libwebrtc.m150.7871.07";
  libwebrtc = applyPatches {
    pname = "libwebrtc";
    version = libwebrtcVersion;

    src = fetchzip {
      url = "https://github.com/webrtc-sdk/libwebrtc/releases/download/${libwebrtcVersion}/libwebrtc-linux-x64-release.zip";
      hash = "sha256-vUyg8YDjNlrcuODXRfhJ2jK+syRfScbz7QLI60/Vzas=";
      meta.platforms = [ "x86_64-linux" ];
    };

    nativeBuildInputs = [ patchelf ];

    postPatch = ''
      patchelf lib/libwebrtc.so --add-rpath ${
        lib.makeLibraryPath [
          libdrm
          libgbm
        ]
      }
    '';

  };
in
flutter350.buildFlutterApplication (finalAttrs: {
  pname = "dsh-go";
  version = "2.3.3";

  src = fetchFromGitHub {
    owner = "ccch1mneyyy";
    repo = "dsh-Go";
    tag = "v${finalAttrs.version}";
    hash = "sha256-xh5SSKzbhBD8Zqd4q9wJAOcAV4TUq2LST4GED2+7TfE=";
  };

  sourceRoot = "${finalAttrs.src.name}/app";

  inherit pubspecLock;

  # DSH Go is a Flutter desktop app. Its Linux bundle is the CMake output
  # under build/linux/x64/release/bundle: dsh_go, lib/, and data/. Flutter's
  # loader resolves lib/ and data/ relative to the executable, so the bundle
  # stays inside $out/app/dsh-go and $out/bin/dsh_go is a wrapper.
  #
  # The app finds Node 22 either at <exe dir>/data/node/node or as `node` on
  # PATH. We deliberately do not ship a downloaded Node tarball; nixpkgs'
  # Node 22 is placed on the wrapper PATH instead.
  #
  # The pubspec.lock has several sibling path packages (../packages/... and
  # ../runtime/agent-host). Keeping the full repository as src lets pub2nix
  # and Flutter resolve them, while sourceRoot only changes the build cwd to
  # app/.
  nativeBuildInputs = [
    patchelf
  ];

  buildInputs = [
    gtk3
    libsecret
    libayatana-appindicator
    libpulseaudio
    libdrm
    libgbm
    libGL
    libx11
    libxcomposite
    libxdamage
    libxext
    libxfixes
    libxrandr
  ];

  # The sherpa-onnx pub plugin ships precompiled .so files; replace them with
  # nixpkgs' source-built sherpa-onnx and onnxruntime via LD_LIBRARY_PATH.
  runtimeDependencies = [
    sherpa-onnx
    onnxruntime
    glib
    libx11
    libxcomposite
    libxdamage
    libxext
    libxfixes
    libxrandr
  ];

  customSourceBuilders = {
    sqlite3 =
      { version, src, ... }:
      stdenvNoCC.mkDerivation {
        pname = "sqlite3";
        inherit version src;
        inherit (src) passthru;

        # Mirror nixpkgs' sqlite3 builder, but point the runtime dependency at
        # nixpkgs' source-built sqlcipher instead of downloading the prebuilt
        # libsqlcipher.x64.linux.so release asset.
        setupHook = writeScript "${finalAttrs.pname}-sqlite3-setup-hook" ''
          sqliteFixupHook() {
            runtimeDependencies+=('${lib.getLib sqlite}')
            runtimeDependencies+=('${lib.getLib sqlcipher}')
          }

          preFixupHooks+=(sqliteFixupHook)
        '';

        postPatch = ''
          substituteInPlace lib/src/hook/compile/description.dart \
            --replace-fail "return fromGitHub(LibraryType.sqlite3);" "return LookupSystem('sqlite3');"

          substituteInPlace lib/src/hook/compile/description.dart \
            --replace-fail "return fromGitHub(LibraryType.sqlcipher);" "return LookupSystem('sqlcipher');"
        '';

        installPhase = ''
          runHook preInstall
          cp --recursive . "$out"
          runHook postInstall
        '';

        meta.platforms = lib.platforms.linux;
      };

    flutter_webrtc =
      { version, src, ... }:
      stdenvNoCC.mkDerivation {
        pname = "flutter_webrtc";
        inherit version src;
        inherit (src) passthru;

        propagatedBuildInputs = [ libpulseaudio.dev ];

        postPatch = ''
          substituteInPlace third_party/CMakeLists.txt \
            --replace-fail "\''${LIBWEBRTC_THIRD_PARTY_DIR}/downloads/\''${LIBWEBRTC_ASSET}.zip" ${libwebrtc}
          ln -s ${libwebrtc} third_party/libwebrtc
        '';

        installPhase = ''
          runHook preInstall
          cp -r ./ -T "$out/"
          runHook postInstall
        '';

        meta.platforms = lib.platforms.linux;
      };

    sherpa_onnx_linux =
      { version, src, ... }:
      stdenvNoCC.mkDerivation {
        pname = "sherpa_onnx_linux";
        inherit version src;
        inherit (src) passthru;

        postPatch = ''
          rm -rf linux/x64 linux/aarch64

          # Keep nixpkgs' source-built libraries on the runtime library path
          # instead of installing the precompiled blobs bundled in the pub
          # package.
          sed -i '/set(sherpa_onnx_linux_bundled_libraries/,/^)/c\set(sherpa_onnx_linux_bundled_libraries "" PARENT_SCOPE)' \
            linux/CMakeLists.txt
        '';

        installPhase = ''
          runHook preInstall
          cp -r ./ -T "$out/"
          runHook postInstall
        '';
      };
  };

  postPatch = ''
    # Flutter's generated plugin code is built with the host compiler, whose
    # newer warnings otherwise trip the template's -Werror.
    substituteInPlace linux/CMakeLists.txt \
      --replace-fail "PRIVATE -Wall -Werror" "PRIVATE -Wall"
  '';

  extraWrapProgramArgs = [
    "--prefix"
    "PATH"
    ":"
    (lib.makeBinPath [
      nodejs_22
      xdg-utils
    ])
  ];

  postInstall = ''
    install -Dm644 ../tooling/desktop/dsh-go.desktop \
      "$out/share/applications/dsh-go.desktop"
    install -Dm644 "$out/app/dsh-go/data/flutter_assets/desktop/app_icon.png" \
      "$out/share/icons/hicolor/256x256/apps/dsh-go.png"
    ln -s dsh_go "$out/bin/dsh-go"
  '';

  # patchelf --shrink-rpath drops the bare $ORIGIN entry from the Flutter
  # plugins, so they can no longer find libflutter_linux_gtk.so/libwebrtc.so
  # in the bundle's lib/ next to them. Put it back after the shrink pass.
  postFixup = ''
    for lib in "$out/app/dsh-go/lib"/*.so; do
      patchelf --set-rpath "\$ORIGIN:$(patchelf --print-rpath "$lib")" "$lib"
    done
  '';

  doInstallCheck = true;
  installCheckPhase = ''
    runHook preInstallCheck

    test -x "$out/bin/dsh_go"
    test -x "$out/bin/dsh-go"
    test -f "$out/app/dsh-go/lib/libflutter_linux_gtk.so"
    test -f "$out/app/dsh-go/lib/libapp.so"
    test -f "$out/app/dsh-go/data/flutter_assets/desktop/app_icon.png"
    test -f "$out/share/applications/dsh-go.desktop"
    test -f "$out/share/icons/hicolor/256x256/apps/dsh-go.png"
    grep -q '${lib.makeBinPath [ nodejs_22 ]}' "$out/bin/dsh_go"
    test "$("${nodejs_22}/bin/node" --version)" != ""

    # Every ELF in the bundle must resolve its shared objects through the
    # wrapper's LD_LIBRARY_PATH and the RPATHs (Flutter plugins load by
    # dlopen, so a clean ldd run catches missing X11/GLib/WebRTC libs).
    wrapperLibs=$(sed -n "s/.*LD_LIBRARY_PATH=.*'\(\/nix\/store\/[^']*\)'.*/\1/p" "$out/bin/dsh_go" | sort -u | paste -sd:)
    for elf in "$out/app/dsh-go/dsh_go" "$out/app/dsh-go/lib"/*.so; do
      if LD_LIBRARY_PATH="$wrapperLibs" ldd "$elf" | grep -q 'not found'; then
        echo "unresolved shared library in $elf" >&2
        LD_LIBRARY_PATH="$wrapperLibs" ldd "$elf" >&2
        exit 1
      fi
    done

    runHook postInstallCheck
  '';

  meta = {
    description = "Remote client and companion for DeepSeek Harness and coding agents";
    homepage = "https://github.com/ccch1mneyyy/dsh-Go";
    license = lib.licenses.agpl3Plus;
    mainProgram = "dsh-go";
    platforms = [ "x86_64-linux" ];
  };
})
