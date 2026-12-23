vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO MmgTools/mmg
    REF v5.8.0
    SHA512 0b4da9dba661fe18e1aa716eed186fc98016ff5ef7f424808e739cc88d96ce23ac8cb448418d7c6e5566d7624dacbde409fb6d216d19e20ca28302df96404302
    HEAD_REF develop
)
vcpkg_cmake_configure(
    SOURCE_PATH "${SOURCE_PATH}"
    OPTIONS
        -DBUILD_SHARED_LIBS=OFF
        -DLIBMMG2D_STATIC=ON -DLIBMMG2D_SHARED=OFF
        -DLIBMMGS_STATIC=ON -DLIBMMGS_SHARED=OFF
        -DLIBMMG3D_STATIC=ON -DLIBMMG3D_SHARED=OFF
        -DLIBMMG_STATIC=ON -DLIBMMG_SHARED=OFF
        -DBUILD_TESTING=OFF
        -DUSE_SCOTCH=OFF -DUSE_VTK=OFF -DUSE_ELAS=OFF
        -DMMG_INSTALL_PRIVATE_HEADERS=OFF
)
vcpkg_cmake_install()
# MMG's CMake package files and the command-line programs are not needed.
file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/include" "${CURRENT_PACKAGES_DIR}/debug/share"
     "${CURRENT_PACKAGES_DIR}/bin" "${CURRENT_PACKAGES_DIR}/debug/bin" "${CURRENT_PACKAGES_DIR}/lib/cmake"
     "${CURRENT_PACKAGES_DIR}/debug/lib/cmake")
vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/LICENSE")
