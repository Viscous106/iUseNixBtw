# Band (desktop app + `band` CLI + `jamd` daemon) repacked from the official .debs. The URLs only serve
# "latest", so a new upstream release breaks the hashes: bump version, lib.fakeHash, build, paste hashes.
{
  lib,
  stdenvNoCC,
  fetchurl,
  dpkg,
  autoPatchelfHook,
  wrapGAppsHook3,
  makeWrapper,
  cairo,
  dbus,
  gcc-unwrapped,
  gdk-pixbuf,
  glib,
  gtk3,
  libayatana-appindicator,
  libsoup_3,
  webkitgtk_4_1,
}:

stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "band";
  version = "0.6.3";

  srcs = [
    (fetchurl {
      url = "https://downloads.band.ai/desktop/latest/linux/band-amd64.deb";
      hash = "sha256-jyxnopt7cEdXVu0Ey+SfyL2VqNx2uIARFGSsMLpELfE=";
    })
    (fetchurl {
      url = "https://downloads.band.ai/desktop/latest/linux/jam-amd64.deb";
      hash = "sha256-VlOJhpb9rldoWFOqJL93fKP4RGsYmc5MYpfgo8CxY5o=";
    })
  ];

  nativeBuildInputs = [ dpkg autoPatchelfHook wrapGAppsHook3 makeWrapper ];
  buildInputs = [ cairo dbus gcc-unwrapped.lib gdk-pixbuf glib gtk3 libsoup_3 webkitgtk_4_1 ];

  # The tray icon library is dlopened, so it is not a DT_NEEDED dep.
  appendRunpaths = [ (lib.makeLibraryPath [ libayatana-appindicator ]) ];

  # Stripping would alter the vendor binaries for no gain.
  dontStrip = true;
  # Wrapped by hand below so the extra flags land in one wrapper.
  dontWrapGApps = true;

  unpackPhase = ''
    runHook preUnpack
    for s in $srcs; do dpkg-deb -x $s .; done
    runHook postUnpack
  '';

  installPhase = ''
    runHook preInstall

    mkdir -p $out/lib $out/share
    install -Dm755 -t $out/bin usr/bin/band usr/bin/jam usr/bin/jamd usr/bin/band-desktop
    cp -a usr/lib/Band $out/lib/Band
    cp -a usr/share/applications usr/share/icons $out/share/

    runHook postInstall
  '';

  # Wayland + NVIDIA exits at launch with a protocol error unless the DMA-BUF renderer is off (Band's troubleshooting page).
  # The session's LD_LIBRARY_PATH would shadow the RUNPATH with other glibc builds.
  postFixup = ''
    wrapProgram $out/bin/band-desktop \
      "''${gappsWrapperArgs[@]}" \
      --set WEBKIT_DISABLE_DMABUF_RENDERER 1 \
      --unset LD_LIBRARY_PATH
  '';

  meta = {
    description = "Band desktop app, CLI and daemon (connects coding agents through Band rooms)";
    homepage = "https://www.band.ai";
    license = lib.licenses.unfree;
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
    platforms = [ "x86_64-linux" ];
    mainProgram = "band";
  };
})
