# Applies each patch in PATCHES to the git checkout in DIR, unless it is applied already.
#   cmake -DDIR=<checkout> -DPATCHES=<a.patch;b.patch> -P apply-patches.cmake
foreach(p IN LISTS PATCHES)
  execute_process(COMMAND git -C "${DIR}" apply --reverse --check "${p}" RESULT_VARIABLE applied OUTPUT_QUIET ERROR_QUIET)
  if(NOT applied EQUAL 0)
    execute_process(COMMAND git -C "${DIR}" apply "${p}" RESULT_VARIABLE rc)
    if(NOT rc EQUAL 0)
      message(FATAL_ERROR "Patch does not apply to ${DIR}: ${p}")
    endif()
    message(STATUS "Applied ${p}")
  endif()
endforeach()
