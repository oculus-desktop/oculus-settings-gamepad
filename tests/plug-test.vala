// Runs the Game Controllers plug against a fake UPower on a private bus and a fake pkexec

[DBus (name = "org.freedesktop.UPower")]
public class FakeUPower : Object {
    public ObjectPath[] enumerate_devices () throws Error {
        return {
            new ObjectPath ("/org/freedesktop/UPower/devices/mouse"),
            new ObjectPath ("/org/freedesktop/UPower/devices/pad")
        };
    }
}

[DBus (name = "org.freedesktop.UPower.Device")]
public class FakeDevice : Object {
    [DBus (name = "Type")]
    public uint32 device_type { get; set; default = 12; }
    public string model { owned get; set; default = ""; }
    public uint32 battery_level { get; set; }
    public uint32 state { get; set; default = 2; }
    public string icon_name { owned get; set; default = "battery-good-symbolic"; }
}

public class Fakes : Object {
    public FakeUPower upower = new FakeUPower ();
    public FakeDevice pad = new FakeDevice () { model = "Test Pad", battery_level = 6 };
    public FakeDevice mouse = new FakeDevice () { model = "Test Pad", device_type = 5 };
    // Not enumerated: UPower only announces it later
    public FakeDevice late = new FakeDevice () { model = "Late Pad", battery_level = 8 };
    private DBusConnection connection;
    private string address;
    private MainContext context = new MainContext ();
    private AsyncQueue<bool> ready = new AsyncQueue<bool> ();

    public Fakes (string address) {
        this.address = address;
        new Thread<void> ("fakes", serve);
        ready.pop ();
    }

    private void serve () {
        context.push_thread_default ();
        try {
            connection = new DBusConnection.for_address_sync (
                address, DBusConnectionFlags.AUTHENTICATION_CLIENT | DBusConnectionFlags.MESSAGE_BUS_CONNECTION
            );
            connection.register_object ("/org/freedesktop/UPower", upower);
            connection.register_object ("/org/freedesktop/UPower/devices/pad", pad);
            connection.register_object ("/org/freedesktop/UPower/devices/mouse", mouse);
            connection.register_object ("/org/freedesktop/UPower/devices/late", late);
            connection.call_sync (
                "org.freedesktop.DBus", "/org/freedesktop/DBus", "org.freedesktop.DBus", "RequestName",
                new Variant ("(su)", "org.freedesktop.UPower", 0), null, DBusCallFlags.NONE, -1
            );
        } catch (Error e) {
            error (e.message);
        }
        ready.push (true);
        new MainLoop (context).run ();
    }

    /* The pad back to how it was first reported */
    public void reset () {
        pad.battery_level = 6;
        pad.state = 2;
    }

    public void add_late_pad () {
        try {
            connection.emit_signal (
                null, "/org/freedesktop/UPower", "org.freedesktop.UPower", "DeviceAdded",
                new Variant ("(o)", "/org/freedesktop/UPower/devices/late")
            );
        } catch (Error e) {
            error (e.message);
        }
    }

    public void pad_reports (uint32 level, uint32 state) {
        pad.battery_level = level;
        pad.state = state;
        var values = new VariantBuilder (new VariantType ("a{sv}"));
        values.add ("{sv}", "BatteryLevel", new Variant.uint32 (level));
        values.add ("{sv}", "State", new Variant.uint32 (state));
        string[] invalidated = {};
        try {
            connection.emit_signal (
                null, "/org/freedesktop/UPower/devices/pad", "org.freedesktop.DBus.Properties", "PropertiesChanged",
                new Variant ("(s@a{sv}^as)", "org.freedesktop.UPower.Device", values.end (), invalidated)
            );
        } catch (Error e) {
            error (e.message);
        }
    }
}

private Fakes fakes;
private string temp_dir;

private delegate bool Condition ();

private void settle (uint ms = 100) {
    var loop = new MainLoop ();
    Timeout.add (ms, () => {
        loop.quit ();
        return Source.REMOVE;
    });
    loop.run ();
}

private void wait_for (Condition condition, string what) {
    var deadline = get_monotonic_time () + 8 * TimeSpan.SECOND;
    while (!condition ()) {
        if (get_monotonic_time () > deadline) {
            error ("Timed out waiting for %s", what);
        }
        settle (20);
    }
}

private void collect (Gtk.Widget widget, Type type, GenericArray<Gtk.Widget> into) {
    if (widget.get_type ().is_a (type)) {
        into.add (widget);
    }
    for (var child = widget.get_first_child (); child != null; child = child.get_next_sibling ()) {
        collect (child, type, into);
    }
}

private GenericArray<Gtk.Widget> all (Gtk.Widget root, Type type) {
    var found = new GenericArray<Gtk.Widget> ();
    collect (root, type, found);
    return found;
}

private void the_battery_is_the_controllers_own () {
    var battery = new Gamepad.Battery ("Test Pad");
    assert_false (battery.available);
    wait_for (() => battery.available, "the battery");
    // The mouse with the same name is not taken for it
    assert_cmpstr (battery.description, CompareOperator.EQ, "Normal");
    assert_cmpstr (battery.icon_name, CompareOperator.EQ, "battery-good-symbolic");
    assert_false (battery.low);

    fakes.pad_reports (3, 2);
    wait_for (() => battery.description == "Low", "a low battery");
    assert_true (battery.low);
    fakes.pad_reports (4, 1);
    wait_for (() => battery.description == "Critically low, charging", "a critical battery");
    assert_true (battery.low);
    fakes.pad_reports (7, 1);
    wait_for (() => battery.description == "High, charging", "charging");
    assert_false (battery.low);
    // No coarse level: only what the charger says
    fakes.pad_reports (1, 1);
    wait_for (() => battery.description == "Charging", "a level unknown while charging");
    fakes.pad_reports (1, 4);
    wait_for (() => battery.description == "Full", "fully charged");
    fakes.pad_reports (1, 2);
    wait_for (() => !battery.available, "nothing to show");
}

private void a_battery_that_appears_later_is_picked_up () {
    var battery = new Gamepad.Battery ("Late Pad");
    settle (500);
    assert_false (battery.available);

    fakes.add_late_pad ();
    wait_for (() => battery.available, "the late battery");
    assert_cmpstr (battery.description, CompareOperator.EQ, "Full");
}

private uint8[] render (Gamepad.ControllerArt art) {
    var surface = new Cairo.ImageSurface (
        Cairo.Format.ARGB32, (int) Gamepad.ControllerArt.WIDTH, (int) Gamepad.ControllerArt.HEIGHT
    );
    var context = new Cairo.Context (surface);
    art.draw (context);
    surface.flush ();
    unowned uint8[] data = surface.get_data ();
    var length = surface.get_stride () * surface.get_height ();
    var copy = new uint8[length];
    Memory.copy (copy, data, length);
    return copy;
}

private bool same (uint8[] a, uint8[] b) {
    return Memory.cmp (a, b, a.length) == 0;
}

private void every_button_and_stick_shows_on_the_picture () {
    uint16[] buttons = {
        Gamepad.Evdev.BTN_SOUTH, Gamepad.Evdev.BTN_EAST, Gamepad.Evdev.BTN_NORTH, Gamepad.Evdev.BTN_WEST,
        Gamepad.Evdev.BTN_TL, Gamepad.Evdev.BTN_TR, Gamepad.Evdev.BTN_TL2, Gamepad.Evdev.BTN_TR2,
        Gamepad.Evdev.BTN_SELECT, Gamepad.Evdev.BTN_START, Gamepad.Evdev.BTN_MODE,
        Gamepad.Evdev.BTN_THUMBL, Gamepad.Evdev.BTN_THUMBR,
        Gamepad.Evdev.BTN_DPAD_UP, Gamepad.Evdev.BTN_DPAD_DOWN, Gamepad.Evdev.BTN_DPAD_LEFT,
        Gamepad.Evdev.BTN_DPAD_RIGHT
    };

    uint8[]? generic = null;
    foreach (var switch_pro in new bool[] { false, true }) {
        var art = new Gamepad.ControllerArt () { switch_pro = switch_pro };
        var idle = render (art);
        if (switch_pro) {
            // The Pro Controller has a picture of its own
            assert_false (same (idle, generic));
        } else {
            generic = render (art);
        }

        foreach (var button in buttons) {
            art.pressed.add (button);
            if (same (idle, render (art))) {
                error ("Button %#x does not show (Switch Pro: %s)", button, switch_pro.to_string ());
            }
            art.pressed.remove (button);
        }
        assert_true (same (idle, render (art)));

        art.left_x = 1;
        var left = render (art);
        assert_false (same (idle, left));
        art.left_x = 0;
        art.right_y = -1;
        assert_false (same (idle, render (art)));
        assert_false (same (left, render (art)));
    }
}

private Switchboard.Plug plug;

/* Fixtures: every case starts with the fake pad as at first and a folder of its own for the fake pkexec, and
   leaves no window behind */
private string search_path;

private void set_up (void* fixture) {
    fakes.reset ();
    try {
        temp_dir = DirUtils.make_tmp ("gamepad-test-XXXXXX");
    } catch (FileError e) {
        error (e.message);
    }
    Environment.set_variable ("PATH", temp_dir + ":" + search_path, true);
}

private void tear_down (void* fixture) {
    foreach (unowned var window in Gtk.Window.list_toplevels ()) {
        ((Gtk.Window) window).destroy ();
    }
    FileUtils.unlink (Path.build_filename (temp_dir, "pkexec"));
    FileUtils.unlink (Path.build_filename (temp_dir, "asked"));
    DirUtils.remove (temp_dir);
    Environment.set_variable ("PATH", search_path, true);
}

private void set_up_plug (void* fixture) {
    set_up (fixture);
    plug = new Gamepad.Plug ();
}

private void tear_down_plug (void* fixture) {
    tear_down (fixture);
    plug = null;
}

private void the_plug_is_found_by_searching () {
    assert_cmpstr (plug.code_name, CompareOperator.EQ, "com.oculusdesktop.settings.gamepad");
    assert_true (plug.supported_settings.has_key ("input/gamepad"));
    var loop = new MainLoop ();
    plug.search.begin ("rumble", (obj, res) => {
        var results = plug.search.end (res);
        assert_cmpint (results.size, CompareOperator.EQ, 2);
        assert_true (results.has_key ("Game Controllers → Rumble"));
        loop.quit ();
    });
    loop.run ();
}

private void with_no_controller_the_page_says_so () {
    var widget = plug.get_widget ();
    assert_true (plug.get_widget () == widget);
    var window = new Gtk.Window () {
        child = widget
    };
    window.present ();
    settle (300);

    var stack = (Gtk.Stack) all (widget, typeof (Gtk.Stack))[0];
    assert_cmpstr (stack.visible_child_name, CompareOperator.EQ, "empty");
    assert_cmpuint (all (widget, typeof (Granite.Placeholder)).length, CompareOperator.EQ, 1);
}

private void fake_pkexec (int status) {
    try {
        var path = Path.build_filename (temp_dir, "pkexec");
        FileUtils.set_contents (path, "#!/bin/sh\necho \"$*\" > %s/asked\nexit %d\n".printf (temp_dir, status));
        FileUtils.chmod (path, 0755);
    } catch (FileError e) {
        error (e.message);
    }
}

private void the_firmware_download_says_how_it_went () {
    var banner = new Gamepad.DongleBanner ();
    var window = new Gtk.Window () {
        child = banner
    };
    window.present ();
    settle (300);

    var button = (Gtk.Button) all (banner, typeof (Gtk.Button))[0];
    var labels = all (banner, typeof (Gtk.Label));
    var status = (Gtk.Label) labels[2];

    // Done, or the password prompt dismissed: nothing left to say
    foreach (var code in new int[] { 0, 126 }) {
        fake_pkexec (code);
        button.clicked ();
        assert_cmpstr (status.label, CompareOperator.EQ, "Downloading…");
        assert_false (button.sensitive);
        wait_for (() => button.sensitive, "the download to end");
        assert_false (status.visible);
    }

    fake_pkexec (1);
    button.clicked ();
    wait_for (() => button.sensitive, "the failed download");
    assert_true (status.visible);
    assert_true (status.label.has_prefix ("Couldn’t download the firmware"));

    try {
        string asked;
        FileUtils.get_contents (Path.build_filename (temp_dir, "asked"), out asked);
        assert_cmpstr (asked.strip (), CompareOperator.EQ, "/usr/libexec/oculus-xbox-firmware download");
    } catch (FileError e) {
        error (e.message);
    }
}

public static int main (string[] args) {
    search_path = Environment.get_variable ("PATH");

    if (Environment.find_program_in_path ("dbus-daemon") == null) {
        return 77;
    }

    // Starting the bus unsets DISPLAY, which GTK still needs to reach Xvfb
    var display = Environment.get_variable ("DISPLAY");
    var bus = new TestDBus (TestDBusFlags.NONE);
    bus.up ();
    if (display != null) {
        Environment.set_variable ("DISPLAY", display, true);
    }
    // UPower is a fake on the same private bus
    Environment.set_variable ("DBUS_SYSTEM_BUS_ADDRESS", bus.get_bus_address (), true);

    if (!Gtk.init_check ()) {
        return 77;
    }

    Test.init (ref args);
    Log.set_always_fatal (LogLevelFlags.LEVEL_ERROR | LogLevelFlags.LEVEL_CRITICAL);

    // Kept, so that neither takes the test down when the private bus goes at the end
    DBusConnection session, system;
    try {
        session = Bus.get_sync (BusType.SESSION);
        system = Bus.get_sync (BusType.SYSTEM);
    } catch (IOError e) {
        error (e.message);
    }
    session.exit_on_close = false;
    system.exit_on_close = false;

    fakes = new Fakes (bus.get_bus_address ());

    var suite = new TestSuite ("gamepad");
    suite.add (new TestCase ("battery", set_up, (fixture) => the_battery_is_the_controllers_own (), tear_down));
    suite.add (new TestCase ("late-battery", set_up,
                             (fixture) => a_battery_that_appears_later_is_picked_up (), tear_down));
    suite.add (new TestCase ("search", set_up_plug, (fixture) => the_plug_is_found_by_searching (), tear_down_plug));
    suite.add (new TestCase ("no-controller", set_up_plug,
                             (fixture) => with_no_controller_the_page_says_so (), tear_down_plug));
    suite.add (new TestCase ("firmware", set_up,
                             (fixture) => the_firmware_download_says_how_it_went (), tear_down));
    TestSuite.get_root ().add_suite ((owned) suite);
    // Drawing only: nothing to set up
    Test.add_func ("/gamepad/picture", every_button_and_stick_shows_on_the_picture);

    // Leaving at once: GTestDBus stops its daemon when this process is gone
    Process.exit (Test.run ());
}
