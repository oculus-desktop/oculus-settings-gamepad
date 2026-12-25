/*
 * Copyright 2026 Oculus Desktop Project
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

[DBus (name = "org.freedesktop.UPower")]
private interface Gamepad.UPowerManager : GLib.Object {
    public abstract GLib.ObjectPath[] enumerate_devices () throws GLib.Error;
    public signal void device_added (GLib.ObjectPath device);
}

[DBus (name = "org.freedesktop.UPower.Device")]
private interface Gamepad.UPowerDevice : GLib.Object {
    [DBus (name = "Type")]
    public abstract uint32 device_type { owned get; }
    public abstract string model { owned get; }
    public abstract uint32 battery_level { owned get; }
    public abstract uint32 state { owned get; }
    public abstract string icon_name { owned get; }
}

/**
 * Battery of one game controller. Controllers show up in UPower as "gaming input" devices (type 12) named after
 * the controller; most report only a coarse level, not a percentage.
 */
public class Gamepad.Battery : GLib.Object {
    private const uint32 TYPE_GAMING_INPUT = 12;
    // UPower BatteryLevel
    private const uint32 LEVEL_LOW = 3;
    private const uint32 LEVEL_CRITICAL = 4;
    private const uint32 LEVEL_NORMAL = 6;
    private const uint32 LEVEL_HIGH = 7;
    private const uint32 LEVEL_FULL = 8;
    // UPower State
    private const uint32 STATE_CHARGING = 1;
    private const uint32 STATE_FULLY_CHARGED = 4;

    public string model { get; construct; }
    /** False until UPower reports a battery for this controller. */
    public bool available { get; private set; default = false; }
    public string icon_name { get; private set; default = "battery-missing-symbolic"; }
    public string description { get; private set; default = ""; }
    public bool low { get; private set; default = false; }

    // Held for as long as this is, so that a battery added later is still heard of
    private UPowerManager? manager = null;
    private UPowerDevice? device = null;

    public Battery (string model) {
        Object (model: model);
    }

    construct {
        find.begin ();
    }

    private async void find () {
        try {
            manager = yield GLib.Bus.get_proxy<UPowerManager> (SYSTEM, "org.freedesktop.UPower", "/org/freedesktop/UPower");
            manager.device_added.connect ((path) => try_device.begin (path));
            foreach (var path in manager.enumerate_devices ()) {
                yield try_device (path);
            }
        } catch (GLib.Error e) {
            debug ("No battery information for %s: %s", model, e.message);
        }
    }

    private async void try_device (string path) {
        if (device != null) {
            return;
        }

        try {
            UPowerDevice candidate = yield GLib.Bus.get_proxy<UPowerDevice> (SYSTEM, "org.freedesktop.UPower", path);
            if (candidate.device_type != TYPE_GAMING_INPUT || candidate.model != model) {
                return;
            }

            device = candidate;
            ((GLib.DBusProxy) device).g_properties_changed.connect (update);
            update ();
        } catch (GLib.Error e) {
            debug ("Cannot read %s: %s", path, e.message);
        }
    }

    private void update () {
        var level = device.battery_level;
        var charging = device.state == STATE_CHARGING;

        string text;
        switch (level) {
            case LEVEL_FULL:
                text = _("Full");
                break;
            case LEVEL_HIGH:
                text = _("High");
                break;
            case LEVEL_NORMAL:
                text = _("Normal");
                break;
            case LEVEL_LOW:
                text = _("Low");
                break;
            case LEVEL_CRITICAL:
                text = _("Critically low");
                break;
            default:
                // Unknown level: fall back to charge state alone, or nothing to show
                if (!charging && device.state != STATE_FULLY_CHARGED) {
                    available = false;
                    return;
                }
                text = device.state == STATE_FULLY_CHARGED ? _("Full") : "";
                break;
        }

        if (charging && text != "") {
            text = _("%s, charging").printf (text);
        } else if (charging) {
            text = _("Charging");
        }

        description = text;
        icon_name = device.icon_name;
        low = level == LEVEL_LOW || level == LEVEL_CRITICAL;
        available = true;
    }
}
