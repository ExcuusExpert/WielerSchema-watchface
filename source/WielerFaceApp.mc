import Toybox.Application;
import Toybox.Background;
import Toybox.Lang;
import Toybox.System;
import Toybox.Time;
import Toybox.WatchUi;

(:background)
class WielerFaceApp extends Application.AppBase {
    function initialize() {
        AppBase.initialize();
    }

    function getInitialView() {
        schedule();
        return [new WielerFaceView()];
    }

    (:background)
    function getServiceDelegate() {
        return [new WielerBackground()];
    }

    // Instelling aangepast in Garmin Connect: meteen opnieuw tekenen
    function onSettingsChanged() {
        WatchUi.requestUpdate();
    }

    // Antwoord van de achtergrondtaak: opslaan en het scherm verversen
    function onBackgroundData(data) {
        if (data != null && data instanceof Dictionary) {
            var kind = data["kind"];
            if (kind.equals("pair")) {
                Application.Storage.setValue("token", data["token"]);
                Application.Storage.setValue("code", data["code"]);
                Application.Storage.setValue("state", "pair");
            } else if (kind.equals("pending")) {
                Application.Storage.setValue("state", "pair");
            } else if (kind.equals("unlinked")) {
                Application.Storage.clearValues();
            } else if (kind.equals("wk")) {
                keep("today", data["today"]);
                keep("tomorrow", data["tomorrow"]);
                Application.Storage.setValue("key", data["key"]);
                Application.Storage.setValue("state", "ok");
            }
        }
        schedule();
        WatchUi.requestUpdate();
    }

    hidden function keep(key, value) {
        if (value == null) {
            Application.Storage.deleteValue(key);
        } else {
            Application.Storage.setValue(key, value);
        }
    }

    // Tot er data is elke 5 minuten (het minimum), daarna elk kwartier: het schema verandert niet vaak
    hidden function schedule() {
        var ready = Application.Storage.getValue("state") != null && Application.Storage.getValue("state").equals("ok");
        Background.registerForTemporalEvent(new Time.Duration(ready ? 15 * 60 : 5 * 60));
    }
}
