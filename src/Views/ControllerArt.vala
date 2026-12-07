/*
 * Copyright 2026 Oculus Desktop Project
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

/* Linux evdev codes that libmanette reports for a mapped (standard) gamepad. */
namespace Gamepad.Evdev {
    public const uint16 BTN_SOUTH = 0x130;
    public const uint16 BTN_EAST = 0x131;
    public const uint16 BTN_NORTH = 0x133;
    public const uint16 BTN_WEST = 0x134;
    public const uint16 BTN_TL = 0x136;
    public const uint16 BTN_TR = 0x137;
    public const uint16 BTN_TL2 = 0x138;
    public const uint16 BTN_TR2 = 0x139;
    public const uint16 BTN_SELECT = 0x13a;
    public const uint16 BTN_START = 0x13b;
    public const uint16 BTN_MODE = 0x13c;
    public const uint16 BTN_THUMBL = 0x13d;
    public const uint16 BTN_THUMBR = 0x13e;
    public const uint16 BTN_DPAD_UP = 0x220;
    public const uint16 BTN_DPAD_DOWN = 0x221;
    public const uint16 BTN_DPAD_LEFT = 0x222;
    public const uint16 BTN_DPAD_RIGHT = 0x223;

    public const uint16 ABS_X = 0x00;
    public const uint16 ABS_Y = 0x01;
    public const uint16 ABS_RX = 0x03;
    public const uint16 ABS_RY = 0x04;
    public const uint16 ABS_HAT0X = 0x10;
    public const uint16 ABS_HAT0Y = 0x11;
}

/*
 * Draws the controller illustration with plain Cairo (no widget), so it can also be
 * rendered offscreen. The Switch Pro Controller has its own artwork; other controllers
 * use a generic gamepad. Buttons light up in the accent colour.
 */
public class Gamepad.ControllerArt : Object {
    public const double WIDTH = 320;
    public const double HEIGHT = 236;

    public bool switch_pro { get; set; default = false; }
    public Gee.HashSet<uint16> pressed { get; private set; default = new Gee.HashSet<uint16> (); }
    public double left_x { get; set; }
    public double left_y { get; set; }
    public double right_x { get; set; }
    public double right_y { get; set; }
    public double accent_r { get; set; default = 0.21; }
    public double accent_g { get; set; default = 0.54; }
    public double accent_b { get; set; default = 0.9; }

    public void draw (Cairo.Context cr) {
        if (switch_pro) {
            draw_switch_pro (cr);
        } else {
            draw_generic (cr);
        }
    }

    /* Nintendo Switch Pro Controller: wide slab body, fat grips, shallow notch between them. */
    private void draw_switch_pro (Cairo.Context cr) {
        triggers_behind (cr, true);

        pro_body_path (cr);
        body_fill (cr);

        shoulders (cr, true);

        stick (cr, 68, 102, left_x, left_y, Evdev.BTN_THUMBL);
        stick (cr, 208, 154, right_x, right_y, Evdev.BTN_THUMBR);

        cross_dpad (cr, 116, 154, 27);

        round_button (cr, Evdev.BTN_NORTH, 250, 82, 10, "X");
        round_button (cr, Evdev.BTN_EAST, 270, 102, 10, "A");
        round_button (cr, Evdev.BTN_SOUTH, 250, 122, 10, "B");
        round_button (cr, Evdev.BTN_WEST, 230, 102, 10, "Y");

        pill_button (cr, Evdev.BTN_SELECT, 118, 80, 18, 6, "−");
        pill_button (cr, Evdev.BTN_START, 184, 80, 18, 6, "+");
        capture_button (cr, 134, 112);
        home_button (cr, 186, 112);
    }

    /* Generic dual-stick gamepad */
    private void draw_generic (Cairo.Context cr) {
        triggers_behind (cr, false);

        generic_body_path (cr);
        body_fill (cr);

        shoulders (cr, false);

        stick (cr, 84, 100, left_x, left_y, Evdev.BTN_THUMBL);
        stick (cr, 198, 148, right_x, right_y, Evdev.BTN_THUMBR);

        cross_dpad (cr, 128, 148, 24);

        round_button (cr, Evdev.BTN_NORTH, 238, 80, 10, "");
        round_button (cr, Evdev.BTN_EAST, 258, 100, 10, "");
        round_button (cr, Evdev.BTN_SOUTH, 238, 120, 10, "");
        round_button (cr, Evdev.BTN_WEST, 218, 100, 10, "");

        pill_button (cr, Evdev.BTN_SELECT, 140, 100, 16, 6, "");
        pill_button (cr, Evdev.BTN_START, 164, 100, 16, 6, "");
        home_button (cr, 160, 78);
    }

    private void pro_body_path (Cairo.Context cr) {
        cr.new_path ();
        cr.move_to (74, 54);
        cr.curve_to (100, 47, 220, 47, 246, 54);
        cr.curve_to (282, 61, 306, 86, 308, 124);
        cr.curve_to (310, 160, 306, 196, 296, 212);
        cr.curve_to (288, 226, 262, 226, 250, 212);
        cr.curve_to (242, 200, 236, 196, 220, 196);
        cr.line_to (100, 196);
        cr.curve_to (84, 196, 78, 200, 70, 212);
        cr.curve_to (58, 226, 32, 226, 24, 212);
        cr.curve_to (14, 196, 10, 160, 12, 124);
        cr.curve_to (14, 86, 38, 61, 74, 54);
        cr.close_path ();
    }

    private void generic_body_path (Cairo.Context cr) {
        cr.new_path ();
        cr.move_to (70, 54);
        cr.curve_to (100, 47, 220, 47, 250, 54);
        cr.curve_to (284, 60, 308, 88, 308, 130);
        cr.curve_to (308, 172, 302, 202, 286, 212);
        cr.curve_to (268, 222, 248, 208, 238, 194);
        cr.curve_to (230, 184, 218, 182, 200, 182);
        cr.line_to (120, 182);
        cr.curve_to (102, 182, 90, 184, 82, 194);
        cr.curve_to (70, 208, 52, 222, 34, 212);
        cr.curve_to (18, 202, 12, 172, 12, 130);
        cr.curve_to (12, 88, 36, 60, 70, 54);
        cr.close_path ();
    }

    private void body_fill (Cairo.Context cr) {
        /* Soft drop shadow */
        cr.save ();
        for (int i = 3; i >= 1; i--) {
            cr.translate (0, 1.5);
            cr.set_source_rgba (0, 0, 0, 0.12);
            cr.set_line_width (i * 2.5);
            cr.stroke_preserve ();
        }
        cr.restore ();

        var gradient = new Cairo.Pattern.linear (0, 47, 0, 226);
        gradient.add_color_stop_rgb (0, 0.27, 0.28, 0.31);
        gradient.add_color_stop_rgb (0.5, 0.17, 0.18, 0.20);
        gradient.add_color_stop_rgb (1, 0.10, 0.10, 0.12);
        cr.set_source (gradient);
        cr.fill_preserve ();

        /* Lit top edge */
        var rim = new Cairo.Pattern.linear (0, 47, 0, 226);
        rim.add_color_stop_rgba (0, 1, 1, 1, 0.45);
        rim.add_color_stop_rgba (0.4, 1, 1, 1, 0.12);
        rim.add_color_stop_rgba (1, 1, 1, 1, 0.05);
        cr.set_source (rim);
        cr.set_line_width (1.5);
        cr.stroke ();
    }

    /*
     * Shoulder buttons are bands that follow the body outline, so they read as part of the
     * controller: a thin outer band for ZL/ZR and a wider inner band for L/R.
     */
    private void shoulders (Cairo.Context cr, bool pro) {
        foreach (var right in new bool[] { false, true }) {
            cr.save ();
            if (pro) {
                pro_body_path (cr);
            } else {
                generic_body_path (cr);
            }
            cr.clip ();

            if (right) {
                cr.translate (WIDTH, 0);
                cr.scale (-1, 1);
            }

            shoulder_band (cr, pro, 24, pressed.contains (right ? Evdev.BTN_TR : Evdev.BTN_TL));
            cr.restore ();
        }
    }

    /* ZL/ZR: a raised rim along the shoulder, drawn behind the body so its outer half shows */
    private void triggers_behind (Cairo.Context cr, bool pro) {
        foreach (var right in new bool[] { false, true }) {
            var active = pressed.contains (right ? Evdev.BTN_TR2 : Evdev.BTN_TL2);

            cr.save ();
            if (right) {
                cr.translate (WIDTH, 0);
                cr.scale (-1, 1);
            }

            shoulder_path (cr, pro, 0.62);
            cr.set_line_cap (Cairo.LineCap.ROUND);
            cr.set_line_join (Cairo.LineJoin.ROUND);

            cr.set_line_width (16);
            if (active) {
                accent (cr, 1.0);
            } else {
                cr.set_source_rgba (1, 1, 1, 0.38);
            }
            cr.stroke_preserve ();

            cr.set_line_width (14);
            if (active) {
                accent (cr, 1.0);
            } else {
                cr.set_source_rgb (0.22, 0.23, 0.26);
            }
            cr.stroke ();
            cr.restore ();
        }
    }

    private void shoulder_band (Cairo.Context cr, bool pro, double width, bool active) {
        shoulder_path (cr, pro, 0.5);

        cr.set_line_cap (Cairo.LineCap.ROUND);
        cr.set_line_join (Cairo.LineJoin.ROUND);
        cr.set_line_width (width);
        if (active) {
            accent (cr, 0.9);
        } else {
            cr.set_source_rgba (1, 1, 1, 0.07);
        }
        cr.stroke ();
    }

    /* Left shoulder polyline: up the side from `from`, over the corner and part way along the top */
    private void shoulder_path (Cairo.Context cr, bool pro, double from) {
        double[] corner = pro
            ? new double[] { 12, 124, 14, 86, 38, 61, 74, 54 }
            : new double[] { 12, 130, 12, 88, 36, 60, 70, 54 };
        double[] top = pro
            ? new double[] { 74, 54, 100, 47, 220, 47, 246, 54 }
            : new double[] { 70, 54, 100, 47, 220, 47, 250, 54 };

        cr.new_path ();
        for (int i = 0; i <= 12; i++) {
            double t = from + (1.0 - from) * i / 12.0;
            double x, y;
            bezier (corner, t, out x, out y);
            if (i == 0) {
                cr.move_to (x, y);
            } else {
                cr.line_to (x, y);
            }
        }
        for (int i = 1; i <= 10; i++) {
            double t = 0.2 * i / 10.0;
            double x, y;
            bezier (top, t, out x, out y);
            cr.line_to (x, y);
        }
    }

    private void bezier (double[] p, double t, out double x, out double y) {
        double u = 1 - t;
        x = u * u * u * p[0] + 3 * u * u * t * p[2] + 3 * u * t * t * p[4] + t * t * t * p[6];
        y = u * u * u * p[1] + 3 * u * u * t * p[3] + 3 * u * t * t * p[5] + t * t * t * p[7];
    }

    private void stick (Cairo.Context cr, double cx, double cy, double x, double y, uint16 click) {
        /* Recessed well */
        cr.arc (cx, cy, 24, 0, 2 * Math.PI);
        cr.set_source_rgb (0.05, 0.05, 0.06);
        cr.fill_preserve ();
        cr.set_source_rgba (1, 1, 1, 0.18);
        cr.set_line_width (1.2);
        cr.stroke ();

        var active = pressed.contains (click);
        double kx = cx + x * 6;
        double ky = cy + y * 6;

        /* Rubber cap */
        var cap = new Cairo.Pattern.radial (kx - 4, ky - 5, 2, kx, ky, 18);
        cap.add_color_stop_rgb (0, 0.42, 0.43, 0.47);
        cap.add_color_stop_rgb (1, 0.15, 0.16, 0.18);
        cr.arc (kx, ky, 17, 0, 2 * Math.PI);
        cr.set_source (cap);
        cr.fill_preserve ();
        if (active) {
            accent (cr, 0.65);
            cr.fill_preserve ();
        }
        cr.set_source_rgba (1, 1, 1, 0.22);
        cr.set_line_width (1.2);
        cr.stroke ();

        /* Grip rings */
        cr.set_line_width (1);
        cr.set_source_rgba (1, 1, 1, 0.12);
        foreach (var r in new double[] { 12, 8, 4 }) {
            cr.arc (kx, ky, r, 0, 2 * Math.PI);
            cr.stroke ();
        }

        /* An off-centre push rings the well in the accent colour */
        if (x != 0 || y != 0) {
            cr.arc (cx, cy, 24, 0, 2 * Math.PI);
            accent (cr, 0.8);
            cr.set_line_width (2);
            cr.stroke ();
        }
    }

    private void cross_dpad (Cairo.Context cr, double cx, double cy, double len) {
        double arm = 9;

        cr.new_path ();
        cross_path (cr, cx, cy, arm, len);
        var gradient = new Cairo.Pattern.linear (0, cy - len, 0, cy + len);
        gradient.add_color_stop_rgb (0, 0.30, 0.31, 0.34);
        gradient.add_color_stop_rgb (1, 0.14, 0.15, 0.17);
        cr.set_source (gradient);
        cr.fill_preserve ();
        cr.set_source_rgba (1, 1, 1, 0.25);
        cr.set_line_width (1.2);
        cr.stroke ();

        dpad_arm (cr, Evdev.BTN_DPAD_UP, cx - arm, cy - len, arm * 2, len - arm);
        dpad_arm (cr, Evdev.BTN_DPAD_DOWN, cx - arm, cy + arm, arm * 2, len - arm);
        dpad_arm (cr, Evdev.BTN_DPAD_LEFT, cx - len, cy - arm, len - arm, arm * 2);
        dpad_arm (cr, Evdev.BTN_DPAD_RIGHT, cx + arm, cy - arm, len - arm, arm * 2);

        cr.set_source_rgba (1, 1, 1, 0.4);
        triangle (cr, cx, cy - 19, 0);
        triangle (cr, cx + 19, cy, 90);
        triangle (cr, cx, cy + 19, 180);
        triangle (cr, cx - 19, cy, 270);
    }

    private void cross_path (Cairo.Context cr, double cx, double cy, double a, double l) {
        double r = 3.5;
        cr.new_sub_path ();
        cr.move_to (cx - a + r, cy - l);
        cr.line_to (cx + a - r, cy - l);
        cr.curve_to (cx + a, cy - l, cx + a, cy - l, cx + a, cy - l + r);
        cr.line_to (cx + a, cy - a);
        cr.line_to (cx + l - r, cy - a);
        cr.curve_to (cx + l, cy - a, cx + l, cy - a, cx + l, cy - a + r);
        cr.line_to (cx + l, cy + a - r);
        cr.curve_to (cx + l, cy + a, cx + l, cy + a, cx + l - r, cy + a);
        cr.line_to (cx + a, cy + a);
        cr.line_to (cx + a, cy + l - r);
        cr.curve_to (cx + a, cy + l, cx + a, cy + l, cx + a - r, cy + l);
        cr.line_to (cx - a + r, cy + l);
        cr.curve_to (cx - a, cy + l, cx - a, cy + l, cx - a, cy + l - r);
        cr.line_to (cx - a, cy + a);
        cr.line_to (cx - l + r, cy + a);
        cr.curve_to (cx - l, cy + a, cx - l, cy + a, cx - l, cy + a - r);
        cr.line_to (cx - l, cy - a + r);
        cr.curve_to (cx - l, cy - a, cx - l, cy - a, cx - l + r, cy - a);
        cr.line_to (cx - a, cy - a);
        cr.line_to (cx - a, cy - l + r);
        cr.curve_to (cx - a, cy - l, cx - a, cy - l, cx - a + r, cy - l);
        cr.close_path ();
    }

    private void dpad_arm (Cairo.Context cr, uint16 code, double x, double y, double w, double h) {
        if (!pressed.contains (code)) {
            return;
        }

        cr.rectangle (x, y, w, h);
        accent (cr, 0.9);
        cr.fill ();
    }

    private void triangle (Cairo.Context cr, double cx, double cy, double degrees) {
        cr.save ();
        cr.translate (cx, cy);
        cr.rotate (degrees * Math.PI / 180);
        cr.move_to (0, -3.5);
        cr.line_to (3, 2.5);
        cr.line_to (-3, 2.5);
        cr.close_path ();
        cr.fill ();
        cr.restore ();
    }

    private void round_button (Cairo.Context cr, uint16 code, double cx, double cy, double r, string label) {
        var active = pressed.contains (code);
        var gradient = new Cairo.Pattern.radial (cx - 3, cy - 4, 1, cx, cy, r + 2);
        gradient.add_color_stop_rgb (0, 0.36, 0.37, 0.40);
        gradient.add_color_stop_rgb (1, 0.15, 0.16, 0.18);

        cr.arc (cx, cy, r, 0, 2 * Math.PI);
        cr.set_source (gradient);
        cr.fill_preserve ();
        if (active) {
            accent (cr, 0.95);
            cr.fill_preserve ();
        }
        cr.set_source_rgba (1, 1, 1, active ? 0.7 : 0.25);
        cr.set_line_width (1.2);
        cr.stroke ();

        if (label != "") {
            glyph (cr, label, cx, cy, 11, active ? 1.0 : 0.8);
        }
    }

    private void pill_button (Cairo.Context cr, uint16 code, double x, double y, double w, double h, string label) {
        var active = pressed.contains (code);
        rounded_rect (cr, x, y, w, h, h / 2);
        cr.set_source_rgb (0.12, 0.12, 0.14);
        cr.fill_preserve ();
        if (active) {
            accent (cr, 0.95);
            cr.fill_preserve ();
        }
        cr.set_source_rgba (1, 1, 1, active ? 0.7 : 0.22);
        cr.set_line_width (1);
        cr.stroke ();

        if (label != "") {
            glyph (cr, label, x + w / 2, y - 7, 10, 0.55);
        }
    }

    private void capture_button (Cairo.Context cr, double cx, double cy) {
        /* Capture is not a standard button, so it is only drawn */
        rounded_rect (cr, cx - 6, cy - 6, 12, 12, 3);
        cr.set_source_rgb (0.12, 0.12, 0.14);
        cr.fill_preserve ();
        cr.set_source_rgba (1, 1, 1, 0.22);
        cr.set_line_width (1);
        cr.stroke ();

        cr.arc (cx, cy, 2.5, 0, 2 * Math.PI);
        cr.set_source_rgba (1, 1, 1, 0.45);
        cr.stroke ();
    }

    private void home_button (Cairo.Context cr, double cx, double cy) {
        var active = pressed.contains (Evdev.BTN_MODE);
        cr.arc (cx, cy, 8, 0, 2 * Math.PI);
        cr.set_source_rgb (0.12, 0.12, 0.14);
        cr.fill_preserve ();
        if (active) {
            accent (cr, 0.95);
            cr.fill_preserve ();
        }
        cr.set_source_rgba (1, 1, 1, active ? 0.7 : 0.25);
        cr.set_line_width (1.2);
        cr.stroke ();

        cr.arc (cx, cy, 4, 0, 2 * Math.PI);
        cr.set_source_rgba (1, 1, 1, active ? 1.0 : 0.55);
        cr.set_line_width (1.4);
        cr.stroke ();
    }

    private void accent (Cairo.Context cr, double alpha) {
        cr.set_source_rgba (accent_r, accent_g, accent_b, alpha);
    }

    private void glyph (Cairo.Context cr, string text, double cx, double cy, double size, double alpha) {
        cr.select_font_face ("Sans", Cairo.FontSlant.NORMAL, Cairo.FontWeight.BOLD);
        cr.set_font_size (size);
        Cairo.TextExtents extents;
        cr.text_extents (text, out extents);
        cr.move_to (cx - extents.x_bearing - extents.width / 2, cy - extents.y_bearing - extents.height / 2);
        cr.set_source_rgba (1, 1, 1, alpha);
        cr.show_text (text);
        cr.new_path ();
    }

    private void rounded_rect (Cairo.Context cr, double x, double y, double w, double h, double r) {
        r = double.min (r, double.min (w, h) / 2);
        cr.new_sub_path ();
        cr.arc (x + w - r, y + r, r, -Math.PI / 2, 0);
        cr.arc (x + w - r, y + h - r, r, 0, Math.PI / 2);
        cr.arc (x + r, y + h - r, r, Math.PI / 2, Math.PI);
        cr.arc (x + r, y + r, r, Math.PI, 3 * Math.PI / 2);
        cr.close_path ();
    }
}
