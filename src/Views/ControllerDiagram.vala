/*
 * Copyright 2026 Oculus Desktop Project
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

public class Gamepad.ControllerDiagram : Gtk.DrawingArea {
    public Manette.Device device { get; construct; }

    private ControllerArt art;

    public ControllerDiagram (Manette.Device device) {
        Object (device: device);
    }

    construct {
        art = new ControllerArt ();

        /* SDL GUID: bytes 4-5 are the vendor and 8-9 the product, little endian (057e:2009). */
        var guid = device.get_guid ().down ();
        art.switch_pro = guid.length >= 20 && guid.substring (8, 4) == "7e05" && guid.substring (16, 4) == "0920";

        accessible_role = IMG;
        update_property (Gtk.AccessibleProperty.LABEL, _("Controller diagram"), -1);
        content_width = (int) ControllerArt.WIDTH * 3 / 2;
        content_height = (int) ControllerArt.HEIGHT * 3 / 2;
        halign = CENTER;
        valign = CENTER;
        set_draw_func (draw);

        device.button_press_event.connect ((e) => set_button (e, true));
        device.button_release_event.connect ((e) => set_button (e, false));
        device.absolute_axis_event.connect (on_axis);
        device.hat_axis_event.connect (on_hat);
    }

    private void set_button (Manette.Event event, bool down) {
        uint16 code;
        if (!event.get_button (out code)) {
            return;
        }

        toggle (code, down);
        queue_draw ();
    }

    private void on_axis (Manette.Event event) {
        uint16 code;
        double value;
        if (!event.get_absolute (out code, out value)) {
            return;
        }

        value = value.clamp (-1.0, 1.0);
        switch (code) {
            case Evdev.ABS_X: art.left_x = value; break;
            case Evdev.ABS_Y: art.left_y = value; break;
            case Evdev.ABS_RX: art.right_x = value; break;
            case Evdev.ABS_RY: art.right_y = value; break;
            default: return;
        }
        queue_draw ();
    }

    private void on_hat (Manette.Event event) {
        uint16 code;
        int8 value;
        if (!event.get_hat (out code, out value)) {
            return;
        }

        if (code == Evdev.ABS_HAT0X) {
            toggle (Evdev.BTN_DPAD_LEFT, value < 0);
            toggle (Evdev.BTN_DPAD_RIGHT, value > 0);
        } else if (code == Evdev.ABS_HAT0Y) {
            toggle (Evdev.BTN_DPAD_UP, value < 0);
            toggle (Evdev.BTN_DPAD_DOWN, value > 0);
        }
        queue_draw ();
    }

    private void toggle (uint16 code, bool down) {
        if (down) {
            art.pressed.add (code);
        } else {
            art.pressed.remove (code);
        }
    }

    private void draw (Gtk.DrawingArea area, Cairo.Context cr, int width, int height) {
        Gdk.RGBA accent;
        if (!get_style_context ().lookup_color ("accent_color", out accent)) {
            accent = { 0.21f, 0.54f, 0.9f, 1.0f };
        }
        art.accent_r = accent.red;
        art.accent_g = accent.green;
        art.accent_b = accent.blue;

        double scale = double.min (width / ControllerArt.WIDTH, height / ControllerArt.HEIGHT);
        cr.translate ((width - ControllerArt.WIDTH * scale) / 2, (height - ControllerArt.HEIGHT * scale) / 2);
        cr.scale (scale, scale);
        art.draw (cr);
    }
}
