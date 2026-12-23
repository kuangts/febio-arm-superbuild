# Standard arm64-osx triplet, plus one option for Qt modules: with only the Command Line
# Tools installed (no Xcode.app), Qt cannot read an Xcode version and refuses to configure.
set(VCPKG_TARGET_ARCHITECTURE arm64)
set(VCPKG_CRT_LINKAGE dynamic)
set(VCPKG_LIBRARY_LINKAGE static)
set(VCPKG_CMAKE_SYSTEM_NAME Darwin)
set(VCPKG_OSX_ARCHITECTURES arm64)

if(PORT MATCHES "^qt")
  list(APPEND VCPKG_CMAKE_CONFIGURE_OPTIONS -DQT_NO_XCODE_MIN_VERSION_CHECK=ON)
endif()
