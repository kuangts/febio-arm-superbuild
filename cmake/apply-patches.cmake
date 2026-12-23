# Applies every patch in PATCH_DIR to the git checkout in DIR, in name order, unless it is
# applied already (it then reverses cleanly). Stops with an error if a patch does not apply.
#   cmake -DDIR=<checkout> -DPATCH_DIR=<folder of *.patch> -P apply-patches.cmake
file(GLOB patches "${PATCH_DIR}/*.patch")
list(SORT patches)
foreach(p IN LISTS patches)
  execute_process(COMMAND git -C "${DIR}" apply --reverse --check "${p}" RESULT_VARIABLE applied OUTPUT_QUIET ERROR_QUIET)
  if(NOT applied EQUAL 0)
    execute_process(COMMAND git -C "${DIR}" apply "${p}" RESULT_VARIABLE rc)
    if(NOT rc EQUAL 0)
      message(FATAL_ERROR "Patch does not apply to ${DIR}: ${p}")
    endif()
    message(STATUS "Applied ${p}")
  endif()
endforeach()
