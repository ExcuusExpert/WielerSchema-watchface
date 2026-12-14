import Toybox.Activity;
import Toybox.ActivityMonitor;
import Toybox.Application;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.SensorHistory;
import Toybox.System;
import Toybox.Time;
import Toybox.Time.Gregorian;
import Toybox.WatchUi;

// WielerSchema watch face, stijl "ketting": een fietsketting rond de rand en grote, schuine neon-cijfers met een verloop van geel naar groen.
// Er zit niets van het schema van vandaag in: dat doet de widget. Alleen tijd, datum, twee eigen metrics
// (in te stellen in Garmin Connect), het logo en de slogan.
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

    hidden function burnIn() {
        var s = System.getDeviceSettings();
        return (s has :requiresBurnInProtection) && s.requiresBurnInProtection;
    }

    hidden function deg(x) {
        return ((x.toNumber() % 360) + 360) % 360;
    }

    function onUpdate(dc) {
        var w = dc.getWidth();
        var h = dc.getHeight();
        var cx = w / 2;
        var small = h < 360;
        var burn = _sleep && burnIn();

        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_BLACK);
        dc.clear();
        if (dc has :setAntiAlias) { dc.setAntiAlias(true); }

        var ht = (h * 0.27).toNumber();

        // Slaapstand met inbrandbescherming: alleen de contouren van de cijfers
        if (burn) {
            drawTime(dc, cx, h / 2 - ht / 2, ht, true);
            return;
        }

        var info = Gregorian.info(Time.now(), Time.FORMAT_SHORT);
        var fXt = Graphics.FONT_XTINY;
        var fMet = small ? Graphics.FONT_TINY : Graphics.FONT_SMALL;

        if (_round) { drawChain(dc, w, h); }

        // Vaste indeling op basis van de echte tekstgrootte: logo, datum, cijfers, twee metrics, slogan
        var hLogo = _logo == null ? 0 : _logo.getHeight();
        var hDate = dc.getFontHeight(fXt);
        var hMet = dc.getFontHeight(fMet);
        var hSlog = dc.getFontHeight(fXt);
        var sum = hLogo + hDate + ht + hMet + hSlog;
        var top = (h * (_round ? 0.115 : 0.06)).toNumber();
        var avail = (h * (_round ? 0.77 : 0.88)).toNumber();
        var gap = (avail - sum) / 4;
        var maxGap = (h * 0.035).toNumber();
        if (gap > maxGap) { gap = maxGap; }
        if (gap < 2) { gap = 2; }
        var y = top + (avail - (sum + gap * 4)) / 2;
        var c = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;

        if (_logo != null) {
            dc.drawBitmap(cx - _logo.getWidth() / 2, y, _logo);
        }
        y += hLogo + gap;

        // Datum
        var days = ["ZO", "MA", "DI", "WO", "DO", "VR", "ZA"];
        var months = ["JAN", "FEB", "MRT", "APR", "MEI", "JUN", "JUL", "AUG", "SEP", "OKT", "NOV", "DEC"];
        dc.setColor(0x9AA59E, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, y + hDate / 2, fXt, days[info.day_of_week - 1] + " " + info.day + " " + months[info.month - 1], c);
        y += hDate + gap;

        // De cijfers
        drawTime(dc, cx, y, ht, false);
        y += ht + gap;

        // Twee metrics, in te stellen in Garmin Connect
        var dx = (w * 0.17).toNumber();
        drawMetric(dc, cx - dx, y + hMet / 2, setting("Metric1", 0), small);
        drawMetric(dc, cx + dx, y + hMet / 2, setting("Metric2", 1), small);
        y += hMet + gap;

        // Slogan
        dc.setColor(0x587D3E, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, y + hSlog / 2, fXt, "TRAIN MET EEN PLAN", c);
    }

    // Een doorlopende fietsketting rond de rand: 32 pennen, tussen elk paar een schakel.
    // Lichte buitenschakels en donkere binnenschakels grijpen in elkaar; op elke pen zit een gaatje.
    hidden function drawChain(dc, w, h) {
        var n = 32;
        var cx = w / 2;
        var cy = h / 2;
        var r = w * 0.469;
        var ro = w * 0.023;
        var ri = w * 0.018;
        var edge = w * 0.004;
        if (edge < 1.0) { edge = 1.0; }
        var px = new [n];
        var py = new [n];
        for (var i = 0; i < n; i++) {
            var a = 2.0 * Math.PI * i / n - Math.PI / 2.0;
            px[i] = cx + r * Math.cos(a);
            py[i] = cy + r * Math.sin(a);
        }
        // eerst de donkere binnenschakels, daarna de lichte buitenschakels eroverheen
        for (var i = 1; i < n; i += 2) {
            var k = (i + 1) % n;
            stadium(dc, px[i], py[i], px[k], py[k], ri + edge, Graphics.COLOR_BLACK);
            stadium(dc, px[i], py[i], px[k], py[k], ri, 0x2C6A3A);
        }
        for (var i = 0; i < n; i += 2) {
            var k = (i + 1) % n;
            stadium(dc, px[i], py[i], px[k], py[k], ro + edge, Graphics.COLOR_BLACK);
            stadium(dc, px[i], py[i], px[k], py[k], ro, 0x82B570);
        }
        var hole = (w * 0.0087).toNumber();
        if (hole < 2) { hole = 2; }
        for (var i = 0; i < n; i++) {
            dc.setColor(0x1E3D26, Graphics.COLOR_TRANSPARENT);
            dc.fillCircle(px[i].toNumber(), py[i].toNumber(), hole + 1);
            dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
            dc.fillCircle(px[i].toNumber(), py[i].toNumber(), hole);
        }
    }

    // Een afgeronde schakel tussen twee punten: een rechthoek met een cirkel op elk uiteinde
    hidden function stadium(dc, x1, y1, x2, y2, rho, color) {
        var dx = x2 - x1;
        var dy = y2 - y1;
        var len = Math.sqrt(dx * dx + dy * dy);
        var nx = -dy / len * rho;
        var ny = dx / len * rho;
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.fillPolygon([
            [(x1 + nx).toNumber(), (y1 + ny).toNumber()],
            [(x2 + nx).toNumber(), (y2 + ny).toNumber()],
            [(x2 - nx).toNumber(), (y2 - ny).toNumber()],
            [(x1 - nx).toNumber(), (y1 - ny).toNumber()]
        ]);
        var rr = rho.toNumber();
        dc.fillCircle(x1.toNumber(), y1.toNumber(), rr);
        dc.fillCircle(x2.toNumber(), y2.toNumber(), rr);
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

    // Tijd als vier grote cijfers met een dubbele punt ertussen, midden op cx, bovenkant op yTop
    hidden function drawTime(dc, cx, yTop, ht, burn) {
        var t = System.getClockTime();
        var hour = t.hour;
        var is24 = System.getDeviceSettings().is24Hour;
        if (!is24) {
            hour = hour % 12;
            if (hour == 0) { hour = 12; }
        }
        var showTens = is24 || hour >= 10;
        var cell = (ht * 0.6).toNumber();
        var colonW = (ht * 0.2).toNumber();
        var total = cell * (showTens ? 4 : 3) + colonW;
        var x = cx - total / 2;
        if (showTens) {
            drawDigit(dc, hour / 10, x, yTop, ht, burn);
            x += cell;
        }
        drawDigit(dc, hour % 10, x, yTop, ht, burn);
        x += cell;
        if (!burn) {
            var r = (ht * 0.04).toNumber();
            var slant = 0.13;
            var y1 = (ht * 0.34).toNumber();
            var y2 = (ht * 0.68).toNumber();
            dc.setColor(0xF4C430, Graphics.COLOR_TRANSPARENT);
            dc.fillCircle(x + colonW / 2 + (slant * (ht - y1)).toNumber(), yTop + y1, r);
            dc.setColor(0x3FB06B, Graphics.COLOR_TRANSPARENT);
            dc.fillCircle(x + colonW / 2 + (slant * (ht - y2)).toNumber(), yTop + y2, r);
        }
        x += colonW;
        drawDigit(dc, t.min / 10, x, yTop, ht, burn);
        x += cell;
        drawDigit(dc, t.min % 10, x, yTop, ht, burn);
    }

    // Een cijfer: een lichtgevende rand met een verloop van geel naar groen en een donkere vulling.
    // Het verloop maken we met horizontale stroken: per strook knippen we de vorm bij en vullen die met een andere kleur.
    hidden function drawDigit(dc, n, x, y, ht, burn) {
        var data = DigitShapes.shapesFor(n);
        if (data == null) { return; }
        var k = ht / 1000.0;
        var outer = scaleShapes(data[0], x, y, k);

        if (burn) {
            dc.setPenWidth(2);
            dc.setColor(0xB0B0B0, Graphics.COLOR_TRANSPARENT);
            for (var i = 0; i < outer.size(); i++) {
                for (var j = 0; j < outer[i].size(); j++) {
                    dc.drawPolygon(outer[i][j]);
                }
            }
            dc.setPenWidth(1);
            return;
        }

        var inner = scaleShapes(data[1], x, y, k);
        var bands = 12;
        var pad = (ht * 0.03).toNumber() + 2;
        var wide = (ht * 0.66).toNumber() + 2 * pad;
        for (var b = 0; b < bands; b++) {
            var y0 = y + ht * b / bands;
            var y1 = y + ht * (b + 1) / bands + 1;
            // verloop: geel (F4C430) naar groen (3FB06B)
            var r = 0xF4 + (0x3F - 0xF4) * b / (bands - 1);
            var g = 0xC4 + (0xB0 - 0xC4) * b / (bands - 1);
            var bl = 0x30 + (0x6B - 0x30) * b / (bands - 1);
            var bright = (r << 16) | (g << 8) | bl;
            var dimc = ((r * 30 / 100) << 16) | ((g * 30 / 100) << 8) | (bl * 30 / 100);
            dc.setClip(x - pad, y0, wide, y1 - y0);
            fillOutlines(dc, outer, bright);       // lichte rand
            fillOutlines(dc, inner, dimc);         // donkere vulling
            fillHoles(dc, inner, bright);          // lichte rand rond de gaten (8, 9, 6, 0, 4)
            fillHoles(dc, outer, Graphics.COLOR_BLACK); // het gat zelf
        }
        dc.clearClip();
    }

    // Alleen de omtrekken van de vormen vullen
    hidden function fillOutlines(dc, shapes, color) {
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        for (var i = 0; i < shapes.size(); i++) {
            dc.fillPolygon(shapes[i][0]);
        }
    }

    // Alleen de gaten van de vormen vullen
    hidden function fillHoles(dc, shapes, color) {
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        for (var i = 0; i < shapes.size(); i++) {
            for (var j = 1; j < shapes[i].size(); j++) {
                dc.fillPolygon(shapes[i][j]);
            }
        }
    }

    // Zet de cijfervormen (op hoogte 1000) om naar schermpunten
    hidden function scaleShapes(shapes, x, y, k) {
        var res = [];
        for (var i = 0; i < shapes.size(); i++) {
            var polys = [];
            for (var j = 0; j < shapes[i].size(); j++) {
                var flat = shapes[i][j];
                var pts = [];
                for (var m = 0; m + 1 < flat.size(); m += 2) {
                    pts.add([x + (flat[m] * k).toNumber(), y + (flat[m + 1] * k).toNumber()]);
                }
                polys.add(pts);
            }
            res.add(polys);
        }
        return res;
    }
}
