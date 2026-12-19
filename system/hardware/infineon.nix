{ pkgs, ... }:

{
  # Lets the logged-in user open the KitProg3 probe (serial + CMSIS-DAP) without root.
  # Must be a 70- rule: uaccess in 99-local.rules is applied too late.
  services.udev.packages = [
    (pkgs.writeTextDir "etc/udev/rules.d/70-infineon-kitprog3.rules" ''
      SUBSYSTEM=="usb", ATTR{idVendor}=="04b4", ATTR{idProduct}=="f155", TAG+="uaccess"
      SUBSYSTEM=="tty", ATTRS{idVendor}=="04b4", ATTRS{idProduct}=="f155", TAG+="uaccess"
    '')
  ];
}
