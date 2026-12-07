/*
 * Copyright 2026 Oculus Desktop Project
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

public class Gamepad.ControllerPage : Switchboard.SettingsPage {
    public Manette.Device device { get; construct; }

    public ControllerPage (Manette.Device device) {
        Object (
            device: device,
            header: _("Controllers"),
            icon: new ThemedIcon ("input-gaming"),
            title: device.get_name (),
            description: device.get_mapping () != null
                ? _("Press buttons and move the sticks to test them.")
                : _("This controller has no standard button mapping, so the layout below may not match."),
            status: _("Connected"),
            status_type: Switchboard.SettingsPage.StatusType.SUCCESS
        );
    }

    construct {
        show_end_title_buttons = true;

        var diagram = new ControllerDiagram (device) {
            margin_top = 12,
            margin_bottom = 12
        };

        var content_box = new Granite.Box (VERTICAL, HALF);
        content_box.append (diagram);

        var battery = new Battery (device.get_name ());

        var battery_icon = new Gtk.Image () {
            valign = CENTER
        };
        var battery_label = new Gtk.Label ("") {
            valign = CENTER,
            xalign = 1
        };
        battery_label.add_css_class (Granite.CssClass.DIM);

        var battery_header = new Granite.HeaderLabel (_("Battery")) {
            hexpand = true
        };

        var battery_box = new Granite.Box (HORIZONTAL) {
            margin_top = 12,
            visible = false
        };
        battery_box.append (battery_header);
        battery_box.append (battery_label);
        battery_box.append (battery_icon);
        content_box.append (battery_box);

        battery.notify.connect (() => {
            battery_box.visible = battery.available;
            battery_icon.icon_name = battery.icon_name;
            battery_label.label = battery.description;
            if (battery.low) {
                battery_label.add_css_class (Granite.CssClass.ERROR);
                battery_label.remove_css_class (Granite.CssClass.DIM);
            } else {
                battery_label.remove_css_class (Granite.CssClass.ERROR);
                battery_label.add_css_class (Granite.CssClass.DIM);
            }
        });

        if (device.has_rumble ()) {
            var rumble_button = new Gtk.Button.with_label (_("Test")) {
                halign = END,
                hexpand = true,
                valign = CENTER
            };
            rumble_button.clicked.connect (() => device.rumble (0x8000, 0x8000, 500));

            var rumble_header = new Granite.HeaderLabel (_("Vibration")) {
                mnemonic_widget = rumble_button,
                secondary_text = _("Briefly vibrate the controller")
            };

            var rumble_box = new Granite.Box (HORIZONTAL) {
                margin_top = 12
            };
            rumble_box.append (rumble_header);
            rumble_box.append (rumble_button);

            content_box.append (rumble_box);
        }

        child = content_box;
    }
}
