import Toybox.Lang;
import Toybox.WatchUi;

class OmniDigitalDelegate extends WatchUi.WatchFaceDelegate {

    private var _view as OmniDigitalView;

    function initialize(view as OmniDigitalView) {
        WatchFaceDelegate.initialize();
        _view = view;
    }

    // 화면 길게 누르기(Touch & Hold):
    // - 상단 날씨 영역: 가민 날씨 상세 위젯
    // - 하단 좌측 컬럼: 바디 배터리 상세 위젯
    // - 하단 중앙 컬럼: 심박수 상세 위젯
    // - 하단 우측 컬럼: 걸음 수 상세 위젯
    function onPress(clickEvent as WatchUi.ClickEvent) as Boolean {
        var coords = clickEvent.getCoordinates();
        if (coords.size() >= 2) {
            return _view.handlePress(coords[0], coords[1]);
        }
        return false;
    }
}
