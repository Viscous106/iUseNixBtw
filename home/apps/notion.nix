{ ... }:

{
  # Official Notion Desktop for Linux is only distributed as a Flatpak (app.linux-packages.notion.com).
  services.flatpak = {
    enable = true;
    remotes = [
      {
        name = "flathub";
        location = "https://dl.flathub.org/repo/flathub.flatpakrepo";
      }
      {
        name = "notion";
        location = "https://app.linux-packages.notion.com/notion.flatpakrepo";
      }
    ];
    packages = [
      {
        appId = "com.notion.app.desktop.notion";
        origin = "notion";
      }
    ];
    update.auto = {
      enable = true;
      onCalendar = "weekly";
    };
  };
}
