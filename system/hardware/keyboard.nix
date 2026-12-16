{ config, pkgs, lib, ... }:

{
  # ── kanata — kernel-level key remapping ───────────────────────────────────
  # One instance per config: a kanata instance applies a single layout to every device it grabs.
  services.kanata = {
    enable = true;

    keyboards.main = {
      extraDefCfg = ''
        process-unmapped-keys yes
        linux-device-detect-mode keyboard-only
        linux-dev-names-exclude ("Wispr Flow Linux Helper")
      '';

      config = ''
        (defsrc)

        ;; Hold = modifier, decided by the next key press; the huge timeout means a slow tap still types.
        (defalias
          tb (tap-hold-press 0 20000 tab lctl)
          bs (tap-hold-press 0 20000 bksl lctl)
          cp (tap-hold-press 0 20000 esc lalt)
          en (tap-hold-press 0 20000 ret lalt)
          sp (tap-hold-press 0 20000 spc (multi rctl (layer-while-held mouse)))
          es (tap-hold-press 0 20000 esc (multi rctl (layer-while-held escfn)))
          sh (one-shot 20000 lsft)
        )

        (deflayermap (base)
          tab @tb  bksl @bs  caps @cp  ret @en  spc @sp
          lsft @sh  rsft @sh  esc @es
          lalt lmet  ralt rmet)

        ;; Hold Space: Ctrl (right one, so Tab's left Ctrl survives the unmod) for unmapped keys, mouse and arrows on the mapped ones.
        (deflayermap (mouse)
          caps (unmod (rctl) mlft)
          ret  (unmod (rctl) mrgt)
          j    (unmod (rctl) left)
          p    (unmod (rctl) right)
          v    (unmod (rctl) up)
          c    (unmod (rctl) down)
          b    (unmod (rctl) spc))

        ;; Hold physical Esc: right Ctrl for everything unmapped.
        (deflayermap (escfn)
          del  (unmod (rctl) f24)
          lsft (unmod (rctl) caps)
          rsft (unmod (rctl) caps))
      '';
    };

    # Wispr Flow's virtual keyboard sends US key positions (its paste is the US V key), so move
    # each letter to its Dvorak position; Ctrl+V then reaches apps as Ctrl+v.
    keyboards.wispr-flow = {
      extraDefCfg = ''
        linux-dev-names-include ("Wispr Flow Linux Helper")
      '';

      config = ''
        (defsrc)
        (deflayermap (dvorak)
          b n  c i  d h  e d  f y  g u  h j  i g  j c
          k v  l p  n l  o s  p r  q x  r o  s ;  t k
          u f  v .  w ,  x b  y t  z /)
      '';
    };
  };

  # ── TTY console keyboard ──────────────────────────────────────────────────
  console = {
    useXkbConfig = true;  # derives keymap from services.xserver.xkb below
    font       = "Lat2-Terminus16";
    earlySetup = true;   # active in initrd so LUKS/root prompts use dvp
  };

  # ── Xkb (consumed by Hyprland/Wayland via libxkbcommon) ───────────────────────
  services.xserver.xkb = {
    layout  = "us,us";  # dvp primary, plain us fallback — matches live kb_layout
    variant = "dvp,";   # switch with hyprctl switchxkblayout all next
    options = "";      # kanata handles caps/mod remapping at kernel level
  };

  # Lets the logged-in user open the R75's hidraw nodes, so VIA (WebHID) can configure it.
  # Must be a 70- rule: uaccess in 99-local.rules is applied too late.
  services.udev.packages = [
    (pkgs.writeTextDir "etc/udev/rules.d/70-via-r75.rules" ''
      KERNEL=="hidraw*", SUBSYSTEM=="hidraw", ATTRS{idVendor}=="342d", ATTRS{idProduct}=="e484", TAG+="uaccess"
    '')
  ];

  # /dev/uinput for the input group (kanata, Wispr Flow, input-remapper).
  services.udev.extraRules = ''
    KERNEL=="uinput", GROUP="input", MODE="0660"
  '';
}
