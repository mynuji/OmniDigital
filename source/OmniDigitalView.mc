import Toybox.Application.Properties;
import Toybox.Complications;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;
import Toybox.Time;
import Toybox.Time.Gregorian;
import Toybox.WatchUi;

class OmniDigitalView extends WatchUi.WatchFace {

    private var _data as DataManager;

    // 사용자 설정
    private var _dualZone as Number = 0;
    private var _language as Number = 0;
    private var _timeFormat as Number = 0;
    private var _tempUnit as Number = 0;
    private var _showSeconds as Boolean = true;
    private var _accentColor as Number = 0xFF6600;
    private var _timeColor as Number = 0xFFFFFF;
    private var _dateColor as Number = 0xFFFFFF;
    private var _weeklyGoalKm as Float = 40.0f;
    private var _stepGoal as Number = 10000;

    // 디스플레이 & 상태
    private var _isAwake as Boolean = true;
    private var _isVisible as Boolean = true;
    private var _requiresBurnIn as Boolean = false;
    private var _w as Number = 454;
    private var _h as Number = 454;
    private var _cx as Number = 227;
    private var _cy as Number = 227;
    private var _r as Float = 227.0f;

    // 프레임 핫루프 성능 캐시 (매초 중복 텍스트 측정 / 심박 좌표 연산 제거)
    private var _heroPairW as Number = 0;
    private var _heroColonW as Number = 0;
    private var _secPairW as Number = 0;
    private var _cachedHrVer as Number = -1;
    private var _cachedHrGX as Number = 0;
    private var _cachedHrGY as Number = 0;
    private var _cachedHrGW as Number = 0;
    private var _cachedHrGH as Number = 0;
    private var _cachedHrX as Array<Number> = [] as Array<Number>;
    private var _cachedHrY as Array<Number> = [] as Array<Number>;

    // 리소스 (폰트 & 아이콘)
    private var _fHero as WatchUi.FontResource?;
    private var _fHeroAod as WatchUi.FontResource?;
    private var _fSec as WatchUi.FontResource?;
    private var _fLarge as WatchUi.FontResource?;
    private var _fMed as WatchUi.FontResource?;
    private var _fSmall as WatchUi.FontResource?;
    private var _vecFontWeekly as Graphics.VectorFont?;

    // 아크 곡선 텍스트 & 회전 아이콘 캐시
    private var _hasDrawRadialText as Boolean = false;
    private var _hasDrawBitmap2 as Boolean = false;
    private var _hasBilinear as Boolean = false;
    private var _cachedWeeklyKm as Float = -1.0f;
    private var _cachedWeeklyGoal as Float = -1.0f;
    private var _cachedWeeklyLabel as String = "";
    private var _cachedWeeklyOffDeg as Number = 0;
    private var _cachedWeeklyIconCX as Number = 0;
    private var _cachedWeeklyIconCY as Number = 0;
    private var _cachedWeeklyIconX as Number = 0;
    private var _cachedWeeklyIconY as Number = 0;
    private var _cachedWeeklyIconXform as Graphics.AffineTransform? = null;

    private var _wxSun as WatchUi.BitmapResource?;
    private var _wxPartly as WatchUi.BitmapResource?;
    private var _wxCloud as WatchUi.BitmapResource?;
    private var _wxRain as WatchUi.BitmapResource?;
    private var _wxSnow as WatchUi.BitmapResource?;
    private var _btOff as WatchUi.BitmapResource?;
    private var _icRun as WatchUi.BitmapResource?;
    private var _icBolt as WatchUi.BitmapResource?;
    private var _icHeart as WatchUi.BitmapResource?;
    private var _icSteps as WatchUi.BitmapResource?;
    private var _icRecov as WatchUi.BitmapResource?;
    private var _icBell as WatchUi.BitmapResource?;
    private var _icFlame as WatchUi.BitmapResource?;
    private var _icAlarm as WatchUi.BitmapResource?;
    private var _icDnd as WatchUi.BitmapResource?;
    private var _icDrop as WatchUi.BitmapResource?;
    private var _icWind as WatchUi.BitmapResource?;
    private var _icStress as WatchUi.BitmapResource?;
    private var _icGlobe as WatchUi.BitmapResource?;
    private var _icDist as WatchUi.BitmapResource?;
    private var _icAlt as WatchUi.BitmapResource?;
    private var _icPress as WatchUi.BitmapResource?;
    private var _icStairs as WatchUi.BitmapResource?;
    private var _icSunrise as WatchUi.BitmapResource?;
    private var _icSunset as WatchUi.BitmapResource?;

    // AOD 8단계 ±3px 번인 방지 픽셀 시프트 테이블
    private const AOD_OFFSETS = [
        [ 0, 0 ], [ 3, 0 ], [ 2, 2 ], [ 0, 3 ],
        [ -2, 2 ], [ -3, 0 ], [ -2, -2 ], [ 0, -3 ]
    ];

    function initialize() {
        WatchFace.initialize();
        _data = new DataManager();
        var ds = System.getDeviceSettings();
        if (ds != null && (ds has :requiresBurnInProtection)) {
            _requiresBurnIn = ds.requiresBurnInProtection;
        }
        reloadSettings();
    }

    private function safeGetProp(key as String) as Object? {
        try {
            return Properties.getValue(key);
        } catch (ex) {
            return null;
        }
    }

    // 비정상·초저휘도 색상 차단 (검정 배경과 겹쳐 시계 판독 불가 방지)
    private function sanitizeReadableColor(raw as Object?, fallback as Number) as Number {
        if (raw instanceof Number) {
            var masked = raw & 0xFFFFFF;
            var r = (masked >> 16) & 0xFF;
            var g = (masked >> 8) & 0xFF;
            var b = masked & 0xFF;
            var luma = (r * 299 + g * 587 + b * 114) / 1000;
            if (luma >= 45) {
                return masked;
            }
        }
        return fallback;
    }

    // AOD 절전·번인 보호용 ~55% 휘도 감광
    private function dimColor(col as Number) as Number {
        var r = (((col >> 16) & 0xFF) * 55) / 100;
        var g = (((col >> 8) & 0xFF) * 55) / 100;
        var b = ((col & 0xFF) * 55) / 100;
        return (r << 16) | (g << 8) | b;
    }

    function reloadSettings() as Void {
        var dz = safeGetProp("DualZone");
        _dualZone = (dz instanceof Number && isValidDualZone(dz)) ? dz : 0;

        var lang = safeGetProp("Language");
        _language = (lang instanceof Number && lang >= 0 && lang <= 7) ? lang : 0;

        var tf = safeGetProp("TimeFormat");
        _timeFormat = (tf instanceof Number && tf == 1) ? 1 : 0;

        var tu = safeGetProp("TempUnit");
        _tempUnit = (tu instanceof Number && tu == 1) ? 1 : 0;

        var ss = safeGetProp("ShowSeconds");
        if (ss instanceof Number) {
            _showSeconds = (ss != 0);
        } else if (ss instanceof Boolean) {
            _showSeconds = ss;
        } else {
            _showSeconds = true;
        }

        _accentColor = sanitizeReadableColor(safeGetProp("AccentColor"), 0xFF6600);
        _timeColor   = sanitizeReadableColor(safeGetProp("TimeColor"), 0xFFFFFF);
        _dateColor   = sanitizeReadableColor(safeGetProp("DateColor"), 0xFFFFFF);

        var g = safeGetProp("WeeklyGoalKm");
        if (g instanceof Number) {
            var km = g;
            if (km < 5) { km = 5; }
            if (km > 200) { km = 200; }
            _weeklyGoalKm = km.toFloat();
        } else {
            _weeklyGoalKm = 40.0f;
        }

        var sg = safeGetProp("StepGoal");
        if (sg instanceof Number) {
            var st = sg;
            if (st < 1000) { st = 1000; }
            if (st > 50000) { st = 50000; }
            _stepGoal = st;
        } else {
            _stepGoal = 10000;
        }

        _data.configure(_language, _timeFormat, _tempUnit);
    }

    private function isValidDualZone(z as Number) as Boolean {
        return (z == 0) || (z >= 1 && z <= 45) || (z >= 101 && z <= 127) || (z >= 130 && z <= 137);
    }

    function shutdown() as Void {
        _data.shutdown();
    }

    function onLayout(dc as Dc) as Void {
        _w = dc.getWidth();
        _h = dc.getHeight();
        _cx = _w / 2;
        _cy = _h / 2;
        _r = ((_w < _h) ? _w : _h).toFloat() / 2.0f;

        _fHero    = WatchUi.loadResource(Rez.Fonts.FontHero) as WatchUi.FontResource;
        _fHeroAod = WatchUi.loadResource(Rez.Fonts.FontHeroAod) as WatchUi.FontResource;
        _fSec     = WatchUi.loadResource(Rez.Fonts.FontSec) as WatchUi.FontResource;
        _fLarge   = WatchUi.loadResource(Rez.Fonts.FontLarge) as WatchUi.FontResource;
        _fMed     = WatchUi.loadResource(Rez.Fonts.FontMedium) as WatchUi.FontResource;
        _fSmall   = WatchUi.loadResource(Rez.Fonts.FontSmall) as WatchUi.FontResource;

        _hasDrawRadialText = (dc has :drawRadialText);
        _hasDrawBitmap2    = (dc has :drawBitmap2);
        _hasBilinear       = (Graphics has :FILTER_MODE_BILINEAR);
        _cachedWeeklyKm    = -1.0f;
        _cachedHrVer       = -1;

        var hf = (_fHero != null) ? _fHero : Graphics.FONT_NUMBER_THAI_HOT;
        var sf = (_fSec != null) ? _fSec : Graphics.FONT_MEDIUM;
        _heroPairW  = dc.getTextWidthInPixels("00", hf);
        _heroColonW = dc.getTextWidthInPixels(":", hf);
        _secPairW   = dc.getTextWidthInPixels("00", sf);

        var weeklyPx = (_r * 0.128f).toNumber();
        if (weeklyPx < 16) { weeklyPx = 16; }
        _vecFontWeekly = loadVectorFont(weeklyPx);

        _wxSun    = WatchUi.loadResource(Rez.Drawables.WxSun) as WatchUi.BitmapResource;
        _wxPartly = WatchUi.loadResource(Rez.Drawables.WxPartly) as WatchUi.BitmapResource;
        _wxCloud  = WatchUi.loadResource(Rez.Drawables.WxCloud) as WatchUi.BitmapResource;
        _wxRain   = WatchUi.loadResource(Rez.Drawables.WxRain) as WatchUi.BitmapResource;
        _wxSnow   = WatchUi.loadResource(Rez.Drawables.WxSnow) as WatchUi.BitmapResource;
        _btOff    = WatchUi.loadResource(Rez.Drawables.BtOff) as WatchUi.BitmapResource;
        _icRun    = WatchUi.loadResource(Rez.Drawables.IcRun) as WatchUi.BitmapResource;
        _icBolt   = WatchUi.loadResource(Rez.Drawables.IcBolt) as WatchUi.BitmapResource;
        _icHeart  = WatchUi.loadResource(Rez.Drawables.IcHeart) as WatchUi.BitmapResource;
        _icSteps  = WatchUi.loadResource(Rez.Drawables.IcSteps) as WatchUi.BitmapResource;
        _icRecov  = WatchUi.loadResource(Rez.Drawables.IcRecov) as WatchUi.BitmapResource;
        _icBell   = WatchUi.loadResource(Rez.Drawables.IcBell) as WatchUi.BitmapResource;
        _icFlame  = WatchUi.loadResource(Rez.Drawables.IcFlame) as WatchUi.BitmapResource;
        _icAlarm  = WatchUi.loadResource(Rez.Drawables.IcAlarm) as WatchUi.BitmapResource;
        _icDnd    = WatchUi.loadResource(Rez.Drawables.IcDnd) as WatchUi.BitmapResource;
        _icDrop   = WatchUi.loadResource(Rez.Drawables.IcDrop) as WatchUi.BitmapResource;
        _icWind   = WatchUi.loadResource(Rez.Drawables.IcWind) as WatchUi.BitmapResource;
        _icStress = WatchUi.loadResource(Rez.Drawables.IcStress) as WatchUi.BitmapResource;
        _icGlobe  = WatchUi.loadResource(Rez.Drawables.IcGlobe) as WatchUi.BitmapResource;
        _icDist   = WatchUi.loadResource(Rez.Drawables.IcDist) as WatchUi.BitmapResource;
        _icAlt    = WatchUi.loadResource(Rez.Drawables.IcAlt) as WatchUi.BitmapResource;
        _icPress  = WatchUi.loadResource(Rez.Drawables.IcPress) as WatchUi.BitmapResource;
        _icStairs = WatchUi.loadResource(Rez.Drawables.IcStairs) as WatchUi.BitmapResource;
        _icSunrise = WatchUi.loadResource(Rez.Drawables.IcSunrise) as WatchUi.BitmapResource;
        _icSunset  = WatchUi.loadResource(Rez.Drawables.IcSunset) as WatchUi.BitmapResource;
    }

    function onShow() as Void {
        _isVisible = true;
        reloadSettings();
    }

    function onHide() as Void {
        _isVisible = false;
    }

    function onEnterSleep() as Void {
        _isAwake = false;
        WatchUi.requestUpdate();
    }

    function onExitSleep() as Void {
        _isAwake = true;
        WatchUi.requestUpdate();
    }

    // Touch & Hold 위젯 바로가기 (절전/비표시 중 오작동 차단)
    function handlePress(x as Number, y as Number) as Boolean {
        if (!_isAwake || !_isVisible || !(Toybox has :Complications) || !(Complications has :exitTo)) {
            return false;
        }
        var compType = null;
        if (y < (_cy - (_r * 0.30f).toNumber())) {
            compType = Complications.COMPLICATION_TYPE_CURRENT_WEATHER;
        } else if (y >= (_cy + (_r * 0.14f).toNumber()) && y <= (_cy + (_r * 0.58f).toNumber())) {
            var leftEdge  = _cx - (_r * 0.285f).toNumber();
            var rightEdge = _cx + (_r * 0.285f).toNumber();
            if (x < leftEdge) {
                compType = Complications.COMPLICATION_TYPE_BODY_BATTERY;
            } else if (x > rightEdge) {
                compType = Complications.COMPLICATION_TYPE_STEPS;
            } else {
                compType = Complications.COMPLICATION_TYPE_HEART_RATE;
            }
        }
        if (compType != null) {
            try {
                Complications.exitTo(new Complications.Id(compType));
                return true;
            } catch (ex) {
            }
        }
        return false;
    }

    function onUpdate(dc as Dc) as Void {
        var nowMoment = Time.now();
        _data.beginFrame(nowMoment);
        var info = Gregorian.info(nowMoment, Time.FORMAT_SHORT);

        if (dc has :setAntiAlias) {
            dc.setAntiAlias(true);
        }

        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();

        if (!_isAwake && _requiresBurnIn) {
            drawAod(dc, info);
            return;
        }

        drawTopWeeklyArch(dc);
        drawDateAndWeather(dc, info);
        drawStatusBar(dc);
        drawHeroTime(dc, info);
        drawDividerLines(dc);
        drawTelemetryDock(dc);
        drawBottomFooter(dc);
    }

    private function loadVectorFont(pxSize as Number) as Graphics.VectorFont? {
        if (!(Graphics has :getVectorFont)) {
            return null;
        }
        var faces = [
            "RobotoCondensedBold",
            "RobotoBold",
            "BionicBold",
            "Swiss721Bold",
            "RobotoCondensedRegular",
            "RobotoRegular",
            "NotoSansRegular"
        ] as Array<String>;
        try {
            var vf = Graphics.getVectorFont({ :face => faces, :size => pxSize });
            if (vf != null) {
                return vf;
            }
        } catch (ex) {
        }
        return null;
    }

    // ========================================================================
    // 1. 12시 외곽 주간 러닝 목표 아크 (144° -> 36°) + 아크 곡선 텍스트 & 회전 아이콘
    // ========================================================================
    private function drawTopWeeklyArch(dc as Dc) as Void {
        var arcR = (_r * 0.968f).toNumber();
        var penW = (_r * 0.036f).toNumber();
        if (penW < 3) { penW = 3; }

        var runKm = _data.weeklyRunKm;
        var ratio = (_weeklyGoalKm > 0.0f) ? (runKm / _weeklyGoalKm) : 0.0f;
        if (ratio < 0.0f) { ratio = 0.0f; }
        if (ratio > 1.0f) { ratio = 1.0f; }
        var goalMet = (ratio >= 1.0f);

        var startDeg = 144;
        var totalSpan = 108;
        var sweep = (totalSpan.toFloat() * ratio).toNumber();
        if (ratio > 0.0f && sweep < 3) { sweep = 3; }
        if (sweep > totalSpan) { sweep = totalSpan; }

        // 미달성 구간: 점선 아크 (그리기 호출 최소화 step=6)
        var remStart = startDeg - sweep - ((sweep > 0) ? 2 : 0);
        if (remStart > 36) {
            var dashW = (penW > 3) ? (penW - 2) : penW;
            dc.setPenWidth(dashW);
            dc.setColor(0x3B4454, Graphics.COLOR_TRANSPARENT);
            for (var deg = remStart; deg > 37; deg -= 6) {
                var endD = deg - 3;
                if (endD < 36) { endD = 36; }
                dc.drawArc(_cx, _cy, arcR, Graphics.ARC_CLOCKWISE, deg, endD);
            }
        }

        // 달성 구간: 선명한 실선 아크 (100% 달성 시 에메랄드 그린)
        if (sweep > 0) {
            dc.setPenWidth(penW);
            dc.setColor(goalMet ? 0x10B981 : _accentColor, Graphics.COLOR_TRANSPARENT);
            dc.drawArc(_cx, _cy, arcR, Graphics.ARC_CLOCKWISE, startDeg, startDeg - sweep);
        }
        dc.setPenWidth(1);

        // 아크 곡선 누적거리 텍스트 + 접선 회전 러닝 아이콘 (값 변경 시에만 재계산)
        var textR = (_r * 0.855f).toNumber();
        var vfW = _vecFontWeekly;
        var runIcon = _icRun;

        if (_cachedWeeklyKm != runKm || _cachedWeeklyGoal != _weeklyGoalKm) {
            _cachedWeeklyKm = runKm;
            _cachedWeeklyGoal = _weeklyGoalKm;
            var kmStr = (runKm < 0.05f) ? "0" : runKm.format("%.1f");
            _cachedWeeklyLabel = kmStr + "/" + _weeklyGoalKm.format("%.0f") + "km";
            _cachedWeeklyOffDeg = 0;
            _cachedWeeklyIconXform = null;

            if (vfW != null && _hasDrawRadialText && runIcon != null) {
                var wPx = dc.getTextWidthInPixels(_cachedWeeklyLabel, vfW).toFloat();
                var iconW = runIcon.getWidth();
                var iconH = runIcon.getHeight();
                var radToDeg = 180.0f / Math.PI.toFloat();
                var halfTextDeg = ((wPx / 2.0f) / textR.toFloat()) * radToDeg;
                var iconCenterStepDeg = (((iconW.toFloat() * 0.45f) + 4.0f) / textR.toFloat()) * radToDeg;
                var iconTotalSpanDeg = (((iconW.toFloat() * 0.90f) + 4.0f) / textR.toFloat()) * radToDeg;
                _cachedWeeklyOffDeg = (iconTotalSpanDeg / 2.0f).toNumber();
                var iconAngleDeg = 90.0f - _cachedWeeklyOffDeg.toFloat() + halfTextDeg + iconCenterStepDeg;
                var iconRad = iconAngleDeg * Math.PI / 180.0d;
                _cachedWeeklyIconCX = _cx + (Math.cos(iconRad) * textR).toNumber();
                _cachedWeeklyIconCY = _cy - (Math.sin(iconRad) * textR).toNumber();
                _cachedWeeklyIconX = _cachedWeeklyIconCX - (iconW / 2);
                _cachedWeeklyIconY = _cachedWeeklyIconCY - (iconH / 2);

                if (_hasDrawBitmap2) {
                    var iconRotRad = ((90.0d - iconAngleDeg.toDouble()) * Math.PI / 180.0d).toFloat();
                    var xf = new Graphics.AffineTransform();
                    xf.rotate(iconRotRad);
                    xf.translate(-(iconW.toFloat() / 2.0f), -(iconH.toFloat() / 2.0f));
                    _cachedWeeklyIconXform = xf;
                }
            }
        }

        var label = _cachedWeeklyLabel;
        var textCol = goalMet ? 0x6BE6A0 : _accentColor;
        dc.setColor(textCol, Graphics.COLOR_TRANSPARENT);

        if (vfW != null && _hasDrawRadialText) {
            if (runIcon != null) {
                var iconXf = _cachedWeeklyIconXform;
                if (iconXf != null && _hasDrawBitmap2) {
                    try {
                        if (_hasBilinear) {
                            dc.drawBitmap2(_cachedWeeklyIconCX, _cachedWeeklyIconCY, runIcon, {
                                :transform  => iconXf,
                                :filterMode => Graphics.FILTER_MODE_BILINEAR
                            });
                        } else {
                            dc.drawBitmap2(_cachedWeeklyIconCX, _cachedWeeklyIconCY, runIcon, {
                                :transform => iconXf
                            });
                        }
                    } catch (ex) {
                        dc.drawBitmap(_cachedWeeklyIconX, _cachedWeeklyIconY, runIcon);
                    }
                } else {
                    dc.drawBitmap(_cachedWeeklyIconX, _cachedWeeklyIconY, runIcon);
                }
            }
            dc.drawRadialText(
                _cx,
                _cy,
                vfW,
                label,
                Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER,
                90 - _cachedWeeklyOffDeg,
                textR,
                Graphics.RADIAL_TEXT_DIRECTION_CLOCKWISE
            );
        } else {
            var font = (_fSmall != null) ? _fSmall : Graphics.FONT_XTINY;
            var y = _cy - textR;
            drawIconAndTextCentered(dc, runIcon, label, font, textCol, _cx, y, 4);
        }
    }

    // ========================================================================
    // 2. 상단 날짜 + 실시간 날씨 (현재기온 · 최저/최고 · 강수확률)
    // ========================================================================
    private function drawDateAndWeather(dc as Dc, info as Gregorian.Info) as Void {
        var dateStr = _data.formatDateString(info);
        var dateFont = (_fLarge != null) ? _fLarge : Graphics.FONT_SMALL;
        var dateY = _cy - (_r * 0.655f).toNumber();
        dc.setColor(_dateColor, Graphics.COLOR_TRANSPARENT);
        dc.drawText(_cx, dateY, dateFont, dateStr, Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);

        var wx = _data.getWeatherSummary();
        var tempStr = wx[:temp] as String;
        var loTemp = wx[:loTemp] as String;
        var hiTemp = wx[:hiTemp] as String;
        var iconBmp = getWeatherBitmap(wx[:icon] as Symbol);

        var wxFont = (_fSmall != null) ? _fSmall : Graphics.FONT_XTINY;
        var wxY = _cy - (_r * 0.520f).toNumber();
        var hasHiLo = (loTemp.length() > 0 && hiTemp.length() > 0);

        if (!hasHiLo) {
            drawIconAndTextCentered(dc, iconBmp, tempStr, wxFont, 0xFFFFFF, _cx, wxY, 5);
            return;
        }

        // [날씨 아이콘] 현재기온(흰색)   ↓최저(파랑)  ↑최고(주황)
        var iconW = (iconBmp != null) ? iconBmp.getWidth() : 0;
        var iconGap = (iconW > 0) ? 5 : 0;
        var tempW = dc.getTextWidthInPixels(tempStr, wxFont);
        var sepGap = (_r * 0.048f).toNumber();
        if (sepGap < 6) { sepGap = 6; }
        var pairGap = (_r * 0.036f).toNumber();
        if (pairGap < 5) { pairGap = 5; }
        var arrowSz = (_r * 0.040f).toNumber();
        if (arrowSz < 6) { arrowSz = 6; }
        var arrowGap = 2;

        var loW = arrowSz + arrowGap + dc.getTextWidthInPixels(loTemp, wxFont);
        var hiW = arrowSz + arrowGap + dc.getTextWidthInPixels(hiTemp, wxFont);
        var totalW = iconW + iconGap + tempW + sepGap + loW + pairGap + hiW;
        var curX = _cx - totalW / 2;

        if (iconBmp != null) {
            dc.drawBitmap(curX, wxY - iconBmp.getHeight() / 2, iconBmp);
            curX += iconW + iconGap;
        }

        dc.setColor(0xFFFFFF, Graphics.COLOR_TRANSPARENT);
        dc.drawText(curX, wxY, wxFont, tempStr, Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);
        curX += tempW + sepGap;

        // 최저 기온 (파란색 ↓)
        drawSunArrow(dc, curX + arrowSz / 2, wxY, arrowSz, false, 0x38BDF8);
        curX += arrowSz + arrowGap;
        dc.setColor(0x38BDF8, Graphics.COLOR_TRANSPARENT);
        dc.drawText(curX, wxY, wxFont, loTemp, Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);
        curX += dc.getTextWidthInPixels(loTemp, wxFont) + pairGap;

        // 최고 기온 (주황색 ↑)
        drawSunArrow(dc, curX + arrowSz / 2, wxY, arrowSz, true, 0xFB923C);
        curX += arrowSz + arrowGap;
        dc.setColor(0xFB923C, Graphics.COLOR_TRANSPARENT);
        dc.drawText(curX, wxY, wxFont, hiTemp, Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);
    }

    // ========================================================================
    // 3. 상태 배지 바 (아이콘 중심: 알림 · 일출/일몰 · 습도 · 풍속 · 알람 · DND · BT)
    // ========================================================================
    private function drawStatusBar(dc as Dc) as Void {
        var bat = _data.getBatteryInfo();
        var wx = _data.getWeatherSummary();
        var notif = bat[:notif] as Number;
        var alarms = bat[:alarms] as Number;
        var dnd = bat[:dnd] as Boolean;
        var connected = bat[:connected] as Boolean;
        var sunTime = wx[:sunTime] as String;
        var isSunrise = wx[:isSunrise] as Boolean;
        var humidity = wx[:humidity] as String;
        var wind = wx[:wind] as String;

        var font = (_fSmall != null) ? _fSmall : Graphics.FONT_XTINY;
        var y = _cy - (_r * 0.392f).toNumber();
        var gap = (_r * 0.048f).toNumber();
        if (gap < 5) { gap = 5; }
        var maxRowW = (_r * 1.66f).toNumber();

        // 필수 항목 폭 계산
        var notifStr = (notif > 0) ? notif.format("%d") : "";
        var notifW = 0;
        if (notif > 0) {
            var bw = (_icBell != null) ? _icBell.getWidth() : 0;
            notifW = bw + 3 + dc.getTextWidthInPixels(notifStr, font);
        }

        var sunBmp = isSunrise ? _icSunrise : _icSunset;
        var arrowW = (_r * 0.042f).toNumber();
        if (arrowW < 7) { arrowW = 7; }
        var sunIconW = (sunBmp != null) ? sunBmp.getWidth() : arrowW;
        var sunW = sunIconW + 4 + dc.getTextWidthInPixels(sunTime, font);

        var alarmW = (alarms > 0 && _icAlarm != null) ? _icAlarm.getWidth() : 0;
        var dndW   = (dnd && _icDnd != null) ? _icDnd.getWidth() : 0;
        var btW    = (!connected && _btOff != null) ? _btOff.getWidth() : 0;

        var totalW = sunW;
        if (notifW > 0) { totalW += notifW + gap; }
        if (alarmW > 0) { totalW += alarmW + gap; }
        if (dndW > 0)   { totalW += dndW + gap; }
        if (btW > 0)    { totalW += btW + gap; }

        // 여유 폭에 맞춰 [물방울] 습도 · [바람] 풍속 아이콘+숫자 포함
        var humW = 0;
        if (humidity.length() > 0) {
            var dw = (_icDrop != null) ? (_icDrop.getWidth() + 3) : 0;
            var wHum = dw + dc.getTextWidthInPixels(humidity, font);
            if (totalW + gap + wHum <= maxRowW) {
                humW = wHum;
                totalW += gap + humW;
            }
        }

        var windW = 0;
        if (wind.length() > 0) {
            var ww = (_icWind != null) ? (_icWind.getWidth() + 3) : 0;
            var wWind = ww + dc.getTextWidthInPixels(wind, font);
            if (totalW + gap + wWind <= maxRowW) {
                windW = wWind;
                totalW += gap + windW;
            }
        }

        var curX = _cx - totalW / 2;

        // 1) 알림 배지
        if (notifW > 0) {
            if (_icBell != null) {
                dc.drawBitmap(curX, y - _icBell.getHeight() / 2, _icBell);
                curX += _icBell.getWidth() + 3;
            }
            dc.setColor(0x38BDF8, Graphics.COLOR_TRANSPARENT);
            dc.drawText(curX, y, font, notifStr, Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);
            curX += dc.getTextWidthInPixels(notifStr, font) + gap;
        }

        // 2) 일출/일몰 아이콘 + 시각
        var sunCol = isSunrise ? 0xFBBF24 : 0xFB923C;
        if (sunBmp != null) {
            dc.drawBitmap(curX, y - sunBmp.getHeight() / 2, sunBmp);
            curX += sunBmp.getWidth() + 4;
        } else {
            drawSunArrow(dc, curX + arrowW / 2, y, arrowW, isSunrise, sunCol);
            curX += arrowW + 4;
        }
        dc.setColor(sunCol, Graphics.COLOR_TRANSPARENT);
        dc.drawText(curX, y, font, sunTime, Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);
        curX += dc.getTextWidthInPixels(sunTime, font) + gap;

        // 3) 습도 ([물방울] 45%)
        if (humW > 0) {
            if (_icDrop != null) {
                dc.drawBitmap(curX, y - _icDrop.getHeight() / 2, _icDrop);
                curX += _icDrop.getWidth() + 3;
            }
            dc.setColor(0x60A5FA, Graphics.COLOR_TRANSPARENT);
            dc.drawText(curX, y, font, humidity, Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);
            curX += dc.getTextWidthInPixels(humidity, font) + gap;
        }

        // 4) 풍속 ([바람] 3m/s)
        if (windW > 0) {
            if (_icWind != null) {
                dc.drawBitmap(curX, y - _icWind.getHeight() / 2, _icWind);
                curX += _icWind.getWidth() + 3;
            }
            dc.setColor(0x94A3B8, Graphics.COLOR_TRANSPARENT);
            dc.drawText(curX, y, font, wind, Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);
            curX += dc.getTextWidthInPixels(wind, font) + gap;
        }

        // 5) 알람 / DND / 블루투스 끊김
        if (alarmW > 0 && _icAlarm != null) {
            dc.drawBitmap(curX, y - _icAlarm.getHeight() / 2, _icAlarm);
            curX += alarmW + gap;
        }
        if (dndW > 0 && _icDnd != null) {
            dc.drawBitmap(curX, y - _icDnd.getHeight() / 2, _icDnd);
            curX += dndW + gap;
        }
        if (btW > 0 && _btOff != null) {
            dc.drawBitmap(curX, y - _btOff.getHeight() / 2, _btOff);
        }
    }

    // ========================================================================
    // 4. 중앙 초대형 디지털 시·분 + 우측 초 & 24H/AM·PM
    // ========================================================================
    private function drawHeroTime(dc as Dc, info as Gregorian.Info) as Void {
        var h = info.hour;
        var ampm = "24H";
        if (_timeFormat == 1) {
            ampm = (h >= 12) ? "PM" : "AM";
            h = h % 12;
            if (h == 0) { h = 12; }
        }
        var hhStr = h.format("%02d");
        var mmStr = info.min.format("%02d");
        var ssStr = info.sec.format("%02d");

        var heroFont = (_fHero != null) ? _fHero : Graphics.FONT_NUMBER_THAI_HOT;
        var secFont  = (_fSec != null) ? _fSec : Graphics.FONT_MEDIUM;
        var tagFont  = (_fSmall != null) ? _fSmall : Graphics.FONT_XTINY;

        var hhW = (_heroPairW > 0) ? _heroPairW : dc.getTextWidthInPixels(hhStr, heroFont);
        var colW = (_heroColonW > 0) ? _heroColonW : dc.getTextWidthInPixels(":", heroFont);
        var mmW = hhW;
        var timeW = hhW + colW + mmW;

        // 배터리 15% 이하 절전 모드에서는 초 표시 자동 숨김 (충전 시 자동 복원)
        var showSecNow = _showSeconds && _isAwake && !_data.isLowBattery();
        var showRightCol = showSecNow || (_timeFormat == 1);
        var rightW = 0;
        var rightGap = (_r * 0.030f).toNumber();
        if (rightGap < 4) { rightGap = 4; }
        if (showRightCol) {
            var sw = showSecNow ? ((_secPairW > 0) ? _secPairW : dc.getTextWidthInPixels("00", secFont)) : 0;
            var tw = dc.getTextWidthInPixels(ampm, tagFont);
            rightW = (sw > tw) ? sw : tw;
        }

        var totalW = showRightCol ? (timeW + rightGap + rightW) : timeW;
        var startX = _cx - totalW / 2;
        var timeY  = _cy - (_r * 0.088f).toNumber();

        // 시 (사용자 시간 색상) + 콜론 (강조색) + 분 (사용자 시간 색상)
        dc.setColor(_timeColor, Graphics.COLOR_TRANSPARENT);
        dc.drawText(startX, timeY, heroFont, hhStr, Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);

        dc.setColor(_accentColor, Graphics.COLOR_TRANSPARENT);
        dc.drawText(startX + hhW, timeY - (_r * 0.020f).toNumber(), heroFont, ":", Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);

        dc.setColor(_timeColor, Graphics.COLOR_TRANSPARENT);
        dc.drawText(startX + hhW + colW, timeY, heroFont, mmStr, Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);

        // 우측 24H/AM·PM + 라이브 초
        if (showRightCol) {
            var rx = startX + timeW + rightGap + rightW / 2;
            dc.setColor(_accentColor, Graphics.COLOR_TRANSPARENT);
            if (showSecNow) {
                dc.drawText(rx, timeY - (_r * 0.116f).toNumber(), tagFont, ampm, Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
                dc.setColor(0xD1D5DB, Graphics.COLOR_TRANSPARENT);
                dc.drawText(rx, timeY + (_r * 0.072f).toNumber(), secFont, ssStr, Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
            } else {
                dc.drawText(rx, timeY + (_r * 0.040f).toNumber(), tagFont, ampm, Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
            }
        }
    }

    // ========================================================================
    // 5. 구분선 (헤어라인)
    // ========================================================================
    private function drawDividerLines(dc as Dc) as Void {
        dc.setColor(0x222936, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(1);

        var divTopY = _cy + (_r * 0.135f).toNumber();
        var topHalfW = (_r * 0.78f).toNumber();
        dc.drawLine(_cx - topHalfW, divTopY, _cx + topHalfW, divTopY);

        var vTop = divTopY + (_r * 0.036f).toNumber();
        var vBot = _cy + (_r * 0.555f).toNumber();
        var vOff = (_r * 0.285f).toNumber();
        dc.drawLine(_cx - vOff, vTop, _cx - vOff, vBot);
        dc.drawLine(_cx + vOff, vTop, _cx + vOff, vBot);

        var divBotY = _cy + (_r * 0.592f).toNumber();
        var botHalfW = (_r * 0.58f).toNumber();
        dc.drawLine(_cx - botHalfW, divBotY, _cx + botHalfW, divBotY);
    }

    // ========================================================================
    // 6. 하단 3컬럼 텔레메트리 독
    //    좌: 바디배터리 + 회복시간 + 스트레스
    //    중: 심박수 + 24pt 심박 추이 그래프 + VO2 MAX
    //    우: 걸음 수 + 목표 진행 바 + 칼로리
    // ========================================================================
    private function drawTelemetryDock(dc as Dc) as Void {
        var colL = _cx - (_r * 0.555f).toNumber();
        var colC = _cx;
        var colR = _cx + (_r * 0.555f).toNumber();

        var yRow1 = _cy + (_r * 0.232f).toNumber();
        var yRow2 = _cy + (_r * 0.342f).toNumber();
        var yBar  = _cy + (_r * 0.415f).toNumber();
        var yRow4 = _cy + (_r * 0.505f).toNumber();

        var fVal = (_fMed != null) ? _fMed : Graphics.FONT_SMALL;
        var fSub = (_fSmall != null) ? _fSmall : Graphics.FONT_XTINY;
        var barW = (_r * 0.34f).toNumber();
        var barH = (_r * 0.024f).toNumber();
        if (barH < 3) { barH = 3; }

        // --- [좌측] 바디배터리 + 회복시간 + 진행 바 + 스트레스 ---
        var bb = _data.getBodyBattery();
        var bbStr = (bb != null) ? bb.format("%d") : "--";
        var bbCol = 0x38BDF8;
        if (bb != null) {
            if (bb <= 25) { bbCol = 0xFF453A; }
            else if (bb < 50) { bbCol = 0xF59E0B; }
        }
        drawIconAndTextCentered(dc, _icBolt, bbStr, fVal, bbCol, colL, yRow1, 3);

        var recH = _data.recoveryHours;
        var recText = (recH != null) ? (recH.format("%d") + "h") : "--h";
        drawIconAndTextCentered(dc, _icRecov, recText, fSub, 0x9CA3AF, colL, yRow2, 3);

        var bbRatio = (bb != null) ? (bb.toFloat() / 100.0f) : 0.0f;
        drawProgressBar(dc, colL - barW / 2, yBar, barW, barH, bbRatio, bbCol);

        var stress = _data.getStressScore();
        var stressCol = 0x9CA3AF;
        var stressValStr = "--";
        if (stress != null) {
            stressValStr = stress.format("%d");
            if (stress <= 25) { stressCol = 0x38BDF8; }
            else if (stress <= 50) { stressCol = 0x34D399; }
            else if (stress <= 75) { stressCol = 0xF59E0B; }
            else { stressCol = 0xFF453A; }
        }
        drawIconAndTextCentered(dc, _icStress, stressValStr, fSub, stressCol, colL, yRow4, 4);

        // --- [중앙] 실시간 심박수 + 24pt 추이 그래프 + VO2 MAX ---
        var hr = _data.getCurrentHeartRate();
        var hrStr = (hr != null) ? hr.format("%d") : "--";
        drawIconAndTextCentered(dc, _icHeart, hrStr, fVal, 0xFFFFFF, colC, yRow1, 4);

        var gW = (_r * 0.45f).toNumber();
        var gH = (_r * 0.132f).toNumber();
        var gX = colC - gW / 2;
        var gY = _cy + (_r * 0.298f).toNumber();
        drawHrSparkline(dc, gX, gY, gW, gH);

        var vo2 = _data.getVo2Max();
        var vo2Str = (vo2 != null) ? ("VO2 " + vo2.format("%d")) : "VO2 --";
        var vo2Col = getVo2Color(vo2);
        dc.setColor(vo2Col, Graphics.COLOR_TRANSPARENT);
        dc.drawText(colC, yRow4, fSub, vo2Str, Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);

        // --- [우측] 걸음 수 + 목표 + 진행 바 + 칼로리 ---
        var stInfo = _data.getStepsInfo();
        var steps = stInfo[:steps] as Number;
        var goal = (_stepGoal > 0) ? _stepGoal : (stInfo[:goal] as Number);
        var stepRatio = (goal > 0) ? (steps.toFloat() / goal.toFloat()) : 0.0f;
        if (stepRatio > 1.0f) { stepRatio = 1.0f; }
        var stepCol = (stepRatio >= 1.0f) ? 0x10B981 : 0xFFFFFF;
        var stepBarCol = (stepRatio >= 1.0f) ? 0x10B981 : _accentColor;

        drawIconAndTextCentered(dc, _icSteps, formatComma(steps), fVal, stepCol, colR, yRow1, 3);

        var goalLabel = "/ " + formatGoalShort(goal);
        dc.setColor(0x9CA3AF, Graphics.COLOR_TRANSPARENT);
        dc.drawText(colR, yRow2, fSub, goalLabel, Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);

        drawProgressBar(dc, colR - barW / 2, yBar, barW, barH, stepRatio, stepBarCol);

        var kcal = _data.getCalories();
        drawIconAndTextCentered(dc, _icFlame, formatComma(kcal), fSub, 0xFB923C, colR, yRow4, 3);
    }

    // ========================================================================
    // 7. 하단 푸터 (아이콘 중심 배치)
    //    1줄: 좌([지구본] 세계 듀얼타임 또는 Off 시 [경로] 오늘 이동거리) · 우([배터리] %)
    //    2줄: [산] 고도(m)   [기압계] 기압   [계단] 층수
    // ========================================================================
    private function drawBottomFooter(dc as Dc) as Void {
        var font = (_fSmall != null) ? _fSmall : Graphics.FONT_XTINY;
        var y1 = _cy + (_r * 0.698f).toNumber();
        var y2 = _cy + (_r * 0.825f).toNumber();

        var bat = _data.getBatteryInfo();
        var pct = bat[:pct] as Number;
        var isCrit = (pct <= 10);
        var batCol = isCrit ? 0xFF453A : ((pct <= 20) ? 0xF59E0B : 0x4ADE80);
        var batStr = pct.format("%d") + "%";

        var leftX = _cx - (_r * 0.315f).toNumber();
        var rightX = _cx + (_r * 0.335f).toNumber();

        if (_dualZone != 0) {
            var dual = _data.getDualTimeDisplay(_dualZone);
            var dualAmpm = dual[:ampm] as String;
            var dualLabel = (dual[:city] as String) + " " + (dual[:time] as String) + ((dualAmpm.length() > 0) ? (" " + dualAmpm) : "");
            drawIconAndTextCentered(dc, _icGlobe, dualLabel, font, 0xE5E7EB, leftX, y1, 4);
        } else {
            var distKm = _data.getDailyDistanceKm();
            var distStr = (distKm < 0.05f) ? "0.0km" : (distKm.format("%.1f") + "km");
            drawIconAndTextCentered(dc, _icDist, distStr, font, 0xE5E7EB, leftX, y1, 4);
        }
        drawBatteryInline(dc, rightX, y1, pct, batStr, font, batCol);

        // 최하단 요약 줄: [산] 고도 · [기압계] 기압 · [계단] 층수 (아이콘 + 숫자만)
        var outdoor = _data.getOutdoorMetrics();
        var alt = outdoor[:alt];
        var press = outdoor[:press];
        var floors = _data.getFloorsClimbed();

        var gap = (_r * 0.052f).toNumber();
        if (gap < 5) { gap = 5; }
        var maxRow2W = (_r * 1.15f).toNumber();

        var altStr = (alt instanceof Number) ? (alt.format("%d") + "m") : "";
        var pressStr = (press instanceof Number) ? press.format("%d") : "";
        var floorStr = (floors instanceof Number) ? floors.format("%d") : "";

        var altW = 0;
        var pressW = 0;
        var floorW = 0;
        var totalW = 0;

        if (altStr.length() > 0) {
            var iw = (_icAlt != null) ? (_icAlt.getWidth() + 3) : 0;
            altW = iw + dc.getTextWidthInPixels(altStr, font);
            totalW = altW;
        }
        if (pressStr.length() > 0) {
            var iw = (_icPress != null) ? (_icPress.getWidth() + 3) : 0;
            var w = iw + dc.getTextWidthInPixels(pressStr, font);
            var addW = (totalW > 0) ? (gap + w) : w;
            if (totalW + addW <= maxRow2W) {
                pressW = w;
                totalW += addW;
            }
        }
        if (floorStr.length() > 0) {
            var iw = (_icStairs != null) ? (_icStairs.getWidth() + 3) : 0;
            var w = iw + dc.getTextWidthInPixels(floorStr, font);
            var addW = (totalW > 0) ? (gap + w) : w;
            if (totalW + addW <= maxRow2W) {
                floorW = w;
                totalW += addW;
            }
        }

        if (totalW > 0) {
            var curX = _cx - totalW / 2;
            if (altW > 0) {
                if (_icAlt != null) {
                    dc.drawBitmap(curX, y2 - _icAlt.getHeight() / 2, _icAlt);
                    curX += _icAlt.getWidth() + 3;
                }
                dc.setColor(0x94A3B8, Graphics.COLOR_TRANSPARENT);
                dc.drawText(curX, y2, font, altStr, Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);
                curX += dc.getTextWidthInPixels(altStr, font) + gap;
            }
            if (pressW > 0) {
                if (_icPress != null) {
                    dc.drawBitmap(curX, y2 - _icPress.getHeight() / 2, _icPress);
                    curX += _icPress.getWidth() + 3;
                }
                dc.setColor(0x94A3B8, Graphics.COLOR_TRANSPARENT);
                dc.drawText(curX, y2, font, pressStr, Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);
                curX += dc.getTextWidthInPixels(pressStr, font) + gap;
            }
            if (floorW > 0) {
                if (_icStairs != null) {
                    dc.drawBitmap(curX, y2 - _icStairs.getHeight() / 2, _icStairs);
                    curX += _icStairs.getWidth() + 3;
                }
                dc.setColor(0x94A3B8, Graphics.COLOR_TRANSPARENT);
                dc.drawText(curX, y2, font, floorStr, Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);
            }
        }
    }

    // ========================================================================
    // 8. AMOLED 번인 방지 AOD (1px 아웃라인 + 8단계 ±3px 픽셀 시프트)
    // ========================================================================
    private function drawAod(dc as Dc, info as Gregorian.Info) as Void {
        var idx = info.min % AOD_OFFSETS.size();
        var off = AOD_OFFSETS[idx] as Array<Number>;
        var ox = off[0];
        var oy = off[1];

        var h = info.hour;
        var ampm = "";
        if (_timeFormat == 1) {
            ampm = (h >= 12) ? "PM" : "AM";
            h = h % 12;
            if (h == 0) { h = 12; }
        }
        var hhStr = h.format("%02d");
        var mmStr = info.min.format("%02d");

        var aodFont = (_fHeroAod != null) ? _fHeroAod : Graphics.FONT_NUMBER_THAI_HOT;
        var subFont = (_fSmall != null) ? _fSmall : Graphics.FONT_XTINY;
        var bat = _data.getBatteryInfo();
        var pct = bat[:pct] as Number;
        var lowBat = (pct <= 15);

        // 중앙 아웃라인 초대형 시·분 (AOD ~55% 감광으로 번인 보호 및 OLED 소비전력 절감)
        var hhW = dc.getTextWidthInPixels(hhStr, aodFont);
        var colW = dc.getTextWidthInPixels(":", aodFont);
        var mmW = dc.getTextWidthInPixels(mmStr, aodFont);
        var ampmW = (ampm.length() > 0) ? (6 + dc.getTextWidthInPixels(ampm, subFont)) : 0;
        var startX = _cx + ox - (hhW + colW + mmW + ampmW) / 2;
        var timeY = _cy - (_r * 0.04f).toNumber() + oy;

        var aodDigitCol = dimColor(_timeColor);
        var aodAccentCol = dimColor(_accentColor);
        dc.setColor(aodDigitCol, Graphics.COLOR_TRANSPARENT);
        dc.drawText(startX, timeY, aodFont, hhStr, Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);
        dc.setColor(aodAccentCol, Graphics.COLOR_TRANSPARENT);
        dc.drawText(startX + hhW, timeY - (_r * 0.02f).toNumber(), aodFont, ":", Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);
        dc.setColor(aodDigitCol, Graphics.COLOR_TRANSPARENT);
        dc.drawText(startX + hhW + colW, timeY, aodFont, mmStr, Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);
        if (ampm.length() > 0) {
            dc.setColor(aodAccentCol, Graphics.COLOR_TRANSPARENT);
            dc.drawText(startX + hhW + colW + mmW + 6, timeY + (_r * 0.06f).toNumber(), subFont, ampm, Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);
        }

        // 저배터리(15% 이하) AOD: 센서 조회 생략, 시·분과 배터리만 최소 표시
        if (lowBat) {
            dc.setColor((pct <= 10) ? 0x991B1B : 0x6B7280, Graphics.COLOR_TRANSPARENT);
            dc.drawText(_cx + ox, _cy + (_r * 0.34f).toNumber() + oy, subFont, pct.format("%d") + "%", Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
            return;
        }

        // 상단 날짜 + 기온
        var wx = _data.getWeatherSummary();
        var topStr = _data.formatDateString(info) + " · " + (wx[:temp] as String);
        dc.setColor(0x525B68, Graphics.COLOR_TRANSPARENT);
        dc.drawText(_cx + ox, _cy - (_r * 0.44f).toNumber() + oy, subFont, topStr, Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);

        // 하단 핵심 1줄 요약 (심박 · 바디배터리 · 걸음수)
        var hr = _data.getCurrentHeartRate();
        var bb = _data.getBodyBattery();
        var st = (_data.getStepsInfo())[:steps] as Number;
        var midStr = "HR " + ((hr != null) ? hr.format("%d") : "--") +
                     " · BB " + ((bb != null) ? bb.format("%d") : "--") +
                     " · " + formatComma(st);
        dc.setColor(0x525B68, Graphics.COLOR_TRANSPARENT);
        dc.drawText(_cx + ox, _cy + (_r * 0.34f).toNumber() + oy, subFont, midStr, Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);

        // 최하단 배터리 + 듀얼타임
        var botStr = pct.format("%d") + "%";
        if (_dualZone != 0) {
            var dual = _data.getDualTimeDisplay(_dualZone);
            botStr = (dual[:city] as String) + " " + (dual[:time] as String) + " · " + botStr;
        }
        dc.setColor(0x3F4754, Graphics.COLOR_TRANSPARENT);
        dc.drawText(_cx + ox, _cy + (_r * 0.50f).toNumber() + oy, subFont, botStr, Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }

    // ========================================================================
    // 헬퍼 메서드
    // ========================================================================
    private function drawIconAndTextCentered(
        dc as Dc,
        icon as WatchUi.BitmapResource?,
        text as String,
        font as Graphics.FontType,
        color as Number,
        cx as Number,
        cy as Number,
        gap as Number
    ) as Void {
        var tw = dc.getTextWidthInPixels(text, font);
        var iw = (icon != null) ? icon.getWidth() : 0;
        var total = (iw > 0) ? (iw + gap + tw) : tw;
        var x = cx - total / 2;
        if (icon != null) {
            dc.drawBitmap(x, cy - icon.getHeight() / 2, icon);
            x += iw + gap;
        }
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, cy, font, text, Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);
    }

    private function drawProgressBar(
        dc as Dc,
        x as Number,
        y as Number,
        w as Number,
        h as Number,
        ratio as Float,
        fillCol as Number
    ) as Void {
        var r = h / 2;
        dc.setColor(0x1F2937, Graphics.COLOR_TRANSPARENT);
        if (dc has :fillRoundedRectangle) {
            dc.fillRoundedRectangle(x, y, w, h, r);
        } else {
            dc.fillRectangle(x, y, w, h);
        }
        var clamped = ratio;
        if (clamped < 0.0f) { clamped = 0.0f; }
        if (clamped > 1.0f) { clamped = 1.0f; }
        var fw = (w.toFloat() * clamped).toNumber();
        if (fw > 0) {
            if (fw < h) { fw = h; }
            dc.setColor(fillCol, Graphics.COLOR_TRANSPARENT);
            if (dc has :fillRoundedRectangle) {
                dc.fillRoundedRectangle(x, y, fw, h, r);
            } else {
                dc.fillRectangle(x, y, fw, h);
            }
        }
    }

    private function drawHrSparkline(dc as Dc, gx as Number, gy as Number, gw as Number, gh as Number) as Void {
        var pts = _data.getHeartRateHistoryPoints(24);
        var n = pts.size();
        if (n < 2) {
            dc.setColor(0x2A3240, Graphics.COLOR_TRANSPARENT);
            dc.drawLine(gx, gy + gh / 2, gx + gw, gy + gh / 2);
            return;
        }

        // 심박 이력 버전(3분 주기) 또는 좌표 영역 변경 시에만 좌표 재계산
        if (_cachedHrVer != _data.hrHistoryVersion || _cachedHrX.size() != n ||
            _cachedHrGX != gx || _cachedHrGY != gy || _cachedHrGW != gw || _cachedHrGH != gh) {
            var minV = 999;
            var maxV = 0;
            for (var i = 0; i < n; i++) {
                var v = pts[i];
                if (v < minV) { minV = v; }
                if (v > maxV) { maxV = v; }
            }
            if (maxV - minV < 12) {
                minV -= 6;
                maxV += 6;
            }
            var span = (maxV - minV).toFloat();
            var xs = new Array<Number>[n];
            var ys = new Array<Number>[n];
            for (var i = 0; i < n; i++) {
                xs[i] = gx + ((gw * i) / (n - 1));
                ys[i] = gy + gh - (((pts[i] - minV).toFloat() / span) * gh.toFloat()).toNumber();
            }
            _cachedHrX = xs;
            _cachedHrY = ys;
            _cachedHrVer = _data.hrHistoryVersion;
            _cachedHrGX = gx;
            _cachedHrGY = gy;
            _cachedHrGW = gw;
            _cachedHrGH = gh;
        }

        var xs = _cachedHrX;
        var ys = _cachedHrY;
        var recentIdx = (n * 3) / 4;
        dc.setPenWidth(2);
        for (var i = 1; i < n; i++) {
            dc.setColor((i >= recentIdx) ? 0xFF453A : 0x6B7280, Graphics.COLOR_TRANSPARENT);
            dc.drawLine(xs[i - 1], ys[i - 1], xs[i], ys[i]);
        }
        dc.setPenWidth(1);
    }

    private function drawSunArrow(dc as Dc, cx as Number, cy as Number, sz as Number, isUp as Boolean, col as Number) as Void {
        var halfH = sz / 2;
        var head = sz / 3;
        if (head < 2) { head = 2; }
        dc.setColor(col, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(2);
        dc.drawLine(cx, cy - halfH, cx, cy + halfH);
        if (isUp) {
            dc.drawLine(cx, cy - halfH, cx - head, cy - halfH + head);
            dc.drawLine(cx, cy - halfH, cx + head, cy - halfH + head);
        } else {
            dc.drawLine(cx, cy + halfH, cx - head, cy + halfH - head);
            dc.drawLine(cx, cy + halfH, cx + head, cy + halfH - head);
        }
        dc.setPenWidth(1);
    }

    private function drawBatteryInline(
        dc as Dc,
        cx as Number,
        cy as Number,
        pct as Number,
        text as String,
        font as Graphics.FontType,
        col as Number
    ) as Void {
        var bw = (_r * 0.088f).toNumber();
        var bh = (_r * 0.046f).toNumber();
        if (bw < 14) { bw = 14; }
        if (bh < 8)  { bh = 8; }
        var tipW = 2;
        var gap = 5;
        var tw = dc.getTextWidthInPixels(text, font);
        var total = bw + tipW + gap + tw;
        var x = cx - total / 2;
        var y = cy - bh / 2;

        dc.setColor(col, Graphics.COLOR_TRANSPARENT);
        dc.drawRectangle(x, y, bw, bh);
        dc.fillRectangle(x + bw, y + bh / 4, tipW, bh / 2);

        var innerW = bw - 4;
        var fillW = (innerW * pct) / 100;
        if (fillW > 0) {
            dc.fillRectangle(x + 2, y + 2, fillW, bh - 4);
        }

        dc.drawText(x + bw + tipW + gap, cy, font, text, Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);
    }

    private function getWeatherBitmap(sym as Symbol) as WatchUi.BitmapResource? {
        if (sym == :sun)   { return _wxSun; }
        if (sym == :cloud) { return _wxCloud; }
        if (sym == :rain)  { return _wxRain; }
        if (sym == :snow)  { return _wxSnow; }
        return _wxPartly;
    }

    private function getVo2Color(vo2 as Number?) as Number {
        if (vo2 == null) { return 0x9CA3AF; }
        if (vo2 >= 56) { return 0xA78BFA; } // Superior Purple
        if (vo2 >= 49) { return 0x38BDF8; } // Excellent Blue
        if (vo2 >= 42) { return 0x34D399; } // Good Green
        if (vo2 >= 36) { return 0xFB923C; } // Fair Orange
        return 0xFF453A;                    // Poor Red
    }

    private function formatComma(n as Number) as String {
        if (n < 1000) {
            return n.format("%d");
        }
        var thou = n / 1000;
        var rem = n % 1000;
        return thou.format("%d") + "," + rem.format("%03d");
    }

    private function formatGoalShort(goal as Number) as String {
        if (goal >= 1000 && (goal % 1000) == 0) {
            return (goal / 1000).format("%d") + "k";
        }
        return formatComma(goal);
    }
}
