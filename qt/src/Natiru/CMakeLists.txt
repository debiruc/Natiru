qt_add_library(natiru_ui STATIC)

qt_add_qml_module(natiru_ui
    URI Natiru
    IMPORTS
        TARGET natiru_core
        TARGET natiru_components
)

target_link_libraries(natiru_ui
    PUBLIC
        Qt6::Quick
        natiru_core
        natiru_components
)

add_library(natiru_ui_bundle INTERFACE)
target_link_libraries(natiru_ui_bundle
    INTERFACE
        natiru_ui
        natiru_uiplugin
        Natiru::Core
        Natiru::Components
)
add_library(Natiru::UI ALIAS natiru_ui_bundle)
