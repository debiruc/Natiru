cmake_minimum_required(VERSION 3.21)

project(Natiru VERSION 0.1.0 LANGUAGES CXX)

if(PROJECT_IS_TOP_LEVEL AND NOT DEFINED CMAKE_CXX_STANDARD)
    set(CMAKE_CXX_STANDARD 17)
    set(CMAKE_CXX_STANDARD_REQUIRED ON)
endif()

find_package(Qt6 6.8 REQUIRED COMPONENTS Quick QuickShapes QmlIntegration ShaderTools)

qt_standard_project_setup(REQUIRES 6.8)

set(NATIRU_ROOT_DIR "${CMAKE_CURRENT_SOURCE_DIR}")

if(PROJECT_IS_TOP_LEVEL)
    set(QT_QML_OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/qml")
    if(EMSCRIPTEN)
        set(QT_QML_GENERATE_QMLLS_INI OFF)
    else()
        set(QT_QML_GENERATE_QMLLS_INI ON)
    endif()
endif()

option(NATIRU_EMBED_FONTS "Embed bundled Inter and JetBrains Mono Latin fonts" ON)
option(NATIRU_BUILD_ICONS "Build optional Natiru.Icons Lucide icon-font module" ON)
option(NATIRU_BUILD_GALLERY "Build the Natiru Qt Quick gallery application" ${PROJECT_IS_TOP_LEVEL})

add_subdirectory(qt)
