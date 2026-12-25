# PR 2: `board: add Qidi Q2 (X-9-1, RK3308B-S)`

- **Target:** Armbian `build` (fork: `https://github.com/dkuku/build`)
- **Depends on:** PR 1 (`rk3308-pinctrl-add-gmac-mux-routes.patch`) for `end0` (`gmac-m1` / `RTL8201F`)
- **Status:** Prepared locally — **NOT submitted yet**

## Hardware Verified on `6.18.70-current-rockchip64` + U-Boot `v2026.07`
- Cold auto-boot from eMMC `HS200` at 43.7 MiB/s
- Debug UART3 (`/dev/ttyS3`, `115200n8`)
- Klipper main MCU (`/dev/ttyACM0`) & toolhead UART4 (`/dev/ttyS4`)
- USB OTG Gadget (`cdc_ncm`, `10.55.0.2/24`)
- Wi-Fi `RTL8189FS` (`024C:F179`, `wlan0`, 1-bit @ 8 MHz, sample phase 90, `72.2 MBit/s`)
- Ethernet `end0` (`RTL8201F`, `gmac-m1`, `GPIO4_PC0` reset — needs PR 1; verified `100Mb/s Full`, `Link detected: yes`)
- 480x272 RGB888 panel (`ff2e0000.vop`, `/dev/fb0`, `timing3` / `native-mode` from factory `02.04` `boot.img`, `qidi_q2_lcdc_ctl` + `lcdc_rgb888_m0`) — verified `RED | GREEN | BLUE | WHITE` bars
- GT911 touchscreen (`3-005d`, `/dev/input/event0`, native 1:1 `480x272`, verified `X=[23..476]`, `Y=[8..266]`)

## Files
- `config/boards/qidi-q2.conf`
- `patch/kernel/archive/rockchip64-6.18/dt/rk3308-qidi-q2.dts`
- `patch/u-boot/v2026.07/board_qidi-q2/01..04-*.patch`

## Notes before submitting upstream
- **U-Boot target:** Refactor `01`–`04` into a dedicated `qidi-q2-rk3308_defconfig` + `rk3308-qidi-q2-u-boot.dtsi` (like `luckfox-rk3308b-nova` / `qidi-x6`) rather than modifying `rock-pi-s-rk3308_defconfig` / `rk3308.c` / `board.c`.
- **Dual-boot:** `05-qidi-q2-autoboot-p7.patch` is intentionally **excluded** from this PR (local dual-boot `mmc 0:7` layout only).
- **Bootscript:** `boot-rockchip64.cmd` hardcodes `console=ttyS2,1500000`; add a `BOOTSCRIPT` override (or `ttyS3` bootscript) so the kernel doesn't receive both `ttyS2` and `ttyS3`.
- **DCO:** Use full name in `From:` / `Signed-off-by:`.
- **Exclude local workarounds:** Do not commit `lib/functions/general/apt-utils.sh` or `userpatches/kernel/archive/rockchip64-6.18/*`.
- **Optional tests:** Test `end0` IPv4 ping on kernel `6.18.71` with `qidi-gmac-m1-fix.service` disabled, and test `drive-strength` on `sdmmc-bus4` for 4-bit Wi-Fi.
