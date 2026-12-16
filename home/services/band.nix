{ config, pkgs, ... }:

let
  # The seats' Claude runtime needs the active token, loaded like zsh's _claude_key_load; restart this unit after /key.
  daemon = pkgs.writeShellScript "band-daemon" ''
    for k in /persist/secrets/claude_api/*; do
      case $k in *~) ;; *) [ -f "$k" ] && . "$k" ;; esac
    done
    # Hackathon rules count whatever a seat loads as its mandate, so seats get a clean config and no memory.
    export CLAUDE_CONFIG_DIR="$HOME/.claude-band" CLAUDE_CODE_DISABLE_AUTO_MEMORY=1
    # The daemon stages only jamd into ~/.local/share/jam/daemon; seats launch their message relay from the jam beside it.
    mkdir -p "$HOME/.local/share/jam/daemon" && ln -sfn ${pkgs.band}/bin/jam "$HOME/.local/share/jam/daemon/jam"
    exec ${pkgs.band}/bin/band daemon run
  '';
in
{
  home.packages = [ pkgs.band ];

  systemd.user.services.band-daemon = {
    Unit.Description = "Band daemon (agent seats)";
    Service = {
      ExecStart   = "${daemon}";
      Environment = [ "PATH=/etc/profiles/per-user/${config.home.username}/bin:/run/current-system/sw/bin" ];  # seats spawn claude, docker, node
      Restart     = "on-failure";   # `band daemon stop` stays stopped
      RestartSec  = 3;
    };
    Install.WantedBy = [ "default.target" ];
  };
}
