# 0108 Archer T3U offline handoff

Based on 0107R3 1c88f85. Engineering source only. No boot script, 0108 flag, card install or live network. The UI still uses the parent build ID until the release integrator changes all IDs together.

## Useful on the next trip

Merge the UI and wifi_probe.h with its Makefile dependency. Settings > Connections shows hotplug status every two seconds outside reverse. Checkpoints record t3u, driver, netdev and ipv4 flags on changes. Take a baseline without a device, then use only the TP-Link after the radio USB port is cleared for use. Wait for two polls, observe the text, unplug and confirm removal. Save normally. This works without wireless drivers and does not start Wi-Fi. An absent adapter is inconclusive about power, cable, role or VID/PID. A detected adapter alone cannot prove connectivity.

## Offline builds

- From the repository linux-zcd directory, use bash "$PWD/tools/wifi/build-modules.sh" /b/linux-custom /scratch-new /host with absolute paths in an isolated Linux environment. /b is the original read-only Buildroot build volume. /host is its ARM toolchain. Use a disposable, fast Linux filesystem for scratch. If the toolchain is mirrored locally, set CROSS_COMPILE to its absolute arm-linux- prefix.
- Linux 6.18.42 original zImage 99D704BAE63BB15202296FA264E905314212E9B6DAAFA5BB05AE7CB40D43D508. CONFIG_EXPERT=y. Disable ALLOW_DEV_COREDUMP in the module build because the unchanged kernel lacks dev_coredumpv. Without this setting modpost failed. With it the module build passed and depmod -e -F against the original System.map had zero warnings. Matching vermagic and exports do not prove runtime ABI compatibility. No module was inserted.
- Local sibling workspace wifi-0108-local/modules contains 16 stripped modules with order and SHA256SUMS. The USB alias is 2357:012d with ff/ff/ff interface class. Archive modules.tar.gz is about 600 KiB, above the parent image's 461580 byte remaining allowance. Keep optional files on the Linux partition. Verify against a manifest pinned in the trusted image before copying to RAM. Avoid loading any module twice. Preserve RAM-first SD removal and measure available memory before combining with projection.
- bash tools/wifi/test-probe.sh passed on host and ARM via binfmt. The ARM production interface compiled and rendered Connections in host mode. Existing suites 84, 76, 163, 35 passed. No vehicle result.
- bash tools/wifi/test-ssh.sh /img/zcd-0103.cpio.gz /t runs only in a network-isolated Docker container with loopback. /t is the local Buildroot target. ARM Dropbear 2026.91, dropbearkey and libcrypt.so.2 worked with the RAM filesystem. Disposable Ed25519 keys, host verification, nonroot forced command, wrong-key and root rejection tested. No laptop keys used.

## Integration still needed

1. Obtain redistributable rtw88/rtw8822b_fw.bin and its license from linux-firmware and build ARM wpa_supplicant with nl80211, WPA2 and its dependencies. Include applicable regulatory data. These were not available in the offline inputs. Do not substitute RTL8822C or Windows firmware.
2. Add trusted staging, module loading and rollback, then verify memory and firmware logs. Keep the adapter unplugged until host power and port role are verified. Never use the radio and PC as directly connected USB-A hosts.
3. session.sh and wifi-lease.sh are uninstalled prototypes. Pack the executable lease hook under /usr/diag. Supply a private root-owned RAM profile at /run/zcd-wifi/network.conf with mode 0600, never in logs or Git. Require the owner's explicit network choice and a dedicated idle wlan0. check currently exits 2 with WIFI_BLOCKED firmware. connect and developer are untested on hardware. Only the local subnet is configured. No internet routing, DNS or automatic startup.
4. For developer mode provision only a restricted diag user UID/GID 1001, /bin/sh, authorized public key, protected host key at /run/zcd-wifi/host and pinned fingerprint. Disable other listeners. Restrict access to the Wi-Fi address on port 2222. Current forced command reports interface state only. No shell or uploads. Before release test disconnect/session teardown including already authenticated children, stop on diagnostics and shutdown, DHCP renewal and memory. Do not ship test keys.
5. Test the laptop and radio on the same private LAN with client isolation off. Avoid logging SSID, credentials or phone data. Android Auto is separate. No wireless projection claim.
