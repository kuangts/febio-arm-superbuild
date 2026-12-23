vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO libigl/tetgen
    REF e05aca7df74e3f531bc35733ed87d36d437266c5
    SHA512 204038f526c3409dda6ef2b2550d41c1662b6b7b89ba58372e254370949b280d7186bd42cc396fd1debe73490a7a64205307ee804dcbead79066489d9453757d
    HEAD_REF master
)
file(COPY "${CMAKE_CURRENT_LIST_DIR}/CMakeLists.txt" DESTINATION "${SOURCE_PATH}")
vcpkg_cmake_configure(SOURCE_PATH "${SOURCE_PATH}")
vcpkg_cmake_install()
file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/include")
vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/LICENSE")
