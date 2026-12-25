# PR 2: `board: add Qidi Q2 (X-9-1, RK3308B-S)`

- **Target:** Armbian `build` (fork: `https://github.com/dkuku/build`)
- **Depends on:**
  - `PR1` (`rk3308-pinctrl-add-gmac-mux-routes.patch`) for `end0` (`gmac-m1` / `RTL8201F`)
  - `PR3` (`rk3308b-pinctrl-gpio2c0-sel-plus.patch`) for full 24-bit RGB888 colors (`LCDC_D23` / `R7=128`)
- **Status:** Prepared locally — **NOT submitted yet**

## Hardware Verified on `6.18.71-current-rockchip64` + U-Boot `v2026.07`
- Cold auto-boot from eMMC `HS200` at 43.7 MiB/s
- Debug UART3 (`/dev/ttyS3`, `115200n8`)
- Klipper main MCU (`/dev/ttyACM0`) & toolhead UART4 (`/dev/ttyS4`)
- USB Host `vbus_host` (`GPIO0_PC5`, active-high, `phy-supply = <&vbus_host>`) — camera `icSpring` (`32e6:9221`) auto-detected at boot
- USB OTG Gadget (`cdc_ncm`, `10.55.0.2/24`)
- Wi-Fi `RTL8189FS` (`024C:F179`, `wlan0`, 1-bit @ 8 MHz, sample phase 90, `72.2 MBit/s`)
- Ethernet `end0` (`RTL8201F`, `gmac-m1`, `GPIO4_PC0` reset — needs PR 1; verified `100Mb/s Full`, `Link detected: yes`)
- 480x272 RGB888 panel (`ff2e0000.vop`, `/dev/fb0`, `timing3` / `native-mode` from factory `02.04` `boot.img`, `qidi_q2_lcdc_ctl` + `lcdc_rgb888_m0`) — full 24-bit colors verified live with `PR3` (`0xff000610 = 0x00000ba8`, `0xff000050 = 0x00000000`)
- GT911 touchscreen (`3-005d`, `/dev/input/event0`, native 1:1 `480x272`)

## Files
- `config/boards/qidi-q2.conf` (updated to replace-or-append `extraargs=` cleanly)
- `config/bootscripts/boot-rockchip64-ttyS3.cmd`
- `patch/kernel/archive/rockchip64-6.18/dt/rk3308-qidi-q2.dts` (includes `vbus_host`)
- `patch/u-boot/v2026.07/board_qidi-q2/01..03-*.patch`

## Notes before submitting upstream
- **U-Boot (`02-qidi-q2-uart3-24m-clk.patch`):** currently modifies shared `rk3308.c`; move to per-board code / `assigned-clocks` in DT before submitting to upstream U-Boot.
- **U-Boot (`03-qidi-q2-fix-misc-init-r.patch`):** currently ignores errors in shared `arch/arm/mach-rockchip/board.c`; pinpoint the exact failing call on Q2 instead.
- **U-Boot (`01-add-board-qidi-q2.patch`):** uses `qidi-q2-rk3308_defconfig`; upstream U-Boot requires Linux DT first (`OF_UPSTREAM`).
- **Linux DT (`rk3308-qidi-q2.dts`):** fine for Armbian; for upstream Linux add `"qidi,q2-x91"` to `rockchip.yaml`, convert `snps,reset-gpio` / `snps,reset-delays-us` to `reset-gpios` / `reset-assert-us` / `reset-deassert-us` inside the `mdio` PHY node, and expect review on `panel-dpi` and 1-bit `sdmmc` workaround.
- **DCO:** Use full legal name in `From:` / `Signed-off-by:` and generate patches with `git format-patch`.
- **Exclude local workarounds:** Do not commit `lib/functions/general/apt-utils.sh` or `userpatches/kernel/archive/rockchip64-6.18/*`.
