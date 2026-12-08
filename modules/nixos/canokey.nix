{
  lib,
  config,
  pkgs,
  ...
}:

lib.mkIf config.machine.modules.canokey.enable {
  # The CanoKey Canary exposes four interfaces on one USB device: FIDO2/U2F as
  # hidraw, PIV/OpenPGP/OATH as a CCID smart card, WebUSB for the browser
  # console, and an OTP keyboard. Only FIDO2 works without a daemon; every
  # other applet needs pcscd in front of the CCID interface, so the daemon has
  # to run even though the key also looks like a plain FIDO token.
  services.pcscd.enable = true;

  # Upstream's rules (docs.canokeys.org/userguide/setup) hand the device to
  # `plugdev` or open the WebUSB endpoint to the world with MODE=0666. That
  # endpoint can erase and reflash the key, so use logind's uaccess ACL
  # instead: only the user holding the foreground session gets write access,
  # and the rule is dropped again on logout. The reader property is what lets
  # pcsc-lite find the CCID interface at all.
  services.udev.extraRules = ''
    # CanoKey Canary (20a0:42d4) — smart card applets
    SUBSYSTEM=="usb", ATTR{idVendor}=="20a0", ATTR{idProduct}=="42d4", ENV{ID_SMARTCARD_READER}="1", TAG+="uaccess"

    # CanoKey Canary — FIDO2/U2F and WebUSB
    KERNEL=="hidraw*", SUBSYSTEM=="hidraw", ATTRS{idVendor}=="20a0", ATTRS{idProduct}=="42d4", TAG+="uaccess"
    SUBSYSTEM=="usb", ATTR{idVendor}=="20a0", ATTR{idProduct}=="42d4", TAG+="uaccess"
  '';

  environment.systemPackages = with pkgs; [
    pcsc-tools # pcsc_scan, to prove the card is detected
    opensc # pkcs11-tool, pkcs15-tool
    libfido2 # fido2-token, for the FIDO2 side
  ];
}
