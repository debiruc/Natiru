qt_add_executable(natiru_gallery
    main.cpp
)

qt_add_qml_module(natiru_gallery
    URI NatiruGallery
    IMPORTS
        TARGET natiru_core
        TARGET natiru_components
        TARGET natiru_icons
    QML_FILES
        AccordionDemo.qml
        AnimatedGridDemo.qml
        AttachmentDemo.qml
        ButtonDemo.qml
        ButtonGroupDemo.qml
        CardBadgeDemo.qml
        DataDemo.qml
        FeedbackDemo.qml
        InputDemo.qml
        Main.qml
        OverlaysDemo.qml
        PaginationDemo.qml
        PopoverComboboxDemo.qml
        ScrollDemo.qml
        SelectDemo.qml
        SidebarDemo.qml
        SelectionDemo.qml
        SliderDateDemo.qml
        TabsDemo.qml
        TextAreaDemo.qml
        ToggleDemo.qml
)

target_link_libraries(natiru_gallery
    PRIVATE
        Qt6::Quick
        Natiru::UI
        Natiru::Icons
)

if(EMSCRIPTEN)
    find_package(Qt6 REQUIRED COMPONENTS Svg)
    target_link_libraries(natiru_gallery PRIVATE Qt6::Svg)
    qt_import_plugins(natiru_gallery INCLUDE Qt6::QSvgPlugin)

    set(NATIRU_WASM_OUTPUT_DIR "${CMAKE_BINARY_DIR}/qt/gallery")
    set_target_properties(natiru_gallery PROPERTIES
        RUNTIME_OUTPUT_DIRECTORY "${NATIRU_WASM_OUTPUT_DIR}"
        NO_WASM_DEFAULT_FILES TRUE
    )

    set(APPNAME natiru_gallery)
    set(APPEXPORTNAME natiru_gallery_entry)
    set(PRELOAD "")

    configure_file(
        "${CMAKE_CURRENT_SOURCE_DIR}/wasm/index.html"
        "${NATIRU_WASM_OUTPUT_DIR}/natiru_gallery.html"
        @ONLY
    )
    configure_file(
        "${CMAKE_CURRENT_SOURCE_DIR}/wasm/index.html"
        "${NATIRU_WASM_OUTPUT_DIR}/index.html"
        @ONLY
    )

    get_filename_component(NATIRU_QT_PREFIX "${Qt6_DIR}/../../.." ABSOLUTE)
    configure_file(
        "${NATIRU_QT_PREFIX}/plugins/platforms/qtloader.js"
        "${NATIRU_WASM_OUTPUT_DIR}/qtloader.js"
        COPYONLY
    )
endif()
