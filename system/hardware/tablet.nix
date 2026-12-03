{ ... }:

{
  # Maps the Huion pad buttons/ring to key combos; presets are made in its GUI, loaded at login.
  services.input-remapper = {
    enable          = true;
    enableUdevRules = true;   # reapply the preset when the tablet is replugged
  };
}
