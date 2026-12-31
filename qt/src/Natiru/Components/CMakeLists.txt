qt_add_library(natiru_components STATIC)

set_source_files_properties(
    Toasts.qml
    PROPERTIES
        QT_QML_SINGLETON_TYPE TRUE
)

# The interpreter resolves MicroGlyph's own enum from the module directory
set_source_files_properties(internal/MicroGlyph.qml PROPERTIES QT_RESOURCE_ALIAS MicroGlyph.qml)

set_source_files_properties(
    internal/CalendarPanel.qml
    internal/FieldChrome.qml
    internal/MicroGlyph.qml
    internal/RoundedImage.qml
    internal/ShadowFrame.qml
    internal/SpinnerArc.qml
    internal/SurfacePlate.qml
    internal/TextCaret.qml
    internal/TimeColumns.qml
    PROPERTIES
        QT_QML_INTERNAL_TYPE TRUE
)

qt_add_qml_module(natiru_components
    URI Natiru.Components
    IMPORTS
        TARGET natiru_core
    QML_FILES
        Accordion.qml
        AccordionItem.qml
        AnimatedGrid.qml
        Attachment.qml
        AttachmentGroup.qml
        Avatar.qml
        AvatarGroup.qml
        Badge.qml
        Button.qml
        ButtonGroup.qml
        ButtonGroupSeparator.qml
        ButtonGroupText.qml
        Card.qml
        Checkbox.qml
        Combobox.qml
        ConfirmDialog.qml
        DatePicker.qml
        DateRangePicker.qml
        Divider.qml
        Icon.qml
        Input.qml
        Kbd.qml
        Label.qml
        Menu.qml
        MenuItem.qml
        MenuSection.qml
        MenuSeparator.qml
        Modal.qml
        Pagination.qml
        Popover.qml
        Progress.qml
        Radio.qml
        RadioGroup.qml
        ScrollRail.qml
        Select.qml
        Sidebar.qml
        SidebarContent.qml
        SidebarFooter.qml
        SidebarGroup.qml
        SidebarHeader.qml
        SidebarItem.qml
        SidebarTrigger.qml
        ShimmerText.qml
        Skeleton.qml
        Slider.qml
        SmoothWheelHandler.qml
        Spinner.qml
        Surface.qml
        Tab.qml
        TabBar.qml
        Table.qml
        TableColumn.qml
        TextArea.qml
        Toast.qml
        ToastHost.qml
        Toasts.qml
        Toggle.qml
        Tooltip.qml
        internal/CalendarPanel.qml
        internal/FieldChrome.qml
        internal/MicroGlyph.qml
        internal/RoundedImage.qml
        internal/ShadowFrame.qml
        internal/SpinnerArc.qml
        internal/SurfacePlate.qml
        internal/TextCaret.qml
        internal/TimeColumns.qml
)


qt_add_shaders(natiru_components "natiru_component_shaders"
    BATCHABLE
    GLSL
        "100 es,120,150,300 es"
    PREFIX
        /qt/qml/Natiru/Components
    FILES
        shaders/shadow.frag
        shaders/rounded_image.frag
        shaders/skeleton_shimmer.frag
        shaders/text_shimmer.frag
        shaders/surface_plate.frag
)

target_link_libraries(natiru_components
    PUBLIC
        Qt6::Quick
        natiru_core
    PRIVATE
        Qt6::QuickShapes
)

add_library(natiru_components_bundle INTERFACE)

target_link_libraries(natiru_components_bundle
    INTERFACE
        natiru_components
        natiru_componentsplugin
        Natiru::Core
)
add_library(Natiru::Components ALIAS natiru_components_bundle)
