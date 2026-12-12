{ pkgs, user, ... }:

{
  # Account details come from identity.nix (setup.sh rewrites it on install).
  users.users.${user.username} = {
    isNormalUser = true;
    shell        = pkgs.zsh;
    # docker: use the daemon without sudo (group membership is root-equivalent).
    extraGroups  = [ "wheel" "networkmanager" "video" "audio" "input" "docker" ];
    # Applied only when the account is created, so `passwd` keeps working.
    initialHashedPassword = user.hashedPassword;
    # Windows PC (virul): key login, since its password prompt rejects the right password.
    openssh.authorizedKeys.keys = [
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIEIuWOClCTOw2H2T4/l4OlxuMBsdz2ovL42I8znvjfJu"
    ];
  };

  security.sudo.wheelNeedsPassword = false;
}
