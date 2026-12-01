ecm_add_qml_module(statusbarplugin
    URI io.github.itsmefdil.statusbar
    VERSION 1.0
    GENERATE_PLUGIN_SOURCE
)

target_sources(statusbarplugin PRIVATE
    dbustypes.cpp
    statusnotifieritem.cpp
    sniwatcherclient.cpp
    sniitemsmodel.cpp
    dbusmenumodel.cpp
    sniproxymodel.cpp
)

target_link_libraries(statusbarplugin PRIVATE
    Qt6::Core Qt6::Gui Qt6::DBus Qt6::Qml Qt6::Quick
    KF6::WindowSystem
)

ecm_finalize_qml_module(statusbarplugin DESTINATION ${KDE_INSTALL_QMLDIR})
