qt_add_library(natiru_core STATIC)

qt_add_qml_module(natiru_core
    URI Natiru.Core
    DEPENDENCIES QtQuick
    SOURCES
        GeneratedTokens.h
        include/Natiru/Core/ComponentTokens.h
        include/Natiru/Core/Theme.h
        Theme.cpp
)

if(NATIRU_EMBED_FONTS)
    qt_add_resources(natiru_core "natiru_fonts"
        PREFIX "/natiru/fonts"
        BASE "${NATIRU_ROOT_DIR}/shared/fonts"
        FILES
            "${NATIRU_ROOT_DIR}/shared/fonts/Inter-Regular.ttf"
            "${NATIRU_ROOT_DIR}/shared/fonts/Inter-Medium.ttf"
            "${NATIRU_ROOT_DIR}/shared/fonts/JetBrainsMono-Regular.ttf"
    )
    target_compile_definitions(natiru_core PRIVATE NATIRU_EMBED_FONTS=1)
endif()

target_include_directories(natiru_core
    PUBLIC
        $<BUILD_INTERFACE:${CMAKE_CURRENT_SOURCE_DIR}/include>
    PRIVATE
        ${CMAKE_CURRENT_SOURCE_DIR}
        ${CMAKE_CURRENT_SOURCE_DIR}/include/Natiru/Core
)

target_compile_features(natiru_core PUBLIC cxx_std_17)

target_link_libraries(natiru_core
    PUBLIC
        Qt6::Quick
        Qt6::QmlIntegration
)

add_library(natiru_core_bundle INTERFACE)
target_link_libraries(natiru_core_bundle
    INTERFACE
        natiru_core
        natiru_coreplugin
)
add_library(Natiru::Core ALIAS natiru_core_bundle)
