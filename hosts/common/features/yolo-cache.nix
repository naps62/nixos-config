_:
# yolo's harmonia cache (hosts/yolo/binary-cache.nix). Off the VPN nix skips
# it after connect-timeout and builds locally.
{
  nix.settings = {
    substituters = [ "http://10.7.10.2:5000" ];
    trusted-public-keys = [ "yolo-1:tVxZ1ZytZcR3zp4pIK+27NteyoYIH95sy2Y/U21kFH8=" ];
    # The default waits on curl's timeout, stalling rebuilds off the VPN.
    connect-timeout = 5;
    # Build from source if yolo advertises a path and the download then fails.
    fallback = true;
  };
}
