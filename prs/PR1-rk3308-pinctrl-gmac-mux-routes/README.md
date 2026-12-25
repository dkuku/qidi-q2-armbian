# PR 1: `pinctrl: rockchip: add missing rk3308 gmac-m0/m1 mux routes`

- **Target:** Armbian `build` (`patch/kernel/archive/rockchip64-6.18/` — consider mirroring to `rockchip64-7.3` / `7.4` as well) & upstream Linux `drivers/pinctrl/pinctrl-rockchip.c`
- **Status:** Prepared locally — **NOT submitted yet**

## Summary
Mainline Linux `6.18` (`drivers/pinctrl/pinctrl-rockchip.c`) is missing the `gmac-m0` and `gmac-m1` entries in `rk3308_mux_route_data[]`, leaving `GRF_SOC_CON5` (`0xff000314`) bit 14 at `0` (M0 / `GPIO1`) even when a board selects `pinctrl-0 = <&rmiim1_pins &macm1_refclk_12ma>` (M1 / `GPIO4`).

On RK3308 boards wired to GMAC M1 (e.g. Qidi Q2 `X-9-1` with `RTL8201F` PHY), MDIO reads fail and PHY attachment returns `-EINVAL` until bit 14 is set.

## Verification
- Verified on live Qidi Q2 `X-9-1` (`6.18.70-current-rockchip64`): writing `0x40004000` to `0xff000314` (`0x00008001` -> `0x0000c001`) and rebinding `ff4e0000.ethernet` immediately detected `RTL8201F Fast Ethernet` (`phy_id = 0x001cc816`, `100Mb/s Full`, `Link detected: yes`).
- Verified patch applies cleanly in Armbian `build` (`184/273` on `6.18.71`).

## Notes before upstream Linux submission
- Regenerate with `git format-patch` against upstream `linux-rockchip` with `[PATCH]` subject and full DCO name in `From:` / `Signed-off-by:`.

## Files
- `rk3308-pinctrl-add-gmac-mux-routes.patch`
