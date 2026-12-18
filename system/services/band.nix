{ user, ... }:

let
  home = "/home/${user.username}";
in
{
  # Band's CLI checks only ~/.claude/plugins and rejects symlinks there; Claude Code installs to ~/.config/claude.
  fileSystems."${home}/.claude/plugins" = {
    device  = "${home}/.config/claude/plugins";
    fsType  = "none";
    options = [ "bind" "nofail" ];
    depends = [ "/home" ];
  };
}
