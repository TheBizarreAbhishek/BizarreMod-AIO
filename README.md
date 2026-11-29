# BizarreMod AIO

Modular KernelSU / Magisk / APatch All-in-One mod for **Samsung Galaxy M35 (`s5e8835`)**.

## Included Sub-Modules (`features/`)
1. **01_camera** — M35x Camera Pro (4K60 VDIS, FHD120 Pro Video, LOG Video + 3D LUT, universal 4K60 H.264/HEVC/VP9 codecs).
2. **02_live_blur** — Native One UI Live Blur (`ro.surface_flinger.supports_background_blur=true`, `HighEnd` UI flags, `3D_SURFACE_TRANSITION_FLAG=TRUE`) without Xposed hooks.
3. **03_smooth_ui** — Mali GPU `Booster` governor (`12 ms` polling, `754 MHz` / `70` highspeed), `1000/1200 ms` SurfaceFlinger adaptive 120Hz timers, foreground `uclamp`, and `1 ms` `schedutil` ramp.
4. **04_debloater** — Samsung & Google Safe Debloater + `/system/bin/debloater` CLI + optional extra aggressive list.
5. **05_samsung_dex** — Plugin template slot (coming soon).
6. **06_galaxy_ai** — Plugin template slot (coming soon).

## Installing & Managing
- **During Flash (`customize.sh`):** Interactive Volume Key (`Vol+` = Enable, `Vol-` = Skip) selector saves choices to `/data/adb/bizarre_aio/config.env`. Updates remember saved selections.
- **After Install:** Open **KernelSU Manager -> BizarreMod AIO -> WebUI** to toggle sub-modules anytime, or press **Action**.

## Adding Future Modules
Drop a new folder (e.g. `features/05_samsung_dex/`) with `feature.prop` (`status=ready`) plus optional `ff_system.patch`, `ff_vendor.patch`, `prop.patch`, `overlay_system/`, `overlay_vendor/`, `early.sh`, `service.sh`, and `disable.sh`. Both the Volume-Key installer and WebUI auto-discover it.
