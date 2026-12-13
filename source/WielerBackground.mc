import Toybox.Application;
import Toybox.Background;
import Toybox.Communications;
import Toybox.Lang;
import Toybox.System;
import Toybox.Time;
import Toybox.Time.Gregorian;

// Draait op de achtergrond (via je telefoon) en gebruikt dezelfde API als de WielerSchema-widget.
(:background)
class WielerBackground extends System.ServiceDelegate {
    function initialize() {
        ServiceDelegate.initialize();
    }

    function onTemporalEvent() {
        if (!System.getDeviceSettings().phoneConnected) {
            Background.exit(null);
            return;
        }
        var token = Application.Storage.getValue("token");
        if (token == null) {
            post("pair/start", {}, {}, method(:onPair));
        } else {
            post("sync", { "rides" => [] }, { "Authorization" => "Bearer " + token }, method(:onSync));
        }
    }

    hidden function post(path, body, headers, callback) {
        headers.put("Content-Type", Communications.REQUEST_CONTENT_TYPE_JSON);
        Communications.makeWebRequest("https://wielerschema.me/api/garmin/" + path, body, {
            :method => Communications.HTTP_REQUEST_METHOD_POST,
            :headers => headers,
            :responseType => Communications.HTTP_RESPONSE_CONTENT_TYPE_JSON
        }, callback);
    }

    function onPair(code, data) {
        if (code == 200 && data != null) {
            Background.exit({ "kind" => "pair", "token" => data["token"], "code" => data["code"] });
        } else {
            Background.exit(null);
        }
    }

    function onSync(code, data) {
        if (code == 401) {
            Background.exit({ "kind" => "unlinked" });
        } else if (code != 200 || data == null) {
            Background.exit(null);
        } else if (!data["linked"]) {
            Background.exit({ "kind" => "pending" });
        } else {
            var info = Gregorian.info(Time.now(), Time.FORMAT_SHORT);
            Background.exit({
                "kind" => "wk",
                "key" => info.year * 10000 + info.month * 100 + info.day,
                "today" => slim(data["workout"]),
                "tomorrow" => slim(data["tomorrow"])
            });
        }
    }

    // Alleen wat de wijzerplaat nodig heeft (houdt het geheugen van de achtergrondtaak klein)
    hidden function slim(w) {
        if (w == null) {
            return null;
        }
        return { "t" => w["title"], "m" => w["minutes"], "z" => w["zone"], "b" => w["blocks"] };
    }
}
