_:
{
  networking = {
    networkmanager.enable = true;
    # No host has a cellular modem.
    modemmanager.enable = false;
  };

  services.avahi = {
    enable = true;
    nssmdns4 = true;
    openFirewall = true;
  };
}
