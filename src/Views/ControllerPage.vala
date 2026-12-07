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
