# Package overrides and local packages, applied to both NixOS and home-manager
# (home-manager uses useGlobalPkgs).
inputs: final: prev: {
  # Hyprland flake build: wrapRuntimeDeps = false skips hyprland-guiutils (fails upstream), and
  # glaze is pinned to 7.2.0 because Hyprland 0.56 needs 7.x (nixpkgs has 8.x).
  hyprland-pinned = inputs.hyprland.packages.${prev.stdenv.hostPlatform.system}.hyprland.override {
    wrapRuntimeDeps = false;
    glaze-hyprland = prev.glaze.overrideAttrs (old: {
      version = "7.2.0";
      patches = [ ];  # nixpkgs' patch targets 8.x
      src = prev.fetchFromGitHub {
        owner = "stephenberry";
        repo  = "glaze";
        rev   = "v7.2.0";
        hash  = "sha256-f3NVRi3SXKo42hn0WCw7JsOK3EkdOVJIcuzhPorKjFY=";
      };
    });
  };

  # claude-code from its own pinned input so it can move faster than the
  # system snapshot (see nixpkgs-claude in flake.nix).
  claude-code = (import inputs.nixpkgs-claude {
    system = prev.stdenv.hostPlatform.system;
    config.allowUnfree = true;
  }).claude-code;

  # Local packages (pkgs/).
  opera            = final.callPackage ../pkgs/opera.nix { };            # dropped from nixpkgs; repacks the official .deb
  wallpaper-picker = final.callPackage ../pkgs/wallpaper-picker.nix { }; # SUPER+W, docs/design/wallpaper-picker.md
  rope-select      = final.callPackage ../pkgs/rope-select.nix { };      # region selector for screenshot/record
  clipboard-panel  = final.callPackage ../pkgs/clipboard-panel.nix { };  # SUPER+V, docs/design/clipboard-panel.md
  codex-whoami     = final.callPackage ../pkgs/codex-whoami.nix { };
  claude-whoami    = final.callPackage ../pkgs/claude-whoami.nix { };
  solc-bin         = final.callPackage ../pkgs/solc-bin.nix { };         # pinned solc builds for web3.nix
  wispr-flow       = final.callPackage ../pkgs/wispr-flow.nix { };       # dictation, run by home/services/wispr-flow.nix
  band             = final.callPackage ../pkgs/band.nix { };             # Band agent rooms, run by home/services/band.nix
  phonebox         = final.callPackage ../pkgs/phonebox.nix { };         # phone desk panel agent, run by home/services/phonebox.nix

  # atuin from its own pinned input (nixpkgs-atuin in flake.nix) with stable row numbers and deduplicated results;
  # builds locally, so tests/opt-level are cut. The patches target that version: rebase them when bumping it.
  atuin = (import inputs.nixpkgs-atuin {
    system = prev.stdenv.hostPlatform.system;
  }).atuin.overrideAttrs (old: {
    patches = (old.patches or [ ]) ++ [
      ../pkgs/atuin-number-all-rows.patch
      ../pkgs/atuin-dedup-search-results.patch
    ];
    doCheck = false;
    CARGO_PROFILE_RELEASE_OPT_LEVEL = "1";
  });
}
