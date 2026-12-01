# Adapted from NixOS/nixpkgs PR #547255 (pkgs/by-name/ja/jagex-launcher, commit d3961a3).
# Remove this package once jagex-launcher lands in nixpkgs and use pkgs.jagex-launcher.
{
  lib,
  fetchurl,
  appimageTools,
  makeWrapper,
}:

let
  pname = "jagex-launcher";
  version = "0.1.8";

  src = fetchurl {
    url = "https://rs-launcher-updates.runescape.com/production/linux/x64/releases/${version}/jagex-launcher-beta-linux-x86_64.AppImage";
    hash = "sha256-86ZSfIIwIvDHrBRIrZClpfUSKBasS3jMDjo/9nORmEs=";
  };

  appimageContents = appimageTools.extract {
    inherit pname version src;
    postExtract = ''
      # Remove updater configuration to prevent auto-update loops in read-only store
      rm $out/resources/app-update.yml
    '';
  };
in
appimageTools.wrapAppImage {
  # Local deviation from the PR: on our nixpkgs (26.05), wrapAppImage hands `src`
  # to `appimage-exec.sh -w`, which expects the extracted directory. Passing the
  # raw AppImage (as the PR does) makes the launcher exit immediately with
  # "realpath: '': No such file or directory". Our update.sh edits the fetchurl
  # block directly, so it doesn't need `src` to be the fetcher.
  inherit pname version;
  src = appimageContents;

  nativeBuildInputs = [ makeWrapper ];

  passthru.updateScript = ./update.sh;
  extraInstallCommands = ''
    install -Dm644 ${appimageContents}/jagex-launcher.png \
      $out/share/pixmaps/jagex-launcher.png

    install -Dm644 ${appimageContents}/jagex-launcher.desktop \
      $out/share/applications/${pname}.desktop

    substituteInPlace $out/share/applications/${pname}.desktop \
      --replace-fail 'Exec=AppRun' 'Exec=${pname}'

    wrapProgram $out/bin/${pname} \
      --set APPIMAGE_EXTRACT_AND_RUN 1 \
      --add-flags "\''${NIXOS_OZONE_WL:+\''${WAYLAND_DISPLAY:+--ozone-platform=wayland --enable-features=WaylandWindowDecorations --enable-wayland-ime=true}}"
  '';

  meta = {
    description = "Official Jagex Launcher for RuneScape game clients";
    homepage = "https://www.runescape.com/";
    downloadPage = "https://rs-launcher-updates.runescape.com/production/linux/x64/latest/";
    license = lib.licenses.unfree;
    sourceProvenance = with lib.sourceTypes; [ binaryNativeCode ];
    mainProgram = "jagex-launcher";
    platforms = [ "x86_64-linux" ];
  };
}
