# OmniDigital - Digital Watch Face

**High-Visibility Digital Watch Face for Garmin Runners & Everyday Telemetry**  
초대형 시·분 가독성과 러닝·건강·날씨·세계시간·스마트 알림을 한눈에 담은 Garmin Connect IQ 디지털 워치페이스

- **Minimum API Level**: `4.2.0`
- **Supported Devices**: 72 Garmin models across 12 resolution packs (Forerunner 970 / 965 / 265, Fenix 9 / 8 / 7, Epix, Enduro, MARQ, Venu, Vivoactive, Instinct 3 / E 등)

## Features
- **Giant Digital Time**: High-contrast tabular `HH:MM` with accent colon, `24H` / `AM·PM`, and live seconds toggle
- **12 o'clock Weekly Running Arch**: Weekly distance vs. goal (`km`) with progress arc & completion emerald highlight
- **Upper Telemetry**: Multi-language date (7 languages), live weather icon, current temperature (`°C`/`°F`), low/high temperature, precipitation chance (`%`), feels-like temperature, humidity, wind speed, notification count badge, sunrise/sunset, alarm, DND, and Bluetooth disconnect indicator
- **3-Column Bottom Telemetry Dock**:
  - **Left**: Body Battery (Garmin zone colors), Recovery Time, progress bar, Stress Score
  - **Center**: Live Heart Rate, 24-point HR trend graph, VO2 MAX (Garmin 5-zone colors)
  - **Right**: Daily Steps, dynamic goal bar, Daily Calories (`kcal`)
- **Footer**: 81-region World Dual Time (auto-falls back to Daily Distance `km` when Dual Time is Off), Battery `%`, plus Altitude (`m`), Barometric Pressure (`hPa`), Floors Climbed & Weekly Active Minutes
- **Touch & Hold Shortcuts**: Long-press Weather, Body Battery, Heart Rate, or Steps zones to open native Garmin glances
- **AMOLED Burn-In-Safe AOD**: Hollow outline hero digits with 8-step ±3px minute-by-minute pixel shifting
- **Settings**: Clean flat Connect IQ Mobile settings (category prefixes, zero `<group>` bugs) + On-Watch `Menu2` submenus with focus restoration

## Build
```bash
./tools/generate_assets.sh
monkeyc -d fr970 -f monkey.jungle -o bin/OmniDigital.prg -y ../developer_key -l 2 -w
```
