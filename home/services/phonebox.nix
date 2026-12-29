{ pkgs, ... }:

let
  # `phonebox-run <command>` shows a long job on the phone and notifies when it ends.
  phonebox-run = pkgs.writeShellApplication {
    name = "phonebox-run";
    runtimeInputs = [ pkgs.curl pkgs.jq ];
    text = ''
      [ $# -gt 0 ] || { echo "usage: phonebox-run <command> [args...]" >&2; exit 2; }
      name="''${1##*/}"
      post() {
        curl -s -m 2 -o /dev/null -X POST "http://127.0.0.1:8765/api/$1" \
          -H 'Content-Type: application/json' -d "$2" || true
      }
      job() { post push/job "$(jq -nc --arg v "$1" --arg s "$name" --arg l "$2" '{title:"Job",value:$v,sub:$s,level:$l}')"; }
      job running warn
      status=0
      "$@" || status=$?
      took="$((SECONDS / 60))m $((SECONDS % 60))s"
      if [ "$status" -eq 0 ]; then result="done" level=ok; else result="failed ($status)" level=error; fi
      job "$result" "$level"
      post notify "$(jq -nc --arg t "$name $result" --arg x "after $took" --arg l "$level" '{title:$t,text:$x,level:$l}')"
      exit "$status"
    '';
  };
in
# Desk-panel agent: settings at http://127.0.0.1:8765. Config and pairings stay mutable in ~/.config/PhoneBox.
{
  home.packages = [ pkgs.phonebox phonebox-run ];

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
