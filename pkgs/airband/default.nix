{
  lib,
  stdenvNoCC,
  fetchurl,
  _7zz,
}:

# The source build needs Xcode's actool and the macOS 26 SDK. macOS also binds
# the microphone grant to the code signature, so this package uses the signed
# and notarized release bundle.
stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "airband";
  version = "1.1.0";

  # Tangled names each release artifact by an opaque id. The update feed at
  # https://kaeden.codes/apps/airband/appcast.xml lists the id for each version.
  src = fetchurl {
    url = "https://tangled.org/kaeden.codes/airband/artifacts/3n3unn3gdfsb4";
    name = "Airband-${finalAttrs.version}.dmg";
    hash = "sha256-BiSw3v+eGFCVITjuNhggDsL3wSELBhRbryf/HXeM3jg=";
  };

  nativeBuildInputs = [ _7zz ];

  # The image is APFS, which undmg cannot read. -sns- stops 7zz from writing
  # extended attributes as extra files, which breaks the code signature.
  unpackCmd = "7zz x -snld -sns- $curSrc";

  sourceRoot = ".";

  installPhase = ''
    runHook preInstall
    mkdir -p $out/Applications $out/bin
    cp -R Airband.app $out/Applications/
    ln -s $out/Applications/Airband.app/Contents/MacOS/Airband $out/bin/airband
    runHook postInstall
  '';

  # Any change to the bundle breaks its code signature.
  dontFixup = true;

  meta = {
    description = "Keep AirPods in high-quality stereo while the microphone is in use";
    homepage = "https://tangled.org/kaeden.codes/airband";
    changelog = "https://tangled.org/kaeden.codes/airband/tags/v${finalAttrs.version}";
    license = lib.licenses.mit;
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
    platforms = [ "aarch64-darwin" ];
    mainProgram = "airband";
  };
})
