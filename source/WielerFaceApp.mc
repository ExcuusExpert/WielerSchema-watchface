import Toybox.Application;
import Toybox.WatchUi;

// Deze wijzerplaat werkt zonder verbinding: tijd, datum, batterij en je eigen metrics komen van het horloge zelf.
class WielerFaceApp extends Application.AppBase {
    function initialize() {
        AppBase.initialize();
    }

    function getInitialView() {
        return [new WielerFaceView()];
    }

    // Instelling aangepast in Garmin Connect: meteen opnieuw tekenen
    function onSettingsChanged() {
        WatchUi.requestUpdate();
    }
}
