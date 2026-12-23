qt_add_library(natiru_icons STATIC)

qt_add_qml_module(natiru_icons
    URI Natiru.Icons
    SOURCES
        include/Natiru/Icons/Lucide.h
        Lucide.cpp
)

qt_add_resources(natiru_icons "natiru_lucide_font"
    PREFIX "/natiru/icons"
    BASE "${NATIRU_ROOT_DIR}/shared/icons/lucide"
    FILES
        "${NATIRU_ROOT_DIR}/shared/icons/lucide/lucide.ttf"
)

target_include_directories(natiru_icons
    PUBLIC
        $<BUILD_INTERFACE:${CMAKE_CURRENT_SOURCE_DIR}/include>
    PRIVATE
        ${CMAKE_CURRENT_SOURCE_DIR}/include/Natiru/Icons
)

target_link_libraries(natiru_icons
    PUBLIC
        Qt6::Quick
        Qt6::QmlIntegration
        natiru_core
)

add_library(natiru_icons_bundle INTERFACE)
target_link_libraries(natiru_icons_bundle
    INTERFACE
        natiru_icons
        natiru_iconsplugin
        Natiru::Core
)
add_library(Natiru::Icons ALIAS natiru_icons_bundle)
