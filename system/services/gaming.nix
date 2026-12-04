{ pkgs, ... }:

{
  programs.steam = {
    enable = true;
    gamescopeSession.enable      = true;
    remotePlay.openFirewall      = true;
    dedicatedServer.openFirewall = false;
    extraCompatPackages = [ pkgs.proton-ge-bin ];
  };

  # Launch options: gamemoderun %command%  /  mangohud %command%
  programs.gamemode.enable = true;

  environment.systemPackages = with pkgs; [
    nvtopPackages.full             # GPU monitor
    mangohud                       # in-game FPS/GPU overlay
    lutris                         # non-Steam game library
    wineWowPackages.stable         # Wine for Lutris (32+64-bit)
  ];
}
