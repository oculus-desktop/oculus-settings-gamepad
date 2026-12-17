/*
 * Copyright 2026 Oculus Desktop Project
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

/* Shown while an Xbox wireless adapter is plugged in without its firmware. We may not ship the firmware, so the user
 * downloads it from Microsoft, under Microsoft's terms, through a helper in the system image. */
public class Gamepad.DongleBanner : Gtk.Box {
    private const string HELPER = "/usr/libexec/oculus-xbox-firmware";
    private const string FIRMWARE_DIR = "/var/lib/oculus/firmware";
    private const string USB_DEVICES = "/sys/bus/usb/devices";
    private const string VENDOR = "045e";
    private const string[] PRODUCTS = { "02e6", "02fe", "02f9", "091e" };

    private Gtk.Box content;
    private Gtk.Button download_button;
    private Gtk.Label status;
    private uint poll_id = 0;
    private bool downloading = false;

    construct {
        var title = new Gtk.Label (_("The Xbox Wireless Adapter needs firmware")) {
            halign = START,
            wrap = true,
            xalign = 0
        };
        var terms = new Gtk.Label (
            _("Oculus Desktop can download it from Microsoft. By downloading you accept Microsoft’s <a href=\"%s\">Terms of Use</a>.")
                .printf ("https://www.microsoft.com/en-us/legal/terms-of-use")
        ) {
            halign = START,
            use_markup = true,
            wrap = true,
            xalign = 0
        };

        status = new Gtk.Label ("") {
            halign = START,
            visible = false,
            wrap = true,
            xalign = 0
        };

        var labels = new Gtk.Box (VERTICAL, 3) {
            hexpand = true
        };
        labels.append (title);
        labels.append (terms);
        labels.append (status);

        download_button = new Gtk.Button.with_label (_("Accept and Download")) {
            valign = CENTER
        };
        download_button.clicked.connect (() => download.begin ());

        content = new Gtk.Box (HORIZONTAL, 12) {
            hexpand = true,
            margin_top = 12,
            margin_bottom = 12,
            margin_start = 12,
            margin_end = 12,
            visible = false
        };
        content.append (labels);
        content.append (download_button);
        append (content);

        // Only look while the page is on screen. This box stays visible: a hidden widget is never mapped.
        map.connect (start);
        unmap.connect (stop);
    }

    private void start () {
        check ();
        if (poll_id == 0) {
            poll_id = Timeout.add_seconds (2, () => {
                check ();
                return Source.CONTINUE;
            });
        }
    }

    private void stop () {
        if (poll_id != 0) {
            Source.remove (poll_id);
            poll_id = 0;
        }
    }

    private void check () {
        content.visible = downloading || missing_firmware ();
    }

    private static string read (string path) {
        string contents;
        try {
            FileUtils.get_contents (path, out contents);
        } catch (Error e) {
            return "";
        }

        return contents.strip ();
    }

    private static bool missing_firmware () {
        if (!FileUtils.test (HELPER, IS_EXECUTABLE)) {
            return false;
        }

        try {
            var dir = Dir.open (USB_DEVICES);
            unowned string? name;
            while ((name = dir.read_name ()) != null) {
                var device = Path.build_filename (USB_DEVICES, name);
                var product = read (Path.build_filename (device, "idProduct"));
                if (read (Path.build_filename (device, "idVendor")) == VENDOR && product in PRODUCTS
                    && !FileUtils.test (Path.build_filename (FIRMWARE_DIR, "xone_dongle_%s.bin".printf (product)), EXISTS)) {
                    return true;
                }
            }
        } catch (Error e) {
            warning ("Could not look for the wireless adapter: %s", e.message);
        }

        return false;
    }

    private async void download () {
        downloading = true;
        download_button.sensitive = false;
        status.label = _("Downloading…");
        status.visible = true;

        try {
            var process = new Subprocess (SubprocessFlags.STDERR_SILENCE, "pkexec", HELPER, "download");
            yield process.wait_async ();
            var code = process.get_if_exited () ? process.get_exit_status () : -1;
            if (code == 0) {
                status.visible = false;
            } else if (code == 126 || code == 127) {
                // The password prompt was dismissed
                status.visible = false;
            } else {
                status.label = _("Couldn’t download the firmware. Check your internet connection and try again.");
            }
        } catch (Error e) {
            warning ("Could not run the firmware download: %s", e.message);
            status.label = _("Couldn’t start the download.");
        }

        downloading = false;
        download_button.sensitive = true;
        check ();
    }
}
