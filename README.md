# FEBio and FEBio Studio, native on Apple silicon

FEBio's solver (`febio4`, its libraries and SDK) and FEBio Studio, built from source for
arm64 macOS. FEBio's own releases for macOS are x86_64 and run under Rosetta; these builds
do not.

| Folder | What it is |
| --- | --- |
| [FEBio/](FEBio/) | FEBio's source (submodule, `develop`). |
| [FEBioStudio/](FEBioStudio/) | FEBio Studio's source (submodule, `develop`). |
| [vcpkg/](vcpkg/) | vcpkg (submodule), for FEBio Studio's libraries ([vcpkg.json](vcpkg.json)). |
| [cmake/](cmake/) | vcpkg's triplet and the ports vcpkg lacks (TetGen, MMG); fixes to FEBio Studio (`patches/FEBioStudio`); the install scripts. |
| `install/febio` | The FEBio SDK: `bin/febio4`, `lib/*.dylib`, `include/`, `lib/cmake/FEBio`. |
| `install/FEBioStudio.app` | FEBio Studio, with `febio4` and FEBio's libraries inside. |

## Building

Prerequisites: the Xcode Command Line Tools, CMake ≥ 3.25, Ninja and Homebrew's `libomp`
(`brew install libomp`).

```sh
git submodule update --init
./vcpkg/bootstrap-vcpkg.sh -disableMetrics
cmake --preset release        # installs FEBio Studio's libraries with vcpkg
cmake --build --preset release
```

The build compiles FEBio, installs it into `install/febio`, then compiles FEBio Studio
against that install and assembles `install/FEBioStudio.app`. They are two CMake projects
built in turn (ExternalProject), not one: each uses its own top-level folders and global
settings, and FEBio Studio expects FEBio as an installed package, as any other program that
runs FEBio does.

This repository's branch is named after the branch of FEBio and FEBio Studio it follows
(`develop`, named for each in `.gitmodules`); each of its commits records the submodule commits
it builds.

Before every build of FEBio Studio, the patches in `cmake/patches/FEBioStudio` (fixes it needs
to build here) are applied to the submodule, each unless it is applied already; so `git status`
shows FEBioStudio as modified. Each patch begins with a header that git ignores:

```
Description: what it fixes and why
Branch: develop                     the FEBio Studio branch it is for
Base: ae27117b…                     the FEBio Studio commit it was made against
Bug-Introduced: eca8d6da (…)        the upstream commit that broke the build
Forwarded: no                       whether it was sent upstream
Last-Update: 2026-12-23
```

The build stops when a patch's `Branch` is not the branch `.gitmodules` follows, or when a patch
no longer applies (the message names its `Base` and the current commit): remake the patch, or
delete it once FEBio Studio has fixed the problem itself.

To move FEBio or FEBio Studio to the latest commit of its branch (named in `.gitmodules`):
`git submodule update --remote FEBio` (or `FEBioStudio`), then build and commit.

## What differs from FEBio's own builds

- **Linear solver.** Intel's MKL, and with it Pardiso, does not exist for arm64. FEBio built
  without MKL uses Apple's Accelerate sparse solver (`accelerate`) by default
  (FEBio/NumCore/NumCore.cpp). `skyline` can still be named in an input file's
  `<linear_solver>`; the solvers built on MKL (`pardiso`, `fgmres`, `cg`, …) cannot.
- **OpenMP** is LLVM's `libomp`, copied into `install/febio/lib` and the app; nothing loads it
  from Homebrew at run time.
- **Optional features.** FEBio: MMG (remeshing), NLopt (optimization), zlib. FEBio Studio:
  TetGen and MMG (meshing), libssh (remote jobs), libzip and SQLite (model repository),
  FFmpeg (movies). Left out: CAD import (OpenCascade, Netgen), Python plugins and ITK image
  import; FEBio's levmar optimizer (vcpkg builds levmar only for Windows).
- **Qt** is vcpkg's Qt 6.11, linked statically.
