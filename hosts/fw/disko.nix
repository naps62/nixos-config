# Disk layout for fw, applied by disko at install time (see INSTALL.md).
# Same layout as arrakis: an unencrypted EFI partition, a LUKS2 ext4 root and
# a LUKS2 swap partition at the end of the disk for hibernation. disko also
# generates the matching fileSystems, LUKS and swap entries, addressed by
# partition label, so there are no UUIDs to copy.
#
# Use the same passphrase for both LUKS volumes: systemd's initrd retries the
# cached passphrase on the second volume, so boot asks only once.
let
  # Both must be confirmed on the real machine before installing.
  # Check the internal disk with `lsblk`.
  disk = "/dev/nvme0n1";
  # Sized for 32 GB of RAM plus headroom, so a full hibernation image fits.
  swapSize = "36G";
in
{
  disko.devices.disk.main = {
    type = "disk";
    device = disk;
    content = {
      type = "gpt";
      partitions = {
        ESP = {
          priority = 1;
          size = "1G";
          type = "EF00";
          content = {
            type = "filesystem";
            format = "vfat";
            extraArgs = [
              "-F"
              "32"
              "-n"
              "BOOT"
            ];
            mountpoint = "/boot";
            mountOptions = [ "umask=0077" ];
          };
        };
        root = {
          priority = 2;
          end = "-${swapSize}";
          content = {
            type = "luks";
            name = "cryptroot";
            extraFormatArgs = [
              "--type"
              "luks2"
            ];
            content = {
              type = "filesystem";
              format = "ext4";
              extraArgs = [
                "-L"
                "nixos"
              ];
              mountpoint = "/";
            };
          };
        };
        swap = {
          priority = 3;
          size = "100%";
          content = {
            type = "luks";
            name = "cryptswap";
            extraFormatArgs = [
              "--type"
              "luks2"
            ];
            content = {
              type = "swap";
              extraArgs = [
                "-L"
                "swap"
              ];
            };
          };
        };
      };
    };
  };
}
