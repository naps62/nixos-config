# fw — install

Framework Laptop 13 Pro (Intel Core Ultra Series 3). Uses nixos-hardware's
`framework-intel-core-ultra-series3` module. Disk layout matches arrakis: a
LUKS2-encrypted ext4 root, a LUKS2-encrypted swap partition for hibernation,
and an unencrypted EFI partition. Closing the lid suspends, and after 2 hours
the laptop hibernates (see `hosts/fw/default.nix`).

Before you start, have a Gitea access token with read access to
`naps62/nixos-config`, `yolo/agent-skills`, `yolo/rev`, `yolo/slicer` and
`naps62/nvim-config`. The flake fetches those private inputs during install.

## 1. Boot the installer

Flash the latest NixOS unstable minimal ISO to a USB stick. In the BIOS
(F2), turn Secure Boot off. Boot from the stick (F12).

Connect to Wi-Fi:

```
sudo -i
nmtui
```

## 2. Partition and encrypt

The internal disk is usually `/dev/nvme0n1`. Check with `lsblk` first.

Set `SWAP` to your RAM size plus a little, so a full hibernation image fits:
`40GiB` for 32 GB of RAM, `72GiB` for 64 GB. Use the same passphrase for both
LUKS volumes and boot asks for it only once.

**Warning:** this erases everything on the disk.

```
DISK=/dev/nvme0n1
parted $DISK -- mklabel gpt
parted $DISK -- mkpart ESP fat32 1MiB 1GiB
parted $DISK -- set 1 esp on
SWAP=40GiB
parted $DISK -- mkpart root 1GiB -$SWAP
parted $DISK -- mkpart swap -$SWAP 100%

cryptsetup luksFormat --type luks2 ${DISK}p2
cryptsetup open ${DISK}p2 cryptroot
cryptsetup luksFormat --type luks2 ${DISK}p3
cryptsetup open ${DISK}p3 cryptswap

mkfs.fat -F 32 -n BOOT ${DISK}p1
mkfs.ext4 -L nixos /dev/mapper/cryptroot
mkswap -L swap /dev/mapper/cryptswap
swapon /dev/mapper/cryptswap

mount /dev/mapper/cryptroot /mnt
mkdir -p /mnt/boot
mount -o umask=077 ${DISK}p1 /mnt/boot
```

## 3. Generate the hardware config

```
nixos-generate-config --root /mnt
```

This writes `/mnt/etc/nixos/hardware-configuration.nix` with the real UUIDs,
both LUKS devices and the swap device. Check that `swapDevices` is not empty.

## 4. Clone the repo and drop the hardware config in

```
nix-shell -p git
git config --global credential.helper store
echo "https://naps62:<TOKEN>@git.naps.pt" > ~/.git-credentials
chmod 600 ~/.git-credentials

mkdir -p /mnt/home/naps62/tea
git clone https://git.naps.pt/naps62/nixos-config /mnt/home/naps62/tea/nixos-config
cd /mnt/home/naps62/tea/nixos-config
cp /mnt/etc/nixos/hardware-configuration.nix hosts/fw/hardware-configuration.nix
git add hosts/fw/hardware-configuration.nix
```

`git add` matters: the flake only sees tracked files.

## 5. Install

```
nixos-install --flake .#fw --no-root-passwd
```

The yolo cache is off the VPN at this point, so this pulls from
cache.nixos.org and the Hyprland cache and compiles the rest. Slicer is not
cached anywhere and takes a while.

Then remove the token from the installer and reboot:

```
rm ~/.git-credentials
chown -R 1000:100 /mnt/home/naps62
reboot
```

## 6. First boot

Log in as `naps62` with the initial password from `user.nix`, then change it
with `passwd`.

1. Log in to Gitea for git and the private flake inputs: `tea login add`.
2. Commit and push the real hardware config:
   ```
   cd ~/tea/nixos-config
   git commit -m "feat(fw): real hardware config"
   git push
   ```
3. Import the `wg-home` WireGuard connection into NetworkManager (it lives
   outside the flake). Once it is up, the yolo cache and the SMB mounts work.
4. Apply the home config: `nh home switch .`
5. Test hibernation once: `systemctl hibernate`. It should power off and
   come back to the same session after the LUKS prompt.
6. Enroll a fingerprint: `fprintd-enroll`.
7. Update firmware: `fwupdmgr refresh && fwupdmgr update`.
8. Copy or create SSH and GPG keys.

## Secrets

The repo has no sops or agenix setup, so there is no host key to register.
Two things are still machine-local:

- The `wg-home` NetworkManager profile (step 3 above).
- SSH keys. If you add a new public key to GitHub, the `sha256` of the
  `https://github.com/naps62.keys` fetch in `hosts/common/features/user.nix`
  changes, and every host fails to build until it is updated.

## Placeholders to check

- `hardware-configuration.nix` is fake until step 4 replaces it.
- `home/fw/monitors.nix` assumes a 2880x1920 panel at scale 1.5. Check
  `hyprctl monitors` and adjust.
