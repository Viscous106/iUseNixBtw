{ pkgs, ... }:

{
  # ASUS ROG tools: asusd + rog-control-center, and supergfxd for GPU modes.
  # Both just idle on non-ASUS hardware.
  programs.rog-control-center.enable = true;
  services.supergfxd.enable = true;

  # Performance on AC, Balanced on battery; asusd switches on plug/unplug.
  services.asusd.asusdConfig.text = ''
    (
        charge_control_end_threshold: 80,
        base_charge_control_end_threshold: 80,
        disable_nvidia_powerd_on_battery: true,
        ac_command: "",
        bat_command: "",
        platform_profile_linked_epp: true,
        platform_profile_on_battery: Balanced,
        change_platform_profile_on_battery: true,
        platform_profile_on_ac: Performance,
        change_platform_profile_on_ac: true,
        profile_quiet_epp: Power,
        profile_balanced_epp: BalancePower,
        profile_custom_epp: Performance,
        profile_performance_epp: Performance,
        ac_profile_tunings: {
            Performance: (
                enabled: false,
                group: {},
            ),
            Quiet: (
                enabled: false,
                group: {},
            ),
        },
        dc_profile_tunings: {
            Quiet: (
                enabled: false,
                group: {},
            ),
            Balanced: (
                enabled: false,
                group: {},
            ),
            Performance: (
                enabled: false,
                group: {},
            ),
        },
        armoury_settings: {},
    )
  '';

  # OpenRGB on demand (not the always-on server); udev rules + i2c-dev let it
  # run without sudo and reach motherboard RGB headers.
  services.udev.packages = [ pkgs.openrgb ];
  boot.kernelModules     = [ "i2c-dev" ];

  environment.systemPackages = with pkgs; [
    openrgb
    openrgb-plugin-effects
  ];
}
