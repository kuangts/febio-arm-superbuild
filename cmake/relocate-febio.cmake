# Makes the installed FEBio SDK self-contained: libomp is copied into <PREFIX>/lib and every
# FEBio binary loads it from there (@rpath) instead of from Homebrew. Safe to run again.
#   cmake -DPREFIX=<sdk> -DLIBOMP=<libomp.dylib> -P relocate-febio.cmake
file(REAL_PATH "${LIBOMP}" omp_real)
set(omp "${PREFIX}/lib/libomp.dylib")
file(COPY_FILE "${omp_real}" "${omp}" ONLY_IF_DIFFERENT)
file(CHMOD "${omp}" PERMISSIONS OWNER_READ OWNER_WRITE GROUP_READ WORLD_READ)
execute_process(COMMAND install_name_tool -id @rpath/libomp.dylib "${omp}" ERROR_QUIET)

file(GLOB binaries "${PREFIX}/lib/*.dylib" "${PREFIX}/bin/febio4")
list(APPEND binaries "${omp}")
list(REMOVE_DUPLICATES binaries)
foreach(f IN LISTS binaries)
  execute_process(COMMAND otool -L "${f}" OUTPUT_VARIABLE deps)
  string(REGEX MATCHALL "\n\t[^\n(]*libomp\\.dylib" refs "${deps}")
  foreach(r IN LISTS refs)
    string(STRIP "${r}" r)
    if(NOT r MATCHES "^@rpath/")
      execute_process(COMMAND install_name_tool -change "${r}" @rpath/libomp.dylib "${f}")
    endif()
  endforeach()
  execute_process(COMMAND codesign --force --sign - "${f}" OUTPUT_QUIET ERROR_QUIET)
endforeach()
