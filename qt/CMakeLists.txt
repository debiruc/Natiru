add_subdirectory(src/Natiru/Core)
add_subdirectory(src/Natiru/Components)
add_subdirectory(src/Natiru)

if(NATIRU_BUILD_ICONS)
    add_subdirectory(src/Natiru/Icons)
endif()

if(NATIRU_BUILD_GALLERY AND NATIRU_BUILD_ICONS)
    add_subdirectory(gallery)
endif()
