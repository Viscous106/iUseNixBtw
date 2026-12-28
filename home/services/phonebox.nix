{ pkgs, ... }:

# Desk-panel agent: settings at http://127.0.0.1:8765. Config and pairings stay mutable in ~/.config/PhoneBox.
{
  home.packages = [ pkgs.phonebox ];

  systemd.user.services.phonebox = {
    Unit = {
      Description = "PhoneBox desk panel agent";
      After       = [ "graphical-session.target" ];
      PartOf      = [ "graphical-session.target" ];
    };
    Service = {
      ExecStart  = "${pkgs.phonebox}/bin/phonebox";
      Restart    = "on-failure";
      RestartSec = 5;
    };
    Install.WantedBy = [ "graphical-session.target" ];
  };
}
