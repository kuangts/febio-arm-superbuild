# Applies the patches in cmake/patches/<NAME> to the submodule <NAME>, in name order, each
# unless it is applied already (it then reverses cleanly).
#   cmake -DROOT=<superbuild> -DNAME=<submodule> -P apply-patches.cmake
#
# Each patch begins with a header (git apply skips text before the diff):
#   Branch: the submodule branch it is for; it must be the one .gitmodules names.
#   Base:   the submodule commit it was made against, reported when it no longer applies.
set(dir "${ROOT}/${NAME}")
execute_process(COMMAND git config -f "${ROOT}/.gitmodules" "submodule.${NAME}.branch"
  OUTPUT_VARIABLE branch OUTPUT_STRIP_TRAILING_WHITESPACE)
execute_process(COMMAND git -C "${dir}" rev-parse --short HEAD
  OUTPUT_VARIABLE head OUTPUT_STRIP_TRAILING_WHITESPACE)

file(GLOB patches "${ROOT}/cmake/patches/${NAME}/*.patch")
list(SORT patches)
foreach(p IN LISTS patches)
  file(STRINGS "${p}" for_branch REGEX "^Branch: " LIMIT_COUNT 1)
  file(STRINGS "${p}" base REGEX "^Base: " LIMIT_COUNT 1)
  string(REPLACE "Branch: " "" for_branch "${for_branch}")
  string(REPLACE "Base: " "" base "${base}")
  string(SUBSTRING "${base}" 0 8 base)
  if(NOT for_branch STREQUAL branch)
    message(FATAL_ERROR "${p} is for ${NAME}'s branch '${for_branch}', but .gitmodules follows "
      "'${branch}'. Check the patch against that branch and update its Branch line, or delete it.")
  endif()

  execute_process(COMMAND git -C "${dir}" apply --reverse --check "${p}"
    RESULT_VARIABLE applied OUTPUT_QUIET ERROR_QUIET)
  if(NOT applied EQUAL 0)
    execute_process(COMMAND git -C "${dir}" apply "${p}" RESULT_VARIABLE rc)
    if(NOT rc EQUAL 0)
      message(FATAL_ERROR "${p} does not apply to ${NAME} at ${head}; it was made against "
        "${base}. Remake it against ${head}, or delete it if ${NAME} no longer needs it.")
    endif()
    message(STATUS "Applied ${p}")
  endif()
endforeach()
