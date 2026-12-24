# Native builds of FEBio and FEBio Studio from the submodules FEBio/ and FEBioStudio/, and the
# large libraries that change rarely and that programs built against FEBio also use: Qt and
# VTK. install/ is one prefix for such a program (sts): with install/ on its CMAKE_PREFIX_PATH,
# find_package finds each of the three in the folder named after it.
#   install/febio  FEBio: febio4, its libraries, headers, FEBioConfig.cmake
#   install/qt6    Qt, shared: a link to vcpkg_installed/arm64-osx (share/Qt6)
#   install/vtk    VTK, shared (lib/cmake/vtk-*)
#
# FEBio, FEBio Studio and VTK stay separate CMake projects (ExternalProject): FEBio and FEBio
# Studio use CMAKE_SOURCE_DIR, global definitions and output folders of their own, and FEBio
# Studio finds FEBio as an installed package (find_package(FEBio)).
#
# The other libraries come from vcpkg (vcpkg.json), installed when this project is
# configured. OpenMP comes from Homebrew's libomp, copied into the SDK and the app so neither
# loads it from Homebrew at run time.
cmake_minimum_required(VERSION 3.25)
project(febio-arm64 LANGUAGES C CXX)

include(ExternalProject)

if(NOT APPLE)
  message(FATAL_ERROR "This superbuild is written for macOS.")
endif()

set(LIBOMP_ROOT "/opt/homebrew/opt/libomp" CACHE PATH "LLVM OpenMP runtime (Homebrew libomp)")
if(NOT EXISTS "${LIBOMP_ROOT}/lib/libomp.dylib")
  message(FATAL_ERROR "No libomp in ${LIBOMP_ROOT}: brew install libomp, or set LIBOMP_ROOT.")
endif()

set(DEPS "${VCPKG_INSTALLED_DIR}/${VCPKG_TARGET_TRIPLET}")
if(NOT EXISTS "${DEPS}/include")
  message(FATAL_ERROR "vcpkg's libraries are missing (${DEPS}): configure with a preset.")
endif()

set(FEBIO_PREFIX "${CMAKE_SOURCE_DIR}/install/febio" CACHE PATH "Where the FEBio SDK is installed")
set(STUDIO_PREFIX "${CMAKE_SOURCE_DIR}/install" CACHE PATH "Where FEBioStudio.app is installed")
set(VTK_PREFIX "${CMAKE_SOURCE_DIR}/install/vtk" CACHE PATH "Where VTK is installed")

# Qt is vcpkg's (vcpkg.json), installed with the other libraries in vcpkg_installed. install/qt6
# links to it, so that install/ finds it by name and nothing else of vcpkg_installed; VTK is
# built against it through that link, so Qt has one path wherever it is loaded from.
set(QT_PREFIX "${CMAKE_SOURCE_DIR}/install/qt6")
file(RELATIVE_PATH qt_target "${CMAKE_SOURCE_DIR}/install" "${DEPS}")
file(MAKE_DIRECTORY "${CMAKE_SOURCE_DIR}/install")
file(CREATE_LINK "${qt_target}" "${QT_PREFIX}" SYMBOLIC)

set(build_args
  -G Ninja
  -DCMAKE_BUILD_TYPE=${CMAKE_BUILD_TYPE}
  -DCMAKE_OSX_ARCHITECTURES=arm64
  -DCMAKE_C_COMPILER=${CMAKE_C_COMPILER}
  -DCMAKE_CXX_COMPILER=${CMAKE_CXX_COMPILER}
)
set(common_args ${build_args}
  -DOpenMP_ROOT=${LIBOMP_ROOT}
  -DSET_DEVCOMMIT=ON
)

# ---------------------------------------------------------------------------- VTK
# Shared, against Qt (install/qt6), with the modules sts uses (its ui/CMakeLists.txt) and what
# they need; its own copies of zlib, expat, freetype and the like, renamed inside VTK. Built once:
# it is built again only when this changes.
set(vtk_modules
  CommonCore CommonDataModel CommonColor
  FiltersCore FiltersGeneral FiltersGeometry FiltersExtraction FiltersModeling FiltersSources
  RenderingCore RenderingOpenGL2 RenderingAnnotation RenderingFreeType
  InteractionStyle InteractionWidgets
  IOXML GUISupportQt)
list(TRANSFORM vtk_modules REPLACE "(.+)" "-DVTK_MODULE_ENABLE_VTK_\\1=YES" OUTPUT_VARIABLE vtk_module_args)
ExternalProject_Add(vtk
  URL https://vtk.org/files/release/9.7/VTK-9.7.3.tar.gz
  URL_HASH SHA256=2077156a0464382b36e88cf105e8ac82117ac65ea7dc317c05e70480a28df27d
  DOWNLOAD_EXTRACT_TIMESTAMP ON
  BINARY_DIR "${CMAKE_BINARY_DIR}/vtk"
  INSTALL_DIR "${VTK_PREFIX}"
  LIST_SEPARATOR |
  CMAKE_ARGS ${build_args}
    -DCMAKE_INSTALL_PREFIX=<INSTALL_DIR>
    -DCMAKE_INSTALL_NAME_DIR=@rpath
    -DCMAKE_INSTALL_RPATH=@loader_path|${QT_PREFIX}/lib
    -DBUILD_SHARED_LIBS=ON
    -DQt6_DIR=${QT_PREFIX}/share/Qt6
    -DVTK_QT_VERSION=6
    -DVTK_BUILD_ALL_MODULES=OFF
    -DVTK_GROUP_ENABLE_Imaging=DONT_WANT -DVTK_GROUP_ENABLE_MPI=DONT_WANT
    -DVTK_GROUP_ENABLE_Qt=DONT_WANT -DVTK_GROUP_ENABLE_Rendering=DONT_WANT
    -DVTK_GROUP_ENABLE_StandAlone=DONT_WANT -DVTK_GROUP_ENABLE_Views=DONT_WANT
    -DVTK_GROUP_ENABLE_Web=DONT_WANT
    ${vtk_module_args}
    -DVTK_SMP_IMPLEMENTATION_TYPE=STDThread
    -DVTK_WRAP_PYTHON=OFF -DVTK_WRAP_JAVA=OFF
    -DVTK_BUILD_TESTING=OFF -DVTK_BUILD_EXAMPLES=OFF -DVTK_BUILD_DOCUMENTATION=OFF
  USES_TERMINAL_BUILD ON
)

# ---------------------------------------------------------------------------- FEBio
# The default linear solver without MKL is Apple's Accelerate (NumCore/NumCore.cpp).
ExternalProject_Add(febio
  SOURCE_DIR "${CMAKE_SOURCE_DIR}/FEBio"
  BINARY_DIR "${CMAKE_BINARY_DIR}/febio"
  INSTALL_DIR "${FEBIO_PREFIX}"
  LIST_SEPARATOR |
  CMAKE_ARGS ${common_args}
    -DCMAKE_INSTALL_PREFIX=<INSTALL_DIR>
    -DCMAKE_INSTALL_RPATH=@loader_path/../lib|@loader_path
    -DCMAKE_BUILD_WITH_INSTALL_RPATH=ON
    -DUSE_MKL=OFF -DUSE_PDL=OFF -DUSE_HYPRE=OFF -DUSE_SUPERLU_MT=OFF -DUSE_FFTW=OFF -DUSE_LEVMAR=OFF
    -DUSE_MMG=ON -DMMG_INC=${DEPS}/include -DMMG_LIB=${DEPS}/lib/libmmg3d.a -DMMGS_LIB=${DEPS}/lib/libmmgs.a
    -DUSE_NLOPT=ON -DNLOPT_INC=${DEPS}/include -DNLOPT_LIB=${DEPS}/lib/libnlopt.a
    -DUSE_ZLIB=ON -DZLIB_INCLUDE_DIR=${DEPS}/include -DZLIB_LIBRARY_RELEASE=${DEPS}/lib/libz.a
  BUILD_ALWAYS ON
  USES_TERMINAL_BUILD ON
)
ExternalProject_Add_Step(febio relocate
  COMMENT "Copying libomp into the FEBio SDK"
  COMMAND ${CMAKE_COMMAND} -DPREFIX=<INSTALL_DIR> -DLIBOMP=${LIBOMP_ROOT}/lib/libomp.dylib
          -P "${CMAKE_SOURCE_DIR}/cmake/relocate-febio.cmake"
  DEPENDEES install
  ALWAYS ON
)

# ---------------------------------------------------------------------------- FEBio Studio
# Every optional library is named here, so FEBio Studio's own search (which looks through
# the home folder) finds nothing else. Left out: CAD import (OpenCascade, Netgen), Python
# plugins and ITK image import. PyLib includes pybind11 (and so Python.h) even when Python
# is off, so their headers are on the include path; nothing of Python is linked.
file(GLOB python_inc LIST_DIRECTORIES true "${DEPS}/include/python3*")
set(link_extra
  "-framework CoreFoundation -framework CoreServices -framework CoreMedia -framework CoreVideo"
  "-framework AudioToolbox -framework VideoToolbox -framework Security -framework SystemConfiguration"
  "${DEPS}/lib/libbz2.a ${DEPS}/lib/libz.a -liconv"
)
string(REPLACE ";" " " link_extra "${link_extra}")

# Fixes FEBio Studio needs to build here (cmake/patches/FEBioStudio), applied to the submodule
# before every build of FEBio Studio. A patch already applied is skipped, so this costs nothing,
# and the patches hold after the submodule moves to another commit or its files are checked out
# again. A patch for another branch than .gitmodules names, or one that no longer applies,
# stops the build (cmake/apply-patches.cmake).
add_custom_target(febiostudio-patches
  COMMAND ${CMAKE_COMMAND} -DROOT=${CMAKE_SOURCE_DIR} -DNAME=FEBioStudio
          -P ${CMAKE_SOURCE_DIR}/cmake/apply-patches.cmake
  VERBATIM
)

ExternalProject_Add(febiostudio
  DEPENDS febio febiostudio-patches
  SOURCE_DIR "${CMAKE_SOURCE_DIR}/FEBioStudio"
  BINARY_DIR "${CMAKE_BINARY_DIR}/febiostudio"
  LIST_SEPARATOR |
  CMAKE_ARGS ${common_args}
    # vcpkg's packages as vcpkg means them to be found (some, such as libpng's, need its
    # wrappers), from the folder this project's configure installed them in.
    -DCMAKE_TOOLCHAIN_FILE=${CMAKE_TOOLCHAIN_FILE}
    -DVCPKG_INSTALLED_DIR=${VCPKG_INSTALLED_DIR}
    -DVCPKG_TARGET_TRIPLET=${VCPKG_TARGET_TRIPLET}
    -DVCPKG_MANIFEST_INSTALL=OFF
    -DCMAKE_PREFIX_PATH=${FEBIO_PREFIX}
    -DFEBio_DIR=${FEBIO_PREFIX}/lib/cmake/FEBio
    -DQt6_DIR=${DEPS}/share/Qt6
    -DQT_6_10=ON
    -DBUILD_UPDATER=OFF -DBUILD_TESTS=OFF
    -DCAD_FEATURES=OFF -DUSE_PYTHON=OFF -DUSE_ITK=OFF
    -DUSE_TETGEN=ON -DTETGEN_INC=${DEPS}/include -DTETGEN_LIB_DIR=${DEPS}/lib
    -DUSE_MMG=ON -DMMG_INC=${DEPS}/include -DMMG_LIB_DIR=${DEPS}/lib
    -DUSE_SSH=ON -DSSH_INC=${DEPS}/include -DSSH_LIB_DIR=${DEPS}/lib -DSSL_INC=${DEPS}/include -DSSL_LIB_DIR=${DEPS}/lib
    -DMODEL_REPO=ON -DLIBZIP_INC=${DEPS}/include -DLIBZIP_LIB_DIR=${DEPS}/lib -DSQLITE_INC=${DEPS}/include -DSQLITE_LIB_DIR=${DEPS}/lib
    -DUSE_FFMPEG=ON -DUSE_NEW_FFMPEG=ON -DFFMPEG_INC=${DEPS}/include -DFFMPEG_LIB_DIR=${DEPS}/lib
    -DUSE_ZLIB=ON -DZLIB_INCLUDE_DIR=${DEPS}/include -DZLIB_LIBRARY_RELEASE=${DEPS}/lib/libz.a
    "-DCMAKE_EXE_LINKER_FLAGS=${link_extra}"
    "-DCMAKE_CXX_FLAGS=-isystem ${python_inc}"
  BUILD_ALWAYS ON
  USES_TERMINAL_BUILD ON
  INSTALL_COMMAND ${CMAKE_COMMAND}
    -DAPP=<BINARY_DIR>/bin/FEBioStudio.app -DFEBIO=${FEBIO_PREFIX} -DQT=${DEPS} -DDEST=${STUDIO_PREFIX}
    -P "${CMAKE_SOURCE_DIR}/cmake/bundle-febiostudio.cmake"
)
