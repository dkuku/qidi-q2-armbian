# Qidi Q2 (`X-9-1` / RK3308B-S) — Mainline Armbian & Klipper

> [!WARNING]
> **Use at your own risk.** Flashing a custom bootloader, OS image, or Katapult/Klipper MCU firmware can brick your printer if something goes wrong. Always take a full eMMC backup first and make sure you know how to recover/return to stock using the original Qidi `1.0.1` firmware via Rockchip Maskrom (`rkdeveloptool`) and ST-Link (`0x08000000`) for the MCUs.

Clean mainline Linux (**Armbian Bookworm `7.3.11-current-rockchip64`**), mainline **U-Boot `v2026.10`** (with USB host boot), and mainline **Klipper (`f80637c`) + `numpy` + Moonraker + Fluidd + uStreamer + HelixScreen** running on the **Qidi Q2** (`X-9-1`, PCB `v 1.0.1 0505`, RK3308B-S, 512 MiB DRAM, 32 GB / 29.14 GiB eMMC).

This repository tracks our board configuration, patches prepared for upstream PRs, Klipper configuration, and hardware notes in one place.

![HelixScreen on Qidi Q2 480x272 RGB display](images/helixscreen-q2.jpg)
![Armbian console on Qidi Q2 480x272 RGB display](images/armbian-console.jpg)

## Hardware notes (verified live)

- **SoC:** Rockchip `RK3308B-S` (`GRF_CHIP_TAG` `0xff000800 = 0x0003308c`)
- **Console:** `uart3` (`0xff0d0000`, `115200n8`)
- **Toolhead MCU link:** `uart4` (`0xff0e0000`, `500000n8`) → `GD32F303` (`THR`, Katapult @ `0x8002000`)
- **Main MCU:** USB `1d50:614e` → `GD32F425` (`mcu`, Katapult @ `0x8008000`)
- **Ethernet:** GMAC-M1 RMII (`GPIO4_PA2`, `RTL8201F`, reset `GPIO4_PC0`, 100Mb/s Full)
- **Wi-Fi:** `RTL8189FS` (`024C:F179`) over 1-bit SDIO @ 8 MHz, sample phase `90` (`reset=GPIO0_PA2`)
- **Display:** `480×272` RGB888 DPI panel (`panel-dpi`, `enable=GPIO1_PA3` active-low, `pwm1` backlight)
- **Touch:** Goodix `GT911` (`i2c3 @ 0x5d`, `irq=GPIO0_PB0`, `reset=GPIO0_PA7`)
- **Camera:** `icSpring` USB UVC (`32e6:9221`, `640×480 @ 15 fps`), powered by **`vbus_host` (`GPIO0_PC5`, active-high)**
- **Load cell:** `CS1237` on `THR` (`sclk=PB3`, `dout=PB4`, `1280 SPS`, `gain=128`, `reference_output: True`)

## Repository layout

- `klipper/config/` — clean mainline `printer.cfg` (uses `/dev/qidi-mcu`), `macros.cfg`, and `moonraker.conf` (printable volume `270×270×256 mm`; higher `position_max` covers endstops and rear wipe/purge chute)
- `klipper/mcu_patches/` — the only 2 minimal MCU patches needed on top of unpatched mainline `Klipper3d/klipper` (`f80637c`), based on [MisterSheikh/Qidi_Q2_Mainline_Klipper](https://github.com/MisterSheikh/Qidi_Q2_Mainline_Klipper):
  - `0001-q2-gd32f425-usb.patch`
  - `0004-q2-gd32f303-spi2.patch`
- `klipper/main_mcu.config`, `klipper/th_mcu.config` — Klipper `menuconfig` files for `mcu` and `THR`
- `scripts/` — `install-uboot.sh` (flash U-Boot `v2026.10` with backup + readback verify), `qidi-install-emmc` (install USB-booted Armbian to internal eMMC), and `qidi-factory-reset` (restore clean defaults from `/usr/share/qidi-q2/defaults/`)
- `systemd/` — `99-qidi-q2.rules` (`/dev/qidi-mcu`, `/dev/qidi-camera`), `ustreamer.service` (`640×480 @ 15 fps`), and `qidi-safe-shutdown.{service,sh}`
- `userpatches/customize-image.sh` — preinstalls the full Klipper + `numpy` + Moonraker + Fluidd + uStreamer + HelixScreen stack, tunes `zram` (`lz4`, `75%`/`35%`) for 512 MiB RAM, and cleans caches
- `build_q2.sh` — Docker build helper for `armbian/build` (syncs overlay and sets `INCLUDE_HOME_DIR=yes`)

## Upstream PR status

- **Armbian (`armbian/build`):**
  1. `PR1` — `pinctrl-rockchip`: RK3308 `gmac-m0`/`gmac-m1` mux routes — [armbian/build#12087](https://github.com/armbian/build/pull/12087)
  2. `PR3` — `pinctrl-rockchip`: RK3308B/B-S `gpio2c0_sel_plus` mux — [armbian/build#12088](https://github.com/armbian/build/pull/12088)
  3. `PR2` — `qidi-q2` board, DTS (`rk3308-qidi-q2.dts` with `vbus_host`), bootscript, and U-Boot `v2026.10` patches — [armbian/build#12089](https://github.com/armbian/build/pull/12089)
- **Linux (`torvalds/linux` / `linux-rockchip`):** `PR1`, `PR3` (generalized to `rk3308b_mux_recalced_data`), and `rk3308-qidi-q2.dts`
- **U-Boot (`u-boot/u-boot`):** `qidi-q2-rk3308_defconfig` + `rk3308-qidi-q2-u-boot.dtsi`

## Key gotchas

- **Clean 2-partition GPT image (completely replaces stock Qidi eMMC layout):** both the Armbian `.img` and `qidi-install-emmc` use a clean **2-partition GPT layout starting at `16 MiB`** (`p1`: `1 GiB` `ext4` `/boot` labeled `armbi_boot` with `legacy_boot`, `p2`: remaining space `ext4` `/` labeled `armbi_root`, mainline U-Boot `u-boot-rockchip.bin` at sector 64 / `32 KiB`). Installing it completely **overwrites the factory Qidi partition table** (`p1..p8`) — **back up the full eMMC first** if you ever want to return to stock.
- **Missing `R7=128` (cyan-shifted display):** on `RK3308B-S`, `GRF_SOC_CON15[11]` routes `GPIO2_C0` (`LCDC_D23`) to `[10:8]`; mainline Linux only writes legacy `0x50[1:0]`. Fixed by [armbian/build#12088](https://github.com/armbian/build/pull/12088).
- **Camera / USB host not detected:** `vbus_host` (`GPIO0_PC5`, active-high) must be enabled via `phy-supply = <&vbus_host>` on `&u2phy_host`. Fixed in [armbian/build#12089](https://github.com/armbian/build/pull/12089) DTS.
- **MCUs after soft reboot:** main `mcu` (`stm32f407xx` / `GD32F425`) and toolhead `THR` stay powered on 24V and occasionally time out after a Linux soft reboot — a 10s full power cycle brings both MCUs up cleanly.
- **Warning:** flashing Katapult to both MCUs breaks compatibility with the stock Qidi firmware unless the stock bootloader is restored via ST-Link (`0x08000000`).

## Building Armbian

Requires Docker on a Linux host.

```bash
git clone --depth=1 https://github.com/armbian/build

# Until PRs #12087, #12088 and #12089 are merged into armbian/build:
cd build
git fetch origin pull/12087/head:pr12087 pull/12088/head:pr12088 pull/12089/head:pr12089
git merge --no-edit pr12087 pr12088 pr12089
cd ..

./build_q2.sh          # full minimal .img (output in build/output/images/)
./build_q2.sh uboot    # U-Boot .deb only
./build_q2.sh kernel   # kernel + DTB .debs only
```

Once `#12087`, `#12088`, and `#12089` are merged, you can build directly from upstream `armbian/build`:

```bash
./compile.sh BOARD=qidi-q2 BRANCH=current RELEASE=bookworm BUILD_DESKTOP=no BUILD_MINIMAL=yes KERNEL_CONFIGURE=no
```

`qidi-q2.csc` configures `/boot/armbianEnv.txt` automatically (`fdtfile=rockchip/rk3308-qidi-q2.dtb`, `overlays=rk3308-bs`, `extraargs=cma=32M`, `console=both`).

## First boot & installing to eMMC

The image built by `./build_q2.sh` comes with **Klipper (`f80637c` + `python3-numpy`), Moonraker, Fluidd (`nginx` port 80), uStreamer, HelixScreen, `chrony`, `zram` (`lz4`), `qidi-install-emmc`, and `qidi-factory-reset`** preinstalled.

1. **Flash mainline U-Boot** (once, if still on stock bootloader): `sudo scripts/install-uboot.sh u-boot-rockchip.bin` (backs up the first 16 MiB to a persistent directory and verifies readback SHA-256).
2. **Flash the `.img` to a USB drive** (`dd if=...img of=/dev/sdX bs=4M conv=fsync status=progress`), insert it into the Q2, and power on. U-Boot `v2026.10` prioritizes USB boot (`usb mmc1 mmc0 pxe dhcp`).
3. **Configure Wi-Fi on the touchscreen** via HelixScreen (no AP/hotspot needed).
4. **SSH in** as `qidi` / `qidi` (you will be forced to change the password on first interactive login). Unique SSH host keys are generated on first boot.
5. **Install from USB to internal eMMC** (wipes the entire eMMC and replaces the stock Qidi partition table with the clean 2-partition GPT layout; pass `--skip-uboot` if you already flashed mainline U-Boot in step 1, otherwise it re-writes and verifies it at sector 64):
   ```bash
   sudo /usr/local/bin/qidi-install-emmc
   ```
   Type `WIPE-EMMC` when prompted. Once it prints `[OK] Armbian installed to /dev/mmcblk0!`, power off, unplug the USB flash drive, and power on.
6. **MCU firmware:** flash Katapult + Klipper using `klipper/main_mcu.config` and `klipper/th_mcu.config` (see [MisterSheikh/Qidi_Q2_Mainline_Klipper](https://github.com/MisterSheikh/Qidi_Q2_Mainline_Klipper)).
7. **Factory reset:** `sudo /usr/local/bin/qidi-factory-reset` restores clean defaults from `/usr/share/qidi-q2/defaults/` and clears Moonraker/HelixScreen/NetworkManager state (`--wipe-all` also removes gcodes/logs/timelapses).
