# Game Controller Settings

Settings panel (Hardware) that lists game controllers and tests their buttons, sticks and rumble.

## Building and Installation

You'll need the following dependencies:

* liborbylissettings-dev
* libgranite-7-dev
* meson
* valac

    meson setup build --prefix=/usr
    ninja -C build
