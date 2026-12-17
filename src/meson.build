plug_files = files(
    'Plug.vala',
    'Services/Battery.vala',
    'Views/ControllerArt.vala',
    'Views/ControllerDiagram.vala',
    'Views/ControllerPage.vala',
    'Views/DongleBanner.vala',
    'Views/DevicesView.vala',
)

switchboard_dep = dependency('switchboard-3')
switchboard_plugsdir = switchboard_dep.get_pkgconfig_variable('plugsdir', define_variable: ['libdir', libdir])

shared_module(
    meson.project_name(),
    plug_files,
    config_file,
    dependencies: [
        dependency('glib-2.0'),
        dependency('gio-2.0'),
        dependency('gobject-2.0'),
        dependency('granite-7', version: '>=7.7.0'),
        dependency('gtk4', version: '>=4.22.0'),
        dependency('manette-0.2'),
        dependency('libadwaita-1'),
        dependency('gee-0.8'),
        switchboard_dep
    ],
    install: true,
    install_dir : join_paths(switchboard_plugsdir, 'hardware')
)
