cmake_minimum_required(VERSION 3.21...3.24)
project(NatiruConsumer LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
find_package(Qt6 6.8 REQUIRED COMPONENTS Quick QuickShapes)
qt_standard_project_setup(REQUIRES 6.8)
set(QT_QML_OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/qml")

include(FetchContent)
set(NATIRU_ARCHIVE "" CACHE FILEPATH "Path to the Qt source archive")
if(NOT EXISTS "${NATIRU_ARCHIVE}.sha256")
    message(FATAL_ERROR "Pass -DNATIRU_ARCHIVE=<local archive> with a .sha256 file alongside it")
endif()
file(STRINGS "${NATIRU_ARCHIVE}.sha256" checksum LIMIT_COUNT 1)
string(REGEX MATCH "^[0-9a-fA-F]+" sha256 "${checksum}")
FetchContent_Declare(Natiru
    URL "${NATIRU_ARCHIVE}"
    URL_HASH "SHA256=${sha256}"
)
FetchContent_MakeAvailable(Natiru)
if(TARGET natiru_gallery)
    message(FATAL_ERROR "Natiru should not build its gallery as a dependency")
endif()

qt_add_executable(natiru_consumer main.cpp)
qt_add_qml_module(natiru_consumer
    URI NatiruConsumer
    QML_FILES Main.qml
)
target_link_libraries(natiru_consumer PRIVATE Qt6::Quick Natiru::UI)

enable_testing()
add_test(NAME load_button COMMAND natiru_consumer)
set_tests_properties(load_button PROPERTIES
    ENVIRONMENT "QT_QPA_PLATFORM=offscreen;QT_QPA_FONTDIR=${natiru_SOURCE_DIR}/shared/fonts"
)
