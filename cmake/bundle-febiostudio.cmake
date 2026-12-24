# Installs FEBioStudio.app as one self-contained bundle: the app as built, FEBio's febio4 and
# its febio.xml in Contents/MacOS (where FEBio Studio runs it from), FEBio's libraries with
# libomp and the Qt libraries it loads in Contents/Frameworks, and Qt's plugins in
# Contents/PlugIns. The other vcpkg libraries are linked statically.
#   cmake -DAPP=<built FEBioStudio.app> -DFEBIO=<sdk> -DQT=<vcpkg prefix> -DDEST=<folder>
#         -P bundle-febiostudio.cmake
set(app "${DEST}/FEBioStudio.app")
file(REMOVE_RECURSE "${app}")
file(COPY "${APP}" DESTINATION "${DEST}")
file(MAKE_DIRECTORY "${app}/Contents/Frameworks")
file(GLOB libs "${FEBIO}/lib/*.dylib")
file(COPY ${libs} DESTINATION "${app}/Contents/Frameworks")
file(COPY "${FEBIO}/bin/febio4" DESTINATION "${app}/Contents/MacOS")
# FEBio's configuration, read by FEBio Studio ($(FEBioStudioDir)/febio.xml) and by febio4
# (beside itself): Accelerate is the linear solver; MKL's Pardiso does not exist here.
file(COPY "${CMAKE_CURRENT_LIST_DIR}/febio.xml" DESTINATION "${app}/Contents/MacOS")

set(exe "${app}/Contents/MacOS/FEBioStudio")

# Qt: its plugins (the macOS platform and style, image formats, TLS, ...), found through
# qt.conf, and every Qt library the executable or a plugin loads, and those they load. Each
# library is in the bundle once, as libQt6<Name>.6.dylib, the name Qt's own libraries and
# plugins use, and everything refers to it by that name: two names for one library would load
# it twice. (FEBio Studio's build copies some Qt libraries itself, under other names.)
if(NOT IS_DIRECTORY "${QT}/Qt6/plugins")
  message(FATAL_ERROR "No Qt plugins in ${QT}/Qt6/plugins")
endif()
file(GLOB stale "${app}/Contents/Frameworks/libQt6*")
if(stale)
  file(REMOVE ${stale})
endif()
file(COPY "${QT}/Qt6/plugins/" DESTINATION "${app}/Contents/PlugIns")
file(WRITE "${app}/Contents/Resources/qt.conf" "[Paths]\nPlugins = PlugIns\n")
file(GLOB_RECURSE queue "${app}/Contents/PlugIns/*.dylib")
list(PREPEND queue "${exe}")
set(copied "")
while(queue)
  list(POP_FRONT queue f)
  execute_process(COMMAND otool -L "${f}" OUTPUT_VARIABLE deps)
  string(REGEX MATCHALL "\n\t[^\n(]*libQt6[A-Za-z]+\\.[0-9.]*dylib" refs "${deps}")
  foreach(r IN LISTS refs)
    string(STRIP "${r}" r)
    string(REGEX REPLACE ".*libQt6([A-Za-z]+)\\..*" "\\1" module "${r}")
    set(name "libQt6${module}.6.dylib")
    if(NOT r STREQUAL "@rpath/${name}")
      execute_process(COMMAND install_name_tool -change "${r}" "@rpath/${name}" "${f}")
    endif()
    if(NOT name IN_LIST copied)
      list(APPEND copied "${name}")
      set(dst "${app}/Contents/Frameworks/${name}")
      file(REAL_PATH "${QT}/lib/${name}" src)
      file(COPY_FILE "${src}" "${dst}")
      file(CHMOD "${dst}" PERMISSIONS OWNER_READ OWNER_WRITE OWNER_EXECUTE GROUP_READ GROUP_EXECUTE WORLD_READ WORLD_EXECUTE)
      execute_process(COMMAND install_name_tool -id "@rpath/${name}" "${dst}")
      list(APPEND queue "${dst}")
    endif()
  endforeach()
endwhile()
# The executable was linked against the SDK's libraries and Homebrew's libomp by path.
execute_process(COMMAND otool -L "${exe}" OUTPUT_VARIABLE deps)
string(REGEX MATCHALL "\n\t[^\n(]*libomp\\.dylib" refs "${deps}")
foreach(r IN LISTS refs)
  string(STRIP "${r}" r)
  if(NOT r MATCHES "^@rpath/")
    execute_process(COMMAND install_name_tool -change "${r}" @rpath/libomp.dylib "${exe}")
  endif()
endforeach()
# Only the bundle's own folder on the search path.
execute_process(COMMAND otool -l "${exe}" OUTPUT_VARIABLE cmds)
string(REGEX MATCHALL "cmd LC_RPATH\n[^\n]*\n *path [^ ]+" rpaths "${cmds}")
foreach(r IN LISTS rpaths)
  string(REGEX REPLACE ".*path ([^ ]+)$" "\\1" p "${r}")
  execute_process(COMMAND install_name_tool -delete_rpath "${p}" "${exe}")
endforeach()
execute_process(COMMAND install_name_tool -add_rpath @executable_path/../Frameworks "${exe}")
execute_process(COMMAND install_name_tool -add_rpath @executable_path/../Frameworks "${app}/Contents/MacOS/febio4" ERROR_QUIET)
execute_process(COMMAND codesign --force --deep --sign - "${app}" RESULT_VARIABLE rc)
if(NOT rc EQUAL 0)
  message(FATAL_ERROR "codesign failed on ${app}")
endif()
message(STATUS "Installed ${app}")
