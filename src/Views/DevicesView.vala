/*
 * Copyright 2026 Oculus Desktop Project
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

public class Gamepad.DevicesView : Gtk.Box {
    private Manette.Monitor monitor;
    private Gtk.Stack root_stack;
    private Gtk.Stack pages_stack;
    private Gee.HashMap<Manette.Device, ControllerPage> pages;

    construct {
        pages = new Gee.HashMap<Manette.Device, ControllerPage> ();

        var headerbar = new Adw.HeaderBar () {
            show_title = false
        };
        headerbar.add_css_class (Granite.STYLE_CLASS_FLAT);

        var placeholder = new Granite.Placeholder (_("No Game Controllers Connected")) {
            description = _("Connect a controller with USB, or press a button on a paired Bluetooth controller to wake it. A controller plugged into another computer or paired with a game console may stay connected there."),
            icon = new ThemedIcon ("input-gaming"),
            vexpand = true
        };

        var empty_box = new Gtk.Box (VERTICAL, 0);
        empty_box.append (headerbar);
        empty_box.append (placeholder);

        pages_stack = new Gtk.Stack ();

        var sidebar = new Switchboard.SettingsSidebar (pages_stack) {
            show_title_buttons = true
        };

        var paned = new Gtk.Paned (HORIZONTAL) {
            start_child = sidebar,
            resize_start_child = false,
            shrink_start_child = false,
            end_child = pages_stack,
            shrink_end_child = false
        };

        var schema_source = SettingsSchemaSource.get_default ().lookup ("io.elementary.settings", true);
        if (schema_source != null && schema_source.has_key ("sidebar-position")) {
            var settings = new Settings ("io.elementary.settings");
            settings.bind ("sidebar-position", paned, "position", DEFAULT);
        }

        root_stack = new Gtk.Stack () {
            vexpand = true,
            hexpand = true
        };
        root_stack.add_named (empty_box, "empty");
        root_stack.add_named (paned, "devices");

        orientation = VERTICAL;
        append (root_stack);
        append (new DongleBanner ());

        monitor = new Manette.Monitor ();
        monitor.device_connected.connect (add_device);
        monitor.device_disconnected.connect (remove_device);

        var iter = monitor.iterate ();
        Manette.Device? device;
        while (iter.next (out device)) {
            add_device (device);
        }

        update_visible_child ();
    }

    private void add_device (Manette.Device device) {
        if (pages.has_key (device)) {
            return;
        }

        var page = new ControllerPage (device);
        pages[device] = page;
        pages_stack.add_child (page);
        update_visible_child ();
    }

    private void remove_device (Manette.Device device) {
        ControllerPage? page;
        if (pages.unset (device, out page)) {
            pages_stack.remove (page);
        }
        update_visible_child ();
    }

    private void update_visible_child () {
        root_stack.visible_child_name = pages.is_empty ? "empty" : "devices";
    }
}
