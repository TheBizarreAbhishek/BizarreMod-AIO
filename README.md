# BizarreMod AIO

Modular KernelSU / Magisk / APatch All-in-One mod with **live GitHub on-demand sub-module fetching** for **Samsung Galaxy M35 (`s5e8835`)**.

## How It Works
- The flashable base ZIP is tiny (**no bloated payloads bundled upfront**).
- During installation (`customize.sh`), it pulls `catalog.tsv` from GitHub and prompts via Volume Keys (`Vol+` = Fetch & Install, `Vol-` = Skip) **one by one**.
- Only the modules you choose are downloaded (`packages/<id>.tar.gz`), SHA-256 verified, and composed cleanly.
- You can sync new catalog updates, fetch skipped mods, toggle active mods, or delete cached payloads anytime from **KernelSU Manager -> BizarreMod AIO -> WebUI**.

## Available Sub-Modules (`features/`)
1. **01_camera** — M35x Camera Pro (4K60 VDIS, FHD120 Pro Video, LOG Video + 3D LUT, universal 4K60 H.264/HEVC/VP9 codecs).
2. **02_live_blur** — Native One UI Live Blur (`ro.surface_flinger.supports_background_blur=true`, `HighEnd` UI flags, `3D_SURFACE_TRANSITION_FLAG=TRUE`) without Xposed hooks.
3. **03_smooth_ui** — Mali GPU `Booster` governor (`12 ms` polling, `754 MHz` / `70` highspeed), `1000/1200 ms` SurfaceFlinger adaptive 120Hz timers, foreground `uclamp`, and `1 ms` `schedutil` ramp.
4. **04_debloater** — Samsung & Google Safe Debloater (`packages.txt`) + `/system/bin/debloater` CLI.
5. **05_samsung_dex** — Samsung DeX & Desktop Windowing (`DESKTOP_WINDOWING`, `KNOX_DESKTOP`, `DEX_MODE=dual,wireless`, `LAUNCHER_SUPPORT_TASKBAR`, experimental; `default=0`).
6. **06_galaxy_ai** — Galaxy AI & Awesome Intelligence — Full port: Writing Assist, Note Assist, Photo Assist, Interpreter, Transcript Assist, Audio Eraser, Now Nudge, SmartCapture, MediaSearch, VideoScan, AiWallpaper, YourPhone (Link to Windows), Moments, LiveEffect + all AI native libs (`default=1`).
7. **07_fullscreen_aod** — Full Screen AOD (AOD v7 fullscreen layout, brightness-animation off, 1Hz low-power refresh; `default=1`).

## Updating or Adding New Sub-Modules (Author Workflow)
1. Add/edit a module under `features/<dir>/` with `feature.prop` (`id`, `version`, `status=ready`).
2. Run `./build_packages.sh` to pack `packages/<id>.tar.gz` and regenerate `catalog.tsv` with SHA-256 checksums.
3. Commit & push `packages/`, `catalog.tsv`, and `features/` to GitHub `main` — users immediately see the new/updated sub-module in **WebUI -> Sync GitHub** without even reflashing the base ZIP.
