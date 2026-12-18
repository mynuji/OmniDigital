import Toybox.Application;
import Toybox.Application.Properties;
import Toybox.Lang;
import Toybox.WatchUi;

class OmniDigitalApp extends Application.AppBase {

    private static const DEV_NAME    = "myjunu@naver.com";
    private static const APP_VERSION = "1.0.0";
    private static const DEV_WEBSITE = "https://github.com/mynuji/OmniDigital";

    private var _view as OmniDigitalView?;

    function initialize() {
        AppBase.initialize();
    }

    function onStart(state as Dictionary?) as Void {
        syncAboutProperties();
    }

    function onStop(state as Dictionary?) as Void {
        if (_view != null) {
            _view.shutdown();
        }
    }

    function getInitialView() as [Views] or [Views, InputDelegates] {
        var view = new OmniDigitalView();
        _view = view;
        return [ view, new OmniDigitalDelegate(view) ];
    }

    function onSettingsChanged() as Void {
        syncAboutProperties();
        if (_view != null) {
            _view.reloadSettings();
        }
        WatchUi.requestUpdate();
    }

    function getSettingsView() as [Views] or [Views, InputDelegates] or Null {
        return [ new SettingsMenu(), new SettingsMenuDelegate() ];
    }

    private function syncAboutProperties() as Void {
        syncStringProp("DevName", DEV_NAME);
        syncStringProp("AppVersion", APP_VERSION);
        syncStringProp("DevWebsite", DEV_WEBSITE);
    }

    private function syncStringProp(key as String, expected as String) as Void {
        try {
            var cur = Properties.getValue(key);
            if (!(cur instanceof String) || !cur.equals(expected)) {
                Properties.setValue(key, expected);
            }
        } catch (ex) {
        }
    }
}
