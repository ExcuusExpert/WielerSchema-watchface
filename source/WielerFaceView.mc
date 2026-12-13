import Toybox.Activity;
import Toybox.ActivityMonitor;
import Toybox.Application;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.SensorHistory;
import Toybox.System;
import Toybox.Time;
import Toybox.Time.Gregorian;
import Toybox.WatchUi;

// WielerSchema watch face
// Rond: de training van vandaag loopt als staafdiagram om de rand (hoogte = zone, breedte = duur).
// Vierkant: hetzelfde profiel als staafjes onderaan.
class WielerFaceView extends WatchUi.WatchFace {
    hidden var _sleep = false;
    hidden var _round = true;
    hidden var _logo = null;

    function initialize() {
        WatchFace.initialize();
    }

    function onLayout(dc) {
        _round = System.getDeviceSettings().screenShape == System.SCREEN_SHAPE_ROUND;
        if (dc.getWidth() <= 260) {
            _logo = WatchUi.loadResource(Rez.Drawables.LogoS);
        } else if (dc.getWidth() <= 390) {
            _logo = WatchUi.loadResource(Rez.Drawables.LogoM);
        } else {
            _logo = WatchUi.loadResource(Rez.Drawables.LogoL);
        }
    }

    function onEnterSleep() {
        _sleep = true;
        WatchUi.requestUpdate();
    }

    function onExitSleep() {
        _sleep = false;
        WatchUi.requestUpdate();
    }

    hidden function zoneColor(z) {
        var palette = [0x4A4F4C, 0x7FB3D5, 0x3FB06B, 0xF4C430, 0xF08A24, 0xE5433A, 0xB3265F, 0x8E44AD];
        if (z < 0 || z > 7) { z = 0; }
        return palette[z];
    }

    hidden function burnIn() {
        var s = System.getDeviceSettings();
        return (s has :requiresBurnInProtection) && s.requiresBurnInProtection;
    }

    hidden function deg(x) {
        return ((x.toNumber() % 360) + 360) % 360;
    }

    hidden function fit(dc, s, font, maxW) {
        var cut = false;
        while (s.length() > 3 && dc.getTextWidthInPixels(s, font) > maxW) {
            s = s.substring(0, s.length() - 2);
            cut = true;
        }
        return cut ? s + ".." : s;
    }

    function onUpdate(dc) {
        var w = dc.getWidth();
        var h = dc.getHeight();
        var cx = w / 2;
        var small = h < 360;
        var dim = _sleep && burnIn();

        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_BLACK);
        dc.clear();
        if (dc has :setAntiAlias) { dc.setAntiAlias(true); }

        var now = Time.now();
        var info = Gregorian.info(now, Time.FORMAT_SHORT);
        var todayKey = info.year * 10000 + info.month * 100 + info.day;
        var state = Application.Storage.getValue("state");
        var key = Application.Storage.getValue("key");
        var fresh = state != null && state.equals("ok") && key != null && key == todayKey;
        var workout as Dictionary or Null = fresh ? (Application.Storage.getValue("today") as Dictionary or Null) : null;
        // Rand / profiel
        if (workout != null) {
            drawProfile(dc, w, h, workout["b"], dim);
        } else {
            drawRest(dc, w, h);
        }

        drawTime(dc, cx, h, small, dim);

        if (dim) { return; }

        // Indeling (als fractie van de schermhoogte): ronde en vierkante schermen
        var yLogo = _round ? 0.075 : 0.02;
        var yDate = _round ? 0.21 : 0.17;
        var yMet = _round ? 0.625 : 0.565;
        var yTitle = _round ? 0.70 : 0.635;
        var yDet = _round ? 0.77 : 0.70;
        var ySlogan = _round ? 0.875 : 0.785;
        var c = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;
        var titleFont = small ? Graphics.FONT_TINY : Graphics.FONT_SMALL;
        var maxW = (w * 0.64).toNumber();

        // Logo
        if (_logo != null) {
            dc.drawBitmap(cx - _logo.getWidth() / 2, (h * yLogo).toNumber(), _logo);
        }

        // Datum
        var days = ["ZO", "MA", "DI", "WO", "DO", "VR", "ZA"];
        var months = ["JAN", "FEB", "MRT", "APR", "MEI", "JUN", "JUL", "AUG", "SEP", "OKT", "NOV", "DEC"];
        dc.setColor(0x9AA59E, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, (h * yDate).toNumber(), Graphics.FONT_XTINY,
            days[info.day_of_week - 1] + " " + info.day + " " + months[info.month - 1], c);

        // Twee metrics, in te stellen in Garmin Connect
        var dx = (w * 0.19).toNumber();
        drawMetric(dc, cx - dx, (h * yMet).toNumber(), setting("Metric1", 0), small);
        drawMetric(dc, cx + dx, (h * yMet).toNumber(), setting("Metric2", 1), small);

        // Trainingsinfo
        var y1 = (h * yTitle).toNumber();
        var y2 = (h * yDet).toNumber();
        if (state == null || state.equals("pair")) {
            var code = Application.Storage.getValue("code");
            dc.setColor(0x9AA59E, Graphics.COLOR_TRANSPARENT);
            dc.drawText(cx, y1, Graphics.FONT_XTINY, "wielerschema.me/garmin", c);
            dc.setColor(0xF4C430, Graphics.COLOR_TRANSPARENT);
            dc.drawText(cx, y2, titleFont, code == null ? "..." : code, c);
        } else if (!fresh) {
            dc.setColor(0x9AA59E, Graphics.COLOR_TRANSPARENT);
            dc.drawText(cx, y1, Graphics.FONT_XTINY, "Synchroniseren...", c);
        } else if (workout != null) {
            dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
            dc.drawText(cx, y1, titleFont, fit(dc, workout["t"], titleFont, maxW), c);
            dc.setColor(0xF4C430, Graphics.COLOR_TRANSPARENT);
            dc.drawText(cx, y2, Graphics.FONT_XTINY, workout["m"] + " MIN · " + workout["z"], c);
        } else {
            dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
            dc.drawText(cx, y1, titleFont, "Rustdag", c);
            dc.setColor(0x3FB06B, Graphics.COLOR_TRANSPARENT);
            dc.drawText(cx, y2, Graphics.FONT_XTINY, "BENEN OMHOOG", c);
        }

        // Slogan
        dc.setColor(0x587D3E, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, (h * ySlogan).toNumber(), Graphics.FONT_XTINY, "TRAIN MET EEN PLAN", c);
    }

    hidden function setting(id, fallback) {
        var v = Application.Properties.getValue(id);
        return v == null ? fallback : v;
    }

    // 0 hartslag, 1 body battery, 2 stappen, 3 batterij, 4 stress, 5 calorieën, 6 afstand, 7 niets
    hidden function drawMetric(dc, x, y, id, small) {
        if (id == 7) { return; }
        var value = null;
        var color = Graphics.COLOR_WHITE;
        if (id == 0) {
            color = 0xE5433A; value = heartRate();
        } else if (id == 1) {
            color = 0x5DADE2; value = history(0);
        } else if (id == 2) {
            color = 0x3FB06B; value = ActivityMonitor.getInfo().steps;
        } else if (id == 3) {
            value = System.getSystemStats().battery.toNumber();
            color = value < 15 ? 0xE5433A : 0x3FB06B;
        } else if (id == 4) {
            color = 0xF08A24; value = history(1);
        } else if (id == 5) {
            color = 0xF08A24; value = ActivityMonitor.getInfo().calories;
        } else {
            color = 0x3FB06B;
            var d = ActivityMonitor.getInfo().distance;
            value = d == null ? null : (d / 100000.0).format("%.1f");
        }
        var text = value == null ? "--" : value.toString();
        var vf = small ? Graphics.FONT_TINY : Graphics.FONT_SMALL;
        var size = (dc.getWidth() * 0.052).toNumber();
        var gap = size / 3 + 2;
        var wv = dc.getTextWidthInPixels(text, vf);
        var x0 = x - (size + gap + wv) / 2;
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        drawIcon(dc, id, x0 + size / 2, y, size);
        dc.drawText(x0 + size + gap, y, vf, text, Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);
    }

    // Punt relatief aan het midden (cx, cy); fx en fy zijn fracties van de icoongrootte s
    hidden function pt(cx, cy, s, fx, fy) {
        return [cx + (s * fx).toNumber(), cy + (s * fy).toNumber()];
    }

    hidden function dot(dc, cx, cy, s, fx, fy, fr) {
        var r = (s * fr).toNumber();
        dc.fillCircle(cx + (s * fx).toNumber(), cy + (s * fy).toNumber(), r < 1 ? 1 : r);
    }

    // Kleine vectoricoontjes in de huidige kleur, midden op (cx, cy), ongeveer s pixels hoog
    hidden function drawIcon(dc, id, cx, cy, s) {
        if (id == 0) {
            // hart
            dot(dc, cx, cy, s, -0.22, -0.14, 0.27);
            dot(dc, cx, cy, s, 0.22, -0.14, 0.27);
            dc.fillPolygon([pt(cx, cy, s, -0.48, -0.04), pt(cx, cy, s, 0.48, -0.04), pt(cx, cy, s, 0.0, 0.5)]);
        } else if (id == 1) {
            // bliksem (energie)
            dc.fillPolygon([pt(cx, cy, s, 0.12, -0.5), pt(cx, cy, s, -0.32, 0.1), pt(cx, cy, s, -0.02, 0.1),
                pt(cx, cy, s, -0.14, 0.5), pt(cx, cy, s, 0.32, -0.12), pt(cx, cy, s, 0.02, -0.12)]);
        } else if (id == 2) {
            // twee voetafdrukken
            dot(dc, cx, cy, s, -0.2, 0.14, 0.2);
            dot(dc, cx, cy, s, -0.2, -0.22, 0.14);
            dot(dc, cx, cy, s, 0.2, -0.04, 0.2);
            dot(dc, cx, cy, s, 0.2, -0.4, 0.14);
        } else if (id == 3) {
            // batterij
            var bw = (s * 0.8).toNumber();
            var bh = (s * 0.46).toNumber();
            var bx = cx - bw / 2 - 1;
            dc.setPenWidth(2);
            dc.drawRoundedRectangle(bx, cy - bh / 2, bw, bh, 2);
            dc.setPenWidth(1);
            dc.fillRectangle(bx + 3, cy - bh / 2 + 3, bw - 6, bh - 6);
            var nub = (s * 0.2).toNumber() + 1;
            dc.fillRectangle(bx + bw + 1, cy - nub / 2, 2, nub);
        } else if (id == 4) {
            // zigzag (spanning)
            var p1 = pt(cx, cy, s, -0.5, 0.0);
            var p2 = pt(cx, cy, s, -0.25, -0.4);
            var p3 = pt(cx, cy, s, 0.0, 0.4);
            var p4 = pt(cx, cy, s, 0.25, -0.4);
            var p5 = pt(cx, cy, s, 0.5, 0.0);
            dc.setPenWidth(3);
            dc.drawLine(p1[0], p1[1], p2[0], p2[1]);
            dc.drawLine(p2[0], p2[1], p3[0], p3[1]);
            dc.drawLine(p3[0], p3[1], p4[0], p4[1]);
            dc.drawLine(p4[0], p4[1], p5[0], p5[1]);
            dc.setPenWidth(1);
        } else if (id == 5) {
            // vlam
            dot(dc, cx, cy, s, 0.0, 0.18, 0.3);
            dc.fillPolygon([pt(cx, cy, s, -0.28, 0.08), pt(cx, cy, s, 0.28, 0.08), pt(cx, cy, s, 0.06, -0.52)]);
        } else {
            // locatiepin
            dot(dc, cx, cy, s, 0.0, -0.14, 0.3);
            dc.fillPolygon([pt(cx, cy, s, -0.26, -0.02), pt(cx, cy, s, 0.26, -0.02), pt(cx, cy, s, 0.0, 0.52)]);
            dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
            dot(dc, cx, cy, s, 0.0, -0.14, 0.11);
        }
    }

    hidden function heartRate() {
        var hr = Activity.getActivityInfo().currentHeartRate;
        if (hr != null) { return hr; }
        var it = ActivityMonitor.getHeartRateHistory(1, true);
        var sample = it.next();
        if (sample != null && sample.heartRate != ActivityMonitor.INVALID_HR_SAMPLE) {
            return sample.heartRate;
        }
        return null;
    }

    // kind 0 = Body Battery, 1 = stress; laatste meting, of null als het horloge dit niet kent
    hidden function history(kind) {
        if (!(Toybox has :SensorHistory)) { return null; }
        var it = null;
        if (kind == 0 && SensorHistory has :getBodyBatteryHistory) {
            it = SensorHistory.getBodyBatteryHistory({ :period => 1, :order => SensorHistory.ORDER_NEWEST_FIRST });
        } else if (kind == 1 && SensorHistory has :getStressHistory) {
            it = SensorHistory.getStressHistory({ :period => 1, :order => SensorHistory.ORDER_NEWEST_FIRST });
        }
        if (it == null) { return null; }
        var sample = it.next();
        if (sample == null || sample.data == null) { return null; }
        return sample.data.toNumber();
    }

    // Uren wit, minuten in WielerSchema-geel
    hidden function drawTime(dc, cx, h, small, dim) {
        var t = System.getClockTime();
        var hour = t.hour;
        var is24 = System.getDeviceSettings().is24Hour;
        if (!is24) {
            hour = hour % 12;
            if (hour == 0) { hour = 12; }
        }
        var hs = is24 ? hour.format("%02d") : hour.format("%d");
        var ms = t.min.format("%02d");
        var font = small ? Graphics.FONT_NUMBER_MILD : Graphics.FONT_NUMBER_HOT;
        var wh = dc.getTextWidthInPixels(hs, font);
        var wc = dc.getTextWidthInPixels(":", font);
        var wm = dc.getTextWidthInPixels(ms, font);
        var x = cx - (wh + wc + wm) / 2;
        var y = (h * (_round ? 0.43 : 0.37)).toNumber();
        var j = Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER;
        dc.setColor(dim ? 0xB0B0B0 : Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, y, font, hs, j);
        dc.setColor(dim ? 0x606060 : 0x4A5A4F, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x + wh, y, font, ":", j);
        dc.setColor(dim ? 0x9A8530 : 0xF4C430, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x + wh + wc, y, font, ms, j);
    }

    // blokken: [{ "m" => minuten, "z" => zone 0-7 }]
    hidden function drawProfile(dc, w, h, blocks, thin) {
        if (blocks == null || blocks.size() == 0) { return; }
        var total = 0.0;
        for (var i = 0; i < blocks.size(); i++) {
            total += blocks[i]["m"].toFloat();
        }
        if (total <= 0) { return; }

        if (_round) {
            var cx = w / 2;
            var cy = h / 2;
            var edge = w / 2 - 2;
            var topGap = 5.0;
            var usable = 360.0 - topGap;
            var a = topGap / 2;
            for (var i = 0; i < blocks.size(); i++) {
                var span = usable * blocks[i]["m"].toFloat() / total;
                var z = blocks[i]["z"].toNumber();
                var pen = thin ? 3 : (w * (0.012 + 0.0048 * z)).toNumber();
                var s = a + 0.6;
                var e = a + span - 0.6;
                if (e - s >= 1.0) {
                    dc.setPenWidth(pen);
                    dc.setColor(zoneColor(z), Graphics.COLOR_TRANSPARENT);
                    dc.drawArc(cx, cy, edge - pen / 2, Graphics.ARC_CLOCKWISE, deg(90 - s), deg(90 - e));
                }
                a += span;
            }
            dc.setPenWidth(1);
        } else {
            var x0 = (w * 0.08).toNumber();
            var width = w - 2 * x0;
            var base = (h * 0.96).toNumber();
            var maxH = (h * 0.09).toNumber();
            var xf = x0.toFloat();
            for (var i = 0; i < blocks.size(); i++) {
                var bw = width * blocks[i]["m"].toFloat() / total;
                var z = blocks[i]["z"].toNumber();
                var bh = thin ? 3 : (3 + (maxH - 3) * z / 7.0).toNumber();
                dc.setColor(zoneColor(z), Graphics.COLOR_TRANSPARENT);
                dc.fillRectangle(xf.toNumber(), base - bh, (bw - 2).toNumber() < 1 ? 1 : (bw - 2).toNumber(), bh);
                xf += bw;
            }
        }
    }

    // Geen training (of nog geen data): een dun groen randje
    hidden function drawRest(dc, w, h) {
        dc.setColor(0x2C6A3A, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(3);
        if (_round) {
            dc.drawCircle(w / 2, h / 2, w / 2 - 4);
        } else {
            dc.drawLine((w * 0.08).toNumber(), (h * 0.96).toNumber(), (w * 0.92).toNumber(), (h * 0.96).toNumber());
        }
        dc.setPenWidth(1);
    }
}
