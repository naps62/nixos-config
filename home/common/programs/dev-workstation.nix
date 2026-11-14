{ pkgs, ... }:
{
  home.packages = with pkgs; [
    doctl
    awscli2
    bruno
    coturn
    usbutils
    ktlint
  ];
}
