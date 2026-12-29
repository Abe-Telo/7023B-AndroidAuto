## 2026-12-28 0105R1 update

The factory Toyota artwork is `apps/bg_default6.bgd`. 0105R1 can show it as a startup splash supplied locally at build or deployment time. The artwork is not committed. See `zcd7106-0105r1-offline.md`. The older label-only notes below are historical.

# Optional Linux branding

Offline only. Independent of amplifier and Bluetooth testing. Does not write factory SPI or install a vendor update.

## Factory configuration

Extracted `app_config.fex`:

- `logo_cnt=1`
- `logo_type=0` ordinary logo; `1` would select animation
- `PowerOffLogo=0`
- comment lists other historical logo counts, not extra installed choices

SPI strings include `logo_para`, `logo_cnt`, `logo_type`, `logo.avi` and `PowerOffLogo`. No Toyota string is present. Saved `logo_type` at SPI `0x283CC` is zero.

## Linux option

`overlay/etc/zcd-branding.conf` defaults to `brand=generic`. `toyota` is a selectable label. `tools/diag/zcd-branding.sh` reads that file and falls back to generic.

Official Toyota emblem meaning is published at `https://global.toyota/en/mobility/toyota-brand/emblem/`. This diagnostic does not copy a trademark asset into the image.

Do not write factory SPI. Do not install a vendor SD update.
