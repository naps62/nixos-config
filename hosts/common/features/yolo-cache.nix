{ site, ... }:
# yolo's harmonia cache (hosts/yolo/binary-cache.nix). Off the VPN nix skips
# it after connect-timeout and builds locally.
{
  nix.settings = {
    substituters = [ "http://${site.yolo.address}:${toString site.yolo.cache.port}" ];
    trusted-public-keys = [ site.yolo.cache.publicKey ];
    # The default waits on curl's timeout, stalling rebuilds off the VPN.
    connect-timeout = 5;
    # Build from source if yolo advertises a path and the download then fails.
    fallback = true;
  };
}
