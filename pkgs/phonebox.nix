# PhoneBox desktop agent from the upstream release tarball (a .NET single-file bundle).
# Update: bump version, set hash to lib.fakeHash, build, paste the hash.
{
  lib,
  stdenvNoCC,
  fetchurl,
  makeWrapper,
  gcc-unwrapped,
  android-tools,
  playerctl,
  wireplumber,
}:

stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "phonebox";
  version = "0.13.7";

  src = fetchurl {
    url = "https://github.com/ersinkoc/phonebox/releases/download/v${finalAttrs.version}/PhoneBoxAgent-${finalAttrs.version}-linux-x64.tar.gz";
    hash = "sha256-G9W60dUZ2rwQDlz7Kk4CXeQV6z7AM8skbimmhi2C6pc=";
  };

  nativeBuildInputs = [ makeWrapper ];
  sourceRoot = ".";

  # patchelf would corrupt the bundle appended to the ELF, so the interpreter comes from programs.nix-ld.
  installPhase = ''
    runHook preInstall

    mkdir -p $out/lib/phonebox
    cp -a PhoneBoxAgent libe_sqlite3.so *.json THIRD-PARTY-NOTICES.txt $out/lib/phonebox/

    # nvidia-smi lives in the system profile.
    makeWrapper $out/lib/phonebox/PhoneBoxAgent $out/bin/phonebox \
      --prefix LD_LIBRARY_PATH : ${lib.makeLibraryPath [ gcc-unwrapped.lib ]} \
      --prefix PATH : ${lib.makeBinPath [ android-tools playerctl wireplumber ]} \
      --suffix PATH : /run/current-system/sw/bin

    runHook postInstall
  '';

  meta = {
    description = "Old Android phone as a desk panel and control deck (desktop agent)";
    homepage = "https://github.com/ersinkoc/phonebox";
    license = lib.licenses.mit;
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
    platforms = [ "x86_64-linux" ];
    mainProgram = "phonebox";
  };
})
