# clipboard-panel: QML lives in dotfiles/quickshell (no rebuild). hyprctl isn't a runtimeInput:
# the wrapper prefixes PATH, so the session's hyprctl is used.
{
  lib,
  writeShellApplication,
  quickshell,
  cliphist,
  wl-clipboard,
  wtype,
  imagemagick,
  jq,
  gawk,
  gnugrep,
  coreutils,
}:

writeShellApplication {
  name = "clipboard-panel";

  runtimeInputs = [
    quickshell
    cliphist
    wl-clipboard
    wtype         # clipboard.sh select: paste into the window that had focus
    imagemagick   # thumbnails
    jq
    gawk
    gnugrep
    coreutils
  ];

  text = ''
    CONFIG_DIR="''${XDG_CONFIG_HOME:-$HOME/.config}/quickshell/clipboard-panel"

    if [ ! -d "$CONFIG_DIR" ]; then
      echo "clipboard-panel: $CONFIG_DIR missing (is the home-manager module enabled?)" >&2
      exit 1
    fi

    # The panel takes keyboard focus on open, so read the window to paste into first.
    CP_WINDOW_CLASS="$(hyprctl -j activewindow 2>/dev/null | jq -r '.class // empty' 2>/dev/null || true)"
    export CP_WINDOW_CLASS

    exec quickshell -p "$CONFIG_DIR"
  '';

  meta = {
    description = "Quickshell clipboard history panel with image thumbnails";
    mainProgram = "clipboard-panel";
    platforms = lib.platforms.linux;
  };
}
