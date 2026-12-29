plug_files = files(
    'Plug.vala',
    'Services/Battery.vala',
    'Views/ControllerArt.vala',
    'Views/ControllerDiagram.vala',
    'Views/ControllerPage.vala',
    'Views/DongleBanner.vala',
    'Views/DevicesView.vala',
)

switchboard_dep = dependency('orbylissettings')
switchboard_plugsdir = switchboard_dep.get_pkgconfig_variable('plugsdir', define_variable: ['libdir', libdir])

plug_deps = [
    dependency('glib-2.0'),
    dependency('gio-2.0'),
    dependency('gobject-2.0'),
    dependency('granite-9', version: '>=9.0.0'),
    dependency('gtk4', version: '>=4.22.0'),
    dependency('manette-0.2'),
    dependency('libadwaita-1'),
    dependency('gee-0.8'),
    switchboard_dep
]

shared_module(
    meson.project_name(),
    plug_files,
    config_file,
    dependencies: plug_deps,
    install: true,
    install_dir : join_paths(switchboard_plugsdir, 'hardware')
)
