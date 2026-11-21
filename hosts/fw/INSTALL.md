# fw — install

Framework Laptop 13 Pro (Intel Core Ultra Series 3). Uses nixos-hardware's
`framework-intel-core-ultra-series3` module. Disk layout matches arrakis: a
LUKS2-encrypted ext4 root, a LUKS2-encrypted swap partition for hibernation,
and an unencrypted EFI partition. disko creates it from `hosts/fw/disko.nix`. Closing the lid suspends, and after 2 hours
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

## 2. Clone the repo

```
nix-shell -p git
git config --global credential.helper store
echo "https://naps62:<TOKEN>@git.naps.pt" > ~/.git-credentials
chmod 600 ~/.git-credentials

git clone https://git.naps.pt/naps62/nixos-config /tmp/nixos-config
cd /tmp/nixos-config
```

## 3. Confirm the disk and swap size

The layout lives in `hosts/fw/disko.nix`. Check the two values at the top
before running anything:

- `disk`: the internal disk, usually `/dev/nvme0n1`. Check with `lsblk`.
- `swapSize`: RAM plus a little, so a full hibernation image fits. It is
  `36G` for 32 GB of RAM.

If either is wrong, edit the file and `git add` it. The flake only sees
tracked files.

## 4. Partition, encrypt and mount

**Warning:** this erases everything on the disk named in `disko.nix`.

```
nix --experimental-features "nix-command flakes" build \
  .#nixosConfigurations.fw.config.system.build.diskoScript
./result
```

This builds the pinned disko from the flake. It creates the EFI partition,
the LUKS2 ext4 root and the LUKS2 swap, then mounts everything under `/mnt`.
It asks for a passphrase for each LUKS volume. Use the same one for both, and
boot asks for it only once.

## 5. Generate the hardware config and install

```
nixos-generate-config --no-filesystems --root /mnt
cp /mnt/etc/nixos/hardware-configuration.nix hosts/fw/hardware-configuration.nix
git add hosts/fw/hardware-configuration.nix
```

`--no-filesystems` leaves out disks, LUKS and swap, which come from
`disko.nix`.

```
nixos-install --flake .#fw --no-root-passwd
```

The yolo cache is off the VPN at this point, so this pulls from
cache.nixos.org and the Hyprland cache and compiles the rest. Slicer is not
cached anywhere and takes a while.

Then move the repo into the new system, remove the token from the installer
and reboot:

```
mkdir -p /mnt/home/naps62/tea
cp -a /tmp/nixos-config /mnt/home/naps62/tea/nixos-config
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

- The `wg-home` NetworkManager profile (first boot, item 3).
- SSH keys. To log in to other hosts with fw's new key, add its public half
  to `openssh.authorizedKeys.keys` in `hosts/common/features/user.nix`.

## Placeholders to check

- `hardware-configuration.nix` is a placeholder until step 5 replaces it.
- `disk` and `swapSize` in `disko.nix` (step 3).
- `home/fw/monitors.nix` assumes a 2880x1920 panel at scale 1.5. Check
  `hyprctl monitors` and adjust.
