# BizarreMod AIO — Changelog

## v1.0.0
- **Initial Modular Release** for Samsung Galaxy M35 (`s5e8835`)
- **Interactive Volume-Key Installer** (`Vol+` Enable / `Vol-` Skip) + persistent config at `/data/adb/bizarre_aio/config.env`
- **KernelSU WebUI & Action Button** to toggle sub-modules post-install
- **Included Sub-Modules:**
  - `01_camera`: M35x Camera Pro (4K60 VDIS, FHD120 Pro Video, LOG Video + 3D LUT, universal 4K60 H.264/HEVC/VP9 codecs, SUSFS remount support)
  - `02_live_blur`: Native One UI Live Blur (`supports_background_blur=true`, `HighEnd` UI flags, `3D_SURFACE_TRANSITION_FLAG=TRUE`) without Xposed hooks
  - `03_smooth_ui`: Mali GPU `Booster` (`12ms` polling, `754 MHz` / `70%`), `1000/1200ms` SurfaceFlinger adaptive 120Hz timers, foreground `uclamp`, `1ms` `schedutil` ramp
  - `04_debloater`: Samsung & Google Safe Debloater + `/system/bin/debloater` CLI + optional extra aggressive list
  - `05_samsung_dex` & `06_galaxy_ai`: Ready-to-fill plugin slots
