# FEBio and FEBio Studio, native on Apple silicon

FEBio's solver (`febio4`, its libraries and SDK) and FEBio Studio, built from source for
arm64 macOS. FEBio's own releases for macOS are x86_64 and run under Rosetta; these builds
do not.

It is also the stable base of programs that run FEBio, such as sts: besides FEBio's SDK it
installs Qt and VTK as shared libraries, which change rarely and take most of the time a build
of such a program's libraries does. Those programs then build only their own, small libraries.

| Folder | What it is |
| --- | --- |
| [FEBio/](FEBio/) | FEBio's source (submodule, `develop`). |
| [FEBioStudio/](FEBioStudio/) | FEBio Studio's source (submodule, `develop`). |
| [vcpkg/](vcpkg/) | vcpkg (submodule), for FEBio Studio's libraries ([vcpkg.json](vcpkg.json)). |
| [cmake/](cmake/) | vcpkg's triplet and the ports vcpkg lacks (TetGen, MMG); fixes to FEBio Studio (`patches/FEBioStudio`); the install scripts. |
| `vcpkg_installed/arm64-osx` | vcpkg's libraries; Qt among them, shared. |
| `install/febio` | The FEBio SDK: `bin/febio4`, `lib/*.dylib`, `include/`, `lib/cmake/FEBio`. |
| `install/qt6` | A link to `vcpkg_installed/arm64-osx`, where Qt is (`share/Qt6`). |
| `install/vtk` | VTK 9.7, shared, built against that Qt. |
| `install/FEBioStudio.app` | FEBio Studio, with `febio4`, FEBio's libraries and Qt inside. |

A program that builds against FEBio, Qt and VTK puts `install/` on its `CMAKE_PREFIX_PATH`
and nothing else: `find_package(FEBio)`, `find_package(Qt6)` and `find_package(VTK)` each
find the folder named after the package, and nothing of vcpkg's other libraries.

## Building

Prerequisites: the Xcode Command Line Tools, CMake ≥ 3.25, Ninja and Homebrew's `libomp`
(`brew install libomp`).

```sh
git clone --recurse-submodules <this repository> febio
cd febio
git checkout develop
./build.sh
```

[build.sh](build.sh) checks out the submodules that are missing (at the commits this
repository records; one already checked out is left as it is), bootstraps vcpkg the first
time, then runs `cmake --preset release` and `cmake --build --preset release`. Run it again
after any change; it rebuilds only what needs it.

Configuring installs the libraries in [vcpkg.json](vcpkg.json), Qt among them. The build
compiles FEBio and installs it into `install/febio`, then compiles FEBio Studio against that
install and assembles `install/FEBioStudio.app`; separately, it compiles VTK against Qt and
installs it into `install/vtk`. They are separate CMake projects (ExternalProject), not one:
FEBio and FEBio Studio use their own top-level folders and global settings, and FEBio Studio
expects FEBio as an installed package, as any other program that runs FEBio does. FEBio and
FEBio Studio are compiled again at every build; VTK only when its settings change.

VTK has the modules sts uses (its `ui/CMakeLists.txt`) and what they need; a program that
needs another adds it to `vtk_modules` in [CMakeLists.txt](CMakeLists.txt).

Programs built against this base load its libraries from here: rebuilding it (a new FEBio, a
new Qt from a new vcpkg, a major macOS update) changes them for those programs too, which
then build again against it. A minor update of macOS or of the Command Line Tools does not
call for rebuilding it.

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
- **Qt** is vcpkg's Qt 6.11, shared; the app carries the Qt libraries it loads and Qt's
  plugins.
