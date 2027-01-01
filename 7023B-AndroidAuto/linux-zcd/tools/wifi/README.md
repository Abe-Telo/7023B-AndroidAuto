# Highlander 0108 Wi-Fi and diagnostic SSH

Based on GitHub main 1b029aa plus later gain-mute repairs. Use build-0108.sh and a private 0108 output directory. The historical 0107R3 build commands on this branch are not the 0108 packaging workflow. This is a candidate for a parked test, without any vehicle verification or card installation.

## On the radio

Use Settings → Connections → Wi-Fi networks and SSH. First use is off. After USB power/host suitability is confirmed, use only the Archer T3U 2357:012d. Tap Scan, allow several seconds, then select a WPA2 Personal network. More cycles through pages of four names. Names must be visible printable ASCII (bytes 32-126) with no escaped characters. Hidden, non-ASCII and escaped SSIDs are dropped from the scan list. No enterprise, captive portal login or WPA3-only support. US regulatory region. Phone hotspot compatibility requires WPA2 and permission for clients to reach each other. No production password is stored in the image or in Git.

The three keyboard layers cover all printable ASCII. The password screen shows length only. Save & Join takes 8–63 characters. The worker passes the password via private RAM, never as a command argument. One profile is saved only after association and DHCP. The SSID and derived PSK under /var/log/.highlander-network on p3 are sensitive, equivalent to credentials, and readable to anyone with raw card access. Keep card images private. The worker reads the profile on startup and retries after a replug. Wi-Fi off disconnects and disables auto reconnect. Scan re-enables the saved network. Forget twice removes the saved profile. Diagnostics stops the network supervisor.

This is local subnet access. No default route or DNS is installed. The laptop can remain on the same LAN. Check client isolation if SSH fails. Android Auto projection is unchanged and disabled. Wi-Fi hardware, power, association, DHCP and runtime memory under load still require measurement.

## SSH

Only enable Start SSH when connected and parked. It listens on the wlan0 IPv4 address on port 2222. The server uses an ephemeral radio host key per RAM boot, public-key authentication only and the nonroot diag account. It reports interface, memory and uptime. No arbitrary shell, updates, forwarding, root login or file access are provided. SSH is off by default. Stop SSH before leaving. It also stops on disconnect, diagnostic exit from production and after about 600 supervisor ticks. Tick timing depends on load.

The public client key is bound into the local archive. Keep the matching laptop private key private. In PowerShell, substitute the displayed IP. Use a new host trust file for each boot and compare the SHA256 fingerprint displayed on the radio before accepting the first connection.

    $radioIP = Read-Host 'Radio IPv4'
    $known = Join-Path $env:TEMP ("highlander-" + [guid]::NewGuid().ToString())
    ssh -T -i "$HOME/.ssh/highlander_0108" -o IdentitiesOnly=yes -o "UserKnownHostsFile=$known" -p 2222 "diag@$radioIP"

## Offline package

The local candidate3 output uses the original signed-off R3 boot layout and 12 MHz kernel. Inner filenames retain 0103 for boot compatibility. The FAT boot script is byte-identical to the approved R3 version. The p2 /boot directory needs the new zcd-0103.cpio.gz, zcd-0103.flag and **zcd-wifi-0108.tar.gz** together. Dropping the last file prevents Wi-Fi. The worker mounts p2 read-only, hashes the archive in place against the initramfs pin, extracts from that mount, then detaches p2. The 1.3 MB archive is not copied onto the 4 MB `/tmp` tmpfs. Staging runs on Scan or saved-network reconnect with the T3U present. The worker defers while Android Auto is checking and owns a separate read-only noload mount. Failures are labeled by step and saved without credentials. The original image and all recovery data must be preserved. Do not provision a card from this document alone.

Kernel 6.18.42 hash 99D704BAE63BB15202296FA264E905314212E9B6DAAFA5BB05AE7CB40D43D508. Build modules from an intact original Buildroot build directory, not just the headers. Disable ALLOW_DEV_COREDUMP to avoid a missing dev_coredumpv export. Matching vermagic, module alias and dependency checks are preliminary. No test here inserts a module in a physical kernel.

## Reproducing

Use absolute paths and private build directories in an isolated Linux builder with ARM binfmt and the Buildroot toolchain. Keep the original R3 release, source archives, outputs and keys outside Git.

1. Use build-modules.sh BASE_KERNEL NEW_WORK HOST. Copy its stage to ASSETS/modules.
2. Use build-client.sh ARCHIVES ASSETS/wifi-runtime HOST. The pinned sources.sha256 covers [wpa_supplicant 2.11](https://w1.fi/releases/wpa_supplicant-2.11.tar.gz), [libnl 3.12.0](https://github.com/thom311/libnl/releases/tag/libnl3_12_0), [Realtek firmware and license](https://gitlab.com/kernel-firmware/linux-firmware/-/tree/20260410/rtw88), and [wireless-regdb](https://www.kernel.org/pub/software/network/wireless-regdb/) 2026.05.30 named regdb.tar.xz locally. The included patch allows nonterminal stdin and removes the plaintext password comment. Keep the licensing material with the build inputs. Reassess applicable source and license obligations before distributing binaries.
3. Copy the matching Buildroot ARM dropbear to ASSETS/wifi-runtime/usr/sbin and dereference libcrypt.so.2 into ASSETS/wifi-runtime/lib. Use one dedicated Ed25519 client public key in ASSETS/authorized_keys. Do not use a private key or password in ASSETS.
4. Export ARM_CC and STRIP. Run bash build-0108.sh R3 ASSETS NEW_OUTPUT. R3 must hold the approved 76efc7ed image, boot files and Highlander art. The archive hash changes if any key or runtime changes. Never mix builds.
5. Run test-candidate.sh NEW_OUTPUT and python3 test-supervisor.py NEW_OUTPUT in isolated Docker with only loopback. These use the actual packaged ARM helpers and temporary keys. The tests substitute USB, radio association and DHCP boundaries. Compile test-network-ui.c with zcd_draw.c and generated font in a fresh disposable container. Run the existing host UI suites and test_0103_package.py against NEW_OUTPUT/zcd-0103.cpio.gz using the local host BusyBox. The older session.sh prototype is superseded by worker.sh.
