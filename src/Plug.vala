/*
 * Copyright 2026 Oculus Desktop Project
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

public class Gamepad.Plug : Switchboard.Plug {
    private DevicesView devices_view;

    public Plug () {
        GLib.Intl.bindtextdomain (GETTEXT_PACKAGE, LOCALEDIR);
        GLib.Intl.bind_textdomain_codeset (GETTEXT_PACKAGE, "UTF-8");

        var settings = new Gee.TreeMap<string, string?> (null, null);
        settings.set ("input/gamepad", null);

        Object (
            category: Category.HARDWARE,
            code_name: "com.oculusdesktop.settings.gamepad",
            display_name: _("Game Controllers"),
            description: _("Check and test game controllers"),
            icon: "input-gaming",
            supported_settings: settings
        );
    }

    public override Gtk.Widget get_widget () {
        if (devices_view == null) {
            devices_view = new DevicesView ();
        }

        return devices_view;
    }

    public override void shown () {
    }

    public override void hidden () {
    }

    public override void search_callback (string location) {
    }

    public override async Gee.TreeMap<string, string> search (string search) {
        var search_results = new Gee.TreeMap<string, string> (
            (GLib.CompareDataFunc<string>)strcmp,
            (Gee.EqualDataFunc<string>)str_equal
        );
        search_results.set ("%s → %s".printf (display_name, _("Test buttons and sticks")), "");
        search_results.set ("%s → %s".printf (display_name, _("Rumble")), "");

        return search_results;
    }
}

public Switchboard.Plug get_plug (Module module) {
    debug ("Activating Game Controllers plug");

    return new Gamepad.Plug ();
}
