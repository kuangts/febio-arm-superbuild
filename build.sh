#!/bin/sh
# Builds everything this repository builds (README.md), from a fresh clone or an existing one:
#   ./build.sh
# Submodules not yet checked out are fetched at the commits this repository records; one
# already checked out is left as it is (it may be on a newer commit being tried). vcpkg is
# bootstrapped the first time.
set -eu
cd "$(dirname "$0")"

git submodule status | while read -r line; do
  case "$line" in
    -*) set -- $line; git submodule update --init "$2" ;;
  esac
done

[ -x vcpkg/vcpkg ] || ./vcpkg/bootstrap-vcpkg.sh -disableMetrics

cmake --preset release
cmake --build --preset release
