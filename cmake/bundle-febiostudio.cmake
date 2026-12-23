# Installs FEBioStudio.app as one self-contained bundle: the app as built, FEBio's febio4 and
# its febio.xml in Contents/MacOS (where FEBio Studio runs it from), and FEBio's libraries with
# libomp in Contents/Frameworks. Qt and the other vcpkg libraries are linked statically.
#   cmake -DAPP=<built FEBioStudio.app> -DFEBIO=<sdk> -DDEST=<folder> -P bundle-febiostudio.cmake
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
