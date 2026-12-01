add_executable(tst_dbustypes tst_dbustypes.cpp ${PROJECT_SOURCE_DIR}/plugin/dbustypes.cpp)
target_include_directories(tst_dbustypes PRIVATE ${PROJECT_SOURCE_DIR}/plugin)
target_link_libraries(tst_dbustypes PRIVATE Qt6::Test Qt6::Gui Qt6::DBus)
add_test(NAME dbustypes COMMAND tst_dbustypes -platform offscreen)

set(MENU_SOURCES ${PROJECT_SOURCE_DIR}/plugin/dbusmenumodel.cpp ${PROJECT_SOURCE_DIR}/plugin/dbusmenumodel.h)

add_executable(tst_dbusmenu tst_dbusmenu.cpp ${MENU_SOURCES})
target_include_directories(tst_dbusmenu PRIVATE ${PROJECT_SOURCE_DIR}/plugin)
target_link_libraries(tst_dbusmenu PRIVATE Qt6::Test Qt6::Gui Qt6::DBus Qt6::Qml Qt6::Test)
add_test(NAME dbusmenu COMMAND tst_dbusmenu -platform offscreen)

# Dev tool, not a test: prints the menu of every running tray app (needs a session bus).
add_executable(menudump menudump.cpp ${MENU_SOURCES} ${PROJECT_SOURCE_DIR}/plugin/dbustypes.cpp)
target_include_directories(menudump PRIVATE ${PROJECT_SOURCE_DIR}/plugin)
target_link_libraries(menudump PRIVATE Qt6::Gui Qt6::DBus Qt6::Qml Qt6::Test)

add_executable(tst_proxymodel tst_proxymodel.cpp ${PROJECT_SOURCE_DIR}/plugin/sniproxymodel.cpp ${PROJECT_SOURCE_DIR}/plugin/sniproxymodel.h)
target_include_directories(tst_proxymodel PRIVATE ${PROJECT_SOURCE_DIR}/plugin)
target_link_libraries(tst_proxymodel PRIVATE Qt6::Test Qt6::Gui Qt6::DBus Qt6::Qml)
add_test(NAME proxymodel COMMAND tst_proxymodel -platform offscreen)
# Plain string literals keep the test tables readable.
target_compile_definitions(tst_proxymodel PRIVATE QT_RESTRICTED_CAST_FROM_ASCII)
remove_definitions(-DQT_NO_CAST_FROM_ASCII)
