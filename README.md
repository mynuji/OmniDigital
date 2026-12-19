# OmniDigital - Digital Watch Face

<p align="center">
  <img src="docs/screenshots/omnidigital_banner.png" alt="OmniDigital - Digital Watch Face Banner" width="100%" />
</p>

<p align="center">
  <strong>High-Visibility Digital Watch Face with Running, Health, Weather, Outdoor &amp; World Time Telemetry</strong><br/>
  초대형 시·분 가독성과 러닝·건강·날씨·아웃도어·세계 시간을 아이콘 중심으로 담은 가민 디지털 워치페이스<br/>
  <sub>Version 1.0.1 · API Level 4.2.0+ · Forerunner 970 (454×454 AMOLED) &amp; 72 Garmin Devices across 12 Resolution Packs</sub>
</p>

<p align="center">
  <a href="#english">English Guide</a> ·
  <a href="#한국어">한국어 안내</a> ·
  <a href="#supported-devices--architecture">Architecture &amp; Build</a> ·
  <a href="#faq--troubleshooting">FAQ</a> ·
  <a href="#support-the-developer--개발자-응원하기">Buy Me a Coffee ☕</a>
</p>

<p align="center">
  <img src="docs/screenshots/screen_en_orange.png" alt="Tactical Orange (EN · 24H · Dual Time)" width="220" />&nbsp;&nbsp;
  <img src="docs/screenshots/screen_ko_cyan.png" alt="Runner Cyan (KO · 24H · Daily Distance)" width="220" />&nbsp;&nbsp;
  <img src="docs/screenshots/screen_en_green.png" alt="Neon Green (EN · 12H · Weekly Goal Met)" width="220" />
</p>

---

<a id="english"></a>
## English

### Overview

**OmniDigital - Digital Watch Face** is designed for runners and everyday Garmin users who want **instant, unmistakable time legibility** paired with rich training, health, weather, outdoor, and smart notification telemetry—without visual clutter.

Built around the **Forerunner 970 (454×454 AMOLED)** and scaled across **12 resolution packs (72 Garmin models)**, OmniDigital uses **6 precision custom bitmap fonts** (including a giant tabular hero clock and hollow-outline AMOLED AOD digits) and **25 custom 4× supersampled icons** to present dense telemetry cleanly at a glance.

### Screen Layout & Features

| Zone | Data & Visual Design |
| :--- | :--- |
| **12 o'clock Outer Arch** | **Weekly Running Distance Goal (`144° → 36°`, 108° clockwise)**: bold progress arc (turns emerald green at 100%+), dashed remaining track, **curved radial label** (`28.5/40km`) hugging the arch, and an **arc-aligned tangent-rotated runner icon**. |
| **Upper Center — Date & Weather** | **Multi-language Date** (`FRI 18 DEC` / `12/18 (금)` across 7 languages, customizable color) + custom multi-state weather icon (Sun, Partly Cloudy, Cloud, Rain, Snow), **current temperature** (`°C`/`°F`), and color-coded **↓Low (Blue) · ↑High (Coral-Orange)** temperatures. |
| **Upper Status Bar (Icon-First)** | Compact icon-and-number strip: **Notification badge** (hidden when 0), automatic upcoming **Sunrise (↑) / Sunset (↓)**, **Humidity (`%`)** with droplet icon, **Wind speed (`m/s`)** with breeze icon, plus conditional **Alarm**, **DND**, and **Bluetooth Disconnected** icons. |
| **Center Hero Digital Clock** | **Giant Tabular `HH:MM`** with customizable time color, accent-colored colon (`:`), right-side **`24H` / `AM·PM`** indicator, and toggleable live **Seconds** (`00–59`). |
| **Bottom Dock — Left Column** | **Body Battery** (Garmin zone colors: ≥50 Cyan, 26–49 Amber, ≤25 Red) + progress bar, **Recovery Time** (hourglass icon + `h`), and **Stress Score** (waveform icon + zone-colored value). |
| **Bottom Dock — Center Column** | **Live Heart Rate** (red heart + `bpm`), **24-point HR trend graph** (highlighting the most recent quarter in red), and **VO2 MAX** with **Garmin 5-zone color scale** (Red / Orange / Green / Blue / Purple). |
| **Bottom Dock — Right Column** | **Daily Steps** (comma-formatted + dynamic goal progress bar, turns emerald green at 100%+) and **Daily Calories** (flame icon + `kcal`). |
| **Footer — Row 1** | **Left**: **81-region World Dual Time** (globe icon + city & time across 45 DST-aware global cities + full UTC offset range). When set to `Off`, automatically switches to a **Smart Fallback Slot** showing **Today's Distance (`km`)** with a route icon.<br>**Right**: **Battery gauge + `%`** (turns full red at ≤10%). |
| **Footer — Row 2** | **Outdoor & Activity Micro Strip** (icon + number): **Altitude (`m`)** with mountain icon, **Barometric Pressure (`hPa`)** with gauge icon, and **Floors Climbed** with stairs icon (auto-fits screen width). |

### Touch & Hold Shortcuts

- **Long-press Upper Weather Zone** → Opens native Garmin **Weather** glance (`Complications.exitTo`)
- **Long-press Bottom Left Column** → Opens native Garmin **Body Battery** glance
- **Long-press Bottom Center Column** → Opens native Garmin **Heart Rate** glance
- **Long-press Bottom Right Column** → Opens native Garmin **Steps** glance
- *(Disabled automatically in sleep/AOD mode to prevent accidental touches.)*

### Battery, AMOLED AOD & Security Optimization

- **Multi-Tier TTL Caching & Zero-Allocation Hot Loop**: Single `Time.now()` per frame; pre-cached tabular hero font widths, cached HR sparkline coordinates (`hrHistoryVersion`), reusable cache dictionaries, and tiered refresh intervals (Activity 1s · Battery/Status 10s · Body Battery 60s · HR History/Stress/Altitude/Pressure 180s · Weather/Sun/VO2 600s).
- **Automatic Low-Battery Power Saver (≤15%)**: Automatically hides live seconds when awake and switches AOD to an ultra-minimal Time + Battery `%` mode (skipping non-essential sensor reads) until recharged.
- **AMOLED Burn-In-Safe AOD**: Switches to pure black with **hollow-outline hero digits** dimmed to ~55% luminance and **8-step ±3px minute-by-minute pixel shifting**. MIP watches retain the full crisp dashboard without seconds.
- **Defensive Stability & Privacy**: All `Properties` reads are exception-guarded (`safeGetProp`), user colors undergo minimum luminance validation (`sanitizeReadableColor`) so corrupted values can never make the clock unreadable, numeric inputs are strictly clamped, permissions are minimal (`ComplicationSubscriber`, `Positioning`, `SensorHistory`), and offline sunrise/sunset coordinates are quantized to coarse `0.1°` (~11 km) precision.

### Customization (Connect IQ Mobile & On-Watch Menu)

- **General**: Language (`System`, `EN`, `KO`, `JA`, `ZH`, `ES`, `DE`, `FR`), Time Format (`24h` / `12h`), Temperature Unit (`°C` / `°F`), Show/Hide Seconds.
- **World Time**: 81 Dual Time regions (45 DST cities + full `UTC-12` to `UTC+14` including 30/45-min offsets + `Off`).
- **Style & Goals**:
  - **Accent Color (5)**: Tactical Orange, Runner Cyan, Neon Green, Racing Red, Solar Amber
  - **Time Color (7)**: Pure White, Tactical Orange, Runner Cyan, Neon Green, Racing Red, Solar Amber, Ice Blue
  - **Date & Day Color (7)**: Pure White, Tactical Orange, Runner Cyan, Neon Green, Racing Red, Solar Amber, Ice Blue
  - **Weekly Running Goal**: `5–200 km` · **Daily Step Goal**: `1,000–50,000`
- **Settings UX**: Clean flat Connect IQ Mobile settings with category prefixes (avoiding mobile `<group>` state-loss bugs) + on-watch `Menu2` submenus with automatic focus restoration.

---

<a id="한국어"></a>
## 한국어

### 개요

**OmniDigital - Digital Watch Face**는 **어느 상황에서도 0.3초 만에 읽히는 초대형 시·분 가독성**과 러닝·건강·날씨·아웃도어·스마트 알림 정보를 텍스트 노이즈 없이 한눈에 볼 수 있도록 설계한 Garmin Connect IQ 디지털 워치페이스입니다.

**Forerunner 970 (454×454 AMOLED)**을 중심으로 **12개 해상도 팩(72개 가민 기종)**에 대응하며, **6종의 정밀 커스텀 비트맵 폰트**(초대형 고정폭 시·분 및 번인 방지 아웃라인 AOD 폰트 포함)와 **25종의 4× 슈퍼샘플링 아이콘**을 조합해 많은 정보를 깔끔하고 직관적으로 표현합니다.

### 화면 구성 및 주요 기능

| 영역 | 표시 정보 및 디자인 특징 |
| :--- | :--- |
| **12시 외곽 아크** | **주간 러닝 목표 거리 (`144° → 36°`, 108° 시계방향)**: 달성 구간 실선 아크(100% 달성 시 에메랄드 그린 전환), 미달성 점선 트랙, 아크 곡선을 따라 흐르는 **곡선 누적거리(`28.5/40km`)** 및 아크 접선 방향으로 회전된 **러닝 아이콘**. |
| **상단 중앙 — 날짜 & 날씨** | **다국어 날짜·요일** (`12/18 (금)` / `FRI 18 DEC` 등 7개 언어 지원, 색상 변경 가능) + 커스텀 날씨 아이콘(맑음·구름조금·흐림·비·눈), **현재 기온(`°C`/`°F`)**, 색상과 화살표로 직관적 구분이 가능한 **↓최저(파랑) · ↑최고(주황)** 기온. |
| **상단 상태 바 (아이콘 중심)** | 텍스트 라벨을 제거한 아이콘+숫자 구성: **미확인 알림 배지**(0건일 때 숨김), 다가오는 **일출(↑)/일몰(↓)** 자동 전환, **습도(`[물방울] %`)**, **풍속(`[바람결] m/s`)**, 조건부 **알람 · 방해금지(DND) · 블루투스 끊김** 아이콘. |
| **중앙 초대형 디지털 시계** | 고정폭 초대형 **`HH:MM`** (시간 색상 커스텀 지원, 콜론 강조색), 우측 **`24H` / `AM·PM`** 표기 및 표시/숨김 가능한 실시간 **초(`00–59`)**. |
| **하단 3컬럼 — 좌측** | **바디 배터리**(50↑ 시안 / 26–49 앰버 / 25↓ 레드) + 진행 바, **회복 시간**(`[모래시계] h`), **스트레스 지수**(`[파형 아이콘]` + 구간별 컬러). |
| **하단 3컬럼 — 중앙** | **실시간 심박수**(`[하트] bpm`), 최근 구간이 빨간색으로 강조된 **24포인트 심박 추이 그래프**, **Garmin 5구간 컬러 VO2 MAX**. |
| **하단 3컬럼 — 우측** | **일일 걸음 수**(천단위 콤마 + 동적 목표 진행 바, 100% 달성 시 녹색 전환) 및 **일일 소모 칼로리**(`[불꽃 아이콘] kcal`). |
| **하단 푸터 — 1줄** | **좌측**: **81개 지역 세계 듀얼 타임**(`[지구본]` + 서머타임 자동 반영 45개 도시 및 전체 UTC 오프셋). `표시 안 함` 선택 시 빈 공간을 자동으로 채우는 **스마트 슬롯**으로 **오늘 이동 거리(`[경로 아이콘] km`)** 를 표시.<br>**우측**: **배터리 게이지 + `%`** (10% 이하 시 빨간색 경고). |
| **하단 푸터 — 2줄** | **아웃도어·활동 요약(아이콘+숫자)**: **현재 고도(`[산] m`)**, **기압(`[기압계] hPa`)**, **오른 층수(`[계단]`)** 를 화면 폭에 맞춰 자동 배치. |

### 터치 길게 누르기 (Touch & Hold)

- **상단 날씨 영역 길게 누르기** → 가민 기본 **날씨** 상세 위젯 실행 (`Complications.exitTo`)
- **하단 좌측 컬럼 길게 누르기** → 가민 기본 **바디 배터리** 상세 위젯 실행
- **하단 중앙 컬럼 길게 누르기** → 가민 기본 **심박수** 상세 위젯 실행
- **하단 우측 컬럼 길게 누르기** → 가민 기본 **걸음 수** 상세 위젯 실행
- *(절전/AOD 상태에서는 오작동 방지를 위해 터치 입력을 자동 차단합니다.)*

### 배터리 · AMOLED AOD · 보안 최적화

- **멀티 티어 TTL 캐싱 & 핫루프 최적화**: 프레임당 `Time.now()` 1회 호출, 고정폭 시·분/초 폭 사전 캐싱, 심박 그래프 좌표 캐싱(`hrHistoryVersion`), 캐시 딕셔너리 재사용, 센서별 최적 갱신 주기(활동 1초 · 배터리/알림 10초 · 바디배터리 60초 · 심박이력/스트레스/고도/기압 180초 · 날씨/일출일몰/VO2 600초) 적용.
- **저배터리(≤15%) 자동 절전**: 배터리 15% 이하에서는 활성 화면의 초 표시를 자동으로 숨기고(충전 시 자동 복원), AOD에서는 불필요한 센서 조회를 중단해 시·분과 배터리 `%`만 최소 표시합니다.
- **AMOLED 번인 방지 AOD**: 순수 블랙 배경 위 약 **55% 감광된 아웃라인 시·분**과 매분 **8단계 ±3px 픽셀 시프트**를 적용합니다. MIP 디스플레이 기기는 초만 숨긴 채 전체 화면을 유지합니다.
- **보안·프라이버시·안정성**: 모든 `Properties` 읽기에 예외 방어(`safeGetProp`), 색상 최소 휘도 검증(`sanitizeReadableColor`)으로 가독성 손상 차단, 숫자 설정값 범위 클램핑, 최소 권한(`ComplicationSubscriber`, `Positioning`, `SensorHistory`) 유지, 오프라인 일출·일몰용 위치 캐시 `0.1°`(약 11 km) 저정밀 양자화 저장.

### 설정 및 커스터마이징 (Connect IQ 앱 & 워치 내 설정)

- **기본**: 표시 언어(시스템/EN/KO/JA/ZH/ES/DE/FR), 시간 체계(`24시간제` / `12시간제`), 온도 단위(`°C` / `°F`), 초 표시/숨김.
- **세계시간**: 81개 지역 듀얼 타임(주요 45개 도시 DST 자동 반영 + 전체 UTC 오프셋 + 표시 안 함).
- **스타일/목표**:
  - **강조 색상 (5종)**: 택티컬 오렌지, 러너 시안, 네온 그린, 레이싱 레드, 솔라 앰버
  - **시간 색상 (7종)**: 화이트, 택티컬 오렌지, 러너 시안, 네온 그린, 레이싱 레드, 솔라 앰버, 아이스 블루
  - **날짜/요일 색상 (7종)**: 화이트, 택티컬 오렌지, 러너 시안, 네온 그린, 레이싱 레드, 솔라 앰버, 아이스 블루
  - **주간 러닝 목표**: `5–200 km` · **일일 걸음 목표**: `1,000–50,000`
- **설정 편의성**: Connect IQ 모바일 앱의 `<group>` 저장 버그를 회피하는 분류 접두어 평면 설정 + 워치 기기 내 하위 선택 메뉴 및 포커스 자동 복원 지원.

---

<a id="supported-devices--architecture"></a>
## Supported Devices & Architecture / 지원 기기 및 구조

- **Minimum API Level**: `4.2.0`
- **Supported Models (72 devices)**: Forerunner 970 / 965 / 955 / 570 / 265 / 255 / 170 / 165, Fenix 9 / 8 / 7 / E series, Epix (Gen 2) / Pro, Enduro 3 / 4, MARQ Gen 2 / 3, Descent Mk3 / G2, Approach S72 / S70 / S50, Venu 4 / 3 / 2 / Sq 2 / X1, Vivoactive 6 / 5, Instinct 3 / E / Crossover AMOLED.
- **12 Resolution Packs**: Round (`454`, `416`, `390`, `360`, `280`, `260`, `240`, `218`), Rectangle (`448×486`, `320×360`), Instinct (`176×176`).

```text
OmniDigital/
├── manifest.xml                 # 72 supported devices, minimal permissions, 36 languages
├── monkey.jungle                # Resource & Instinct 176x176 mapping
├── source/
│   ├── OmniDigitalApp.mc        # App lifecycle, About metadata auto-sync, settings entry
│   ├── OmniDigitalView.mc       # Digital renderer, curved arch, 3-col dock, AOD, Touch & Hold
│   ├── OmniDigitalDelegate.mc   # Long-press gesture delegate
│   ├── DataManager.mc           # Multi-tier TTL sensor/weather/outdoor/81-timezone manager
│   └── SettingsMenu.mc          # On-watch Menu2 submenus with focus restoration
├── resources*/                  # 12 resolution packs (25 icons + 6 custom BMFonts + i18n)
└── tools/
    ├── generate_assets.swift    # macOS CoreGraphics/CoreText 4× supersampled asset & BMFont generator
    └── generate_assets.sh       # Automated multi-resolution generation script
```

### Build & Development / 빌드 방법

1. Install the **Monkey C (Garmin Connect IQ)** VS Code extension and Connect IQ SDK **4.2.0+**.
2. To regenerate all 12 resolution packs (25 icons + 6 custom BMFonts) on macOS:
   ```bash
   ./tools/generate_assets.sh
   ```
3. Build for a target device (e.g., `fr970`) or export a multi-device `.iq` store package:
   ```bash
   monkeyc -d fr970 -f monkey.jungle -o bin/OmniDigital.prg -y ../developer_key -l 3 -w
   monkeyc -e -f monkey.jungle -o OmniDigital.iq -y ../developer_key -r -l 3 -w
   ```

---

<a id="faq--troubleshooting"></a>
## FAQ & Troubleshooting / 자주 묻는 질문

- **Sunrise/Sunset shows `--:--` or wrong location? / 일출·일몰이 표시되지 않거나 위치가 다를 때**
  - Start any GPS activity outdoors for a few seconds so your watch acquires a fresh GPS fix (or sync weather via Garmin Connect). In the Simulator, use `Simulation → Set Position`.
  - 실외에서 GPS 활동을 잠깐 시작해 위성 수신을 한 번 완료하거나 Garmin Connect 앱과 날씨를 동기화하면 현재 위치 기준으로 자동 계산됩니다.
- **VO2 MAX doesn't appear? / VO2 MAX가 표시되지 않을 때**
  - Requires at least one recorded outdoor running or cycling activity on the watch so Garmin calculates your VO2 MAX (`Complications`).
  - 워치에 야외 러닝 또는 사이클링 기록이 1회 이상 누적되어 가민 VO2 MAX가 산출되면 자동으로 표시됩니다.
- **How to maximize battery life? / 배터리를 더 오래 쓰고 싶을 때**
  - Turn off `Show Seconds` (`[General] Show Seconds` → `Off`) in settings. Even when enabled, seconds automatically turn off below 15% battery and restore upon charging.
  - 설정에서 `[기본] 초 표시`를 `숨김`으로 설정하면 배터리 사용 시간을 더욱 늘릴 수 있습니다. 켜 둔 상태에서도 배터리 15% 이하에서는 초 표시가 자동으로 꺼집니다.

### Changelog / 변경 이력

- **v1.0.1**: Added dedicated **Sunrise & Sunset icons** (horizon + rising/setting half-sun + directional arrow) across all 12 resolution packs so sunrise/sunset times are unmistakable at a glance; enlarged non-time fonts (+11–18%) and refined spacing for crisp legibility across all data zones.
- **v1.0.0**: Initial release — giant tabular digital clock with customizable Time/Date/Accent colors and 12h/24h support, 12 o'clock curved weekly running arch with tangent-rotated runner icon, icon-first weather (`↓Low ↑High`, humidity, wind) & notification bar, 3-column telemetry dock (Body Battery/Recovery/Stress · HR/24-pt Trend/VO2 MAX · Steps/Calories), 81-zone World Dual Time with Daily Distance smart fallback, Altitude/Pressure/Floors footer, Touch & Hold shortcuts, dimmed hollow-outline AMOLED AOD, battery & security hardening, and 72-device multi-resolution support.

---

<a id="support-the-developer--개발자-응원하기"></a>
## Support the Developer / 개발자 응원하기 ☕

### English

**OmniDigital - Digital Watch Face** is developed and maintained with care for fellow runners and Garmin enthusiasts, completely free to use.
If you enjoy using OmniDigital, you can support future updates through either option below.

- **Buy Me a Coffee**: [buymeacoffee.com/nuji](https://buymeacoffee.com/nuji)
- **PayPal.me**: [paypal.me/nuji99](https://paypal.me/nuji99)

<p align="center">
  <a href="https://buymeacoffee.com/nuji"><img src="docs/screenshots/buymeacoffee_qr.png" alt="Buy Me a Coffee QR code" width="220" /></a>
</p>

> Thank you so much for your support, feedback, and happy running!

---

### 한국어

**OmniDigital - Digital Watch Face**는 러너와 가민 사용자분들을 위해 정성껏 만들고 무료로 공유하는 워치페이스입니다.
OmniDigital이 마음에 드셨다면 아래 방법으로 다음 업데이트를 응원하실 수 있습니다.

- **Buy Me a Coffee**: [buymeacoffee.com/nuji](https://buymeacoffee.com/nuji)
- **PayPal.me**: [paypal.me/nuji99](https://paypal.me/nuji99)

> 사용해 주시고 응원해 주셔서 진심으로 감사합니다. 즐겁고 안전한 러닝 되세요!
