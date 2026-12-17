# VKit

**Cross-platform build and delivery tool for the [VLink](https://vlink.work) workspace**

![](https://img.shields.io/badge/version-v1.0.0-informational.svg) ![](https://img.shields.io/badge/build-CMake-informational.svg) ![](https://img.shields.io/badge/license-MIT-informational.svg) ![](https://img.shields.io/badge/platform-Linux%20|%20QNX%20|%20Android%20|%20macOS%20|%20Windows-informational.svg)

English | [中文](../../README.md) · [Website](https://vlink.work) · [Changelog](CHANGELOG.md) · [License](LICENSE)

VKit is the unified build entry point for a VLink workspace. It brings multi-repo source import, cross-platform toolchains, layered components, deployment directories, and SDK / Runtime packaging into one command set across Linux / QNX / Android / macOS / Windows.

<p align="center"><img src="images/architecture.png" alt="VKit architecture" width="94%"></p>

---

## 1. Core Capabilities

| Capability | Description |
| --- | --- |
| Multi-platform build | `VKIT_PLATFORM` selects the target; VKit dispatches CMake toolchain and install prefix |
| Per-device isolation | `VKIT_DEVICE` creates a device layer; artifacts are isolated by `<platform>-<device>` |
| Layered orchestration | Components build in `thirdparty → vendor → middleware → app` order while keeping normal CMake projects |
| Single-component iteration | Use `mm` / `mmm` inside a component directory without writing build paths |
| Delivery packaging | `make` produces runtime; `make deploy_sdk` also produces SDK |

VKit does not replace CMake or act as a general package manager. It standardizes how a multi-repo, multi-platform, multi-device VLink workspace builds and ships.

Use VKit when:

- One workspace contains multiple repositories with a fixed build order.
- The same source tree must ship to multiple target platforms or device variants.
- Local single-component iteration and CI packaging should use the same entry points.

Use something lighter when:

- You only need third-party dependency versioning; Conan / vcpkg may be a better fit.
- The project is a small single-repository, single-platform CMake project.

---

## 2. Quick Start

### 2.1 Host prerequisites

The examples use Bash on Ubuntu. Ubuntu 22.04 is recommended and 20.04 is the minimum. For Windows, start with section 2.5.

```bash
sudo apt-get -y install \
    git git-lfs \
    autoconf automake tclsh \
    build-essential ninja-build \
    ccache rsync \
    python3 openjdk-17-jdk \
    doxygen graphviz
```

VKit selects tools by **host**, including when cross-compiling.

| Host | Main tools included |
| --- | --- |
| Linux x86_64 / AArch64 | CMake, ripvcs, protoc, flatc, fastddsgen |
| macOS Intel / Apple Silicon | ripvcs |
| Windows x86_64 | CMake, GNU Make, ripvcs, protoc, flatc |

Install any missing tools your components need. fastddsgen requires Java. For code checks and debugging, install clang-tidy and GDB respectively. On macOS, install the Xcode Command Line Tools first.

VKit uses `ripvcs` first. You only need the `vcs` command if `ripvcs` is unavailable. On Ubuntu, you can install the fallback in a Python virtual environment.

```bash
sudo apt-get install -y python3-venv
python3 -m venv ~/.venvs/vkit
source ~/.venvs/vkit/bin/activate
python -m pip install vcs2l
```

### 2.2 Pull source

Set `VKIT_URL` to the VKit repository URL, then run the following commands.

```bash
git clone "$VKIT_URL" vkit
cd vkit
```

Choose one set of manifests in the repository root. Both sets import `setup`, `prebuilt`, `prebuilt-private`, and `thirdparty`. They differ in the middleware repositories.

| Use case | Check URLs and branches in | Middleware | Import command |
| --- | --- | --- | --- |
| Starting from scratch | `repos/full/*.repos` | vlink, vmsgs | `make import_full` |
| Existing `middleware/vlink/` | `repos/dev/*.repos` | vmsgs | `make import_dev` |

You can also use `make import full` or `make import dev`. Running `make import` alone fails because the set name is required.

### 2.3 Select target platform

When `VKIT_PLATFORM` is unset or set to `auto`, the first matching row determines the target.

| Variables set | Selected target |
| --- | --- |
| `QNX_HOST` and `QNX_TARGET` | `qnx-aarch64` |
| `ANDROID_NDK` | `android-aarch64` |
| `CROSS_COMPILE_PREFIX` | `linux-aarch64` |
| None of the above | Host platform |

**When switching targets, set the platform explicitly and source the setup script again.** An initialized shell retains the previous platform. Setting only `CC` and `CXX` does not select a target. Use a separate shell for each target when possible.

For a native build, continue to section 2.4. The following example is only for cross-compiling to Linux AArch64 with the matching compilers installed.

```bash
export VKIT_PLATFORM=linux-aarch64
export CROSS_COMPILE_PREFIX=aarch64-linux-gnu-
```

For QNX, source the SDP environment script first. For Android, point `ANDROID_NDK` at the NDK root. For the x86_64 variants, explicitly set `VKIT_PLATFORM=qnx-x86_64` or `VKIT_PLATFORM=android-x86_64`.

### 2.4 Build

```bash
source vkit-setup.sh
make
```

The default build produces a runtime package. To also produce an SDK, run the command below. It packages the current installation, so rebuild first if the sources have changed.

```bash
make deploy_sdk
```

### 2.5 Windows quick start

Install Git, Git LFS, and the Visual Studio C++ tools. Open an **x64 Native Tools Command Prompt**, change to the VKit root, and check the manifests as described in section 2.2. This example uses the `full` set.

```bat
set "PATH=%CD%\tools\win32-x86_64\bin;%PATH%"
call win32-vkit-setup.bat
make import_full
make install
```

The batch script targets `win32-x86_64`. To select a device, run `set "VKIT_DEVICE=mydev"` first. Interactive cmd sessions expose `mm`, `mmm`, `llcfg`, and the layer build macros. In another batch script, call the entry point explicitly from the component directory, for example `call ..\..\win32-vkit-setup.bat :mmm` from `middleware\vlink`.

`make`, `make deploy`, and `make deploy_sdk` require a deployment environment. VKit checks `deploy\vkit-deploy.cmd` and then `deploy\vkit-deploy.bat`. The first available script handles delivery. Otherwise, install Git for Windows. VKit looks for Bash on PATH, skips common WSL system launchers, then checks for `bin\bash.exe` relative to Git if needed.

---

## 3. Workspace Model

### 3.1 Platform, device, and directories

`VKIT_PLATFORM` is the target platform, such as `linux-aarch64`. `VKIT_DEVICE` is an optional device layer, such as `myecu`.

Both form `VKIT_DEVICE_PLATFORM`, which isolates artifacts:

```text
build/<DEVICE_PLATFORM>/
prebuilt/<DEVICE_PLATFORM>/
prebuilt-private/<DEVICE_PLATFORM>/
packup/<DEVICE_PLATFORM>/
```

For example, `VKIT_PLATFORM=linux-aarch64` and `VKIT_DEVICE=myecu` produce `linux-aarch64-myecu`. Without a device, the directory name is the platform. These paths cover VKit-managed output. Makefile components that build in the source tree need to isolate their own intermediate files.

### 3.2 Build pipeline

<p align="center"><img src="images/build-pipeline.png" alt="Build pipeline" width="100%"></p>

| Layer | Command | Config |
| --- | --- | --- |
| thirdparty | `mm_thirdparty` | `thirdparty.cfg` |
| vendor | `mm_vendor` | `vendor.cfg` |
| middleware | `mm_middleware` | `middleware.cfg` |
| app | `mm_app` | `app.cfg` |

Each `.cfg` record names one component. The first semicolon separates the workspace-relative path from the build arguments. You can omit it when there are no arguments. End a continued line with `\` and no trailing spaces.

```cfg
middleware/my-component; \
    -DBUILD_SHARED_LIBS=ON \
    -DMY_FEATURE=ON \
    -DMY_LIST=a;b
```

Lines beginning with `#`, `;`, or `//` are skipped. Put comments on their own lines. For portable configurations, prefer argument values without spaces.

### 3.3 Artifact types

| Artifact | Description |
| --- | --- |
| `prebuilt/<DEVICE_PLATFORM>/` | Public installation tree used as packaging input |
| `prebuilt-private/<DEVICE_PLATFORM>/` | Private installation tree for compilation, linking, and tools |
| `packup/vkit-<DEVICE_PLATFORM>-runtime.tgz` | Runtime for the target device |
| `packup/vkit-<DEVICE_PLATFORM>-sdk.tgz` | SDK for downstream development |

`packup/<DEVICE_PLATFORM>/` is the staging directory. The default packager puts runtime files directly under the extracted runtime root. The SDK root contains `cmake/`, `host/`, and `target/`. Cross-development still requires the appropriate target toolchain.

### 3.4 Public and private install prefixes

| Prefix | Purpose | In runtime |
| --- | --- | --- |
| `prebuilt/<DEVICE_PLATFORM>/` | Executables, shared libraries, configs, and resources | Filtered by the packaging rules |
| `prebuilt-private/<DEVICE_PLATFORM>/` | Static libraries, headers, and internal tools | The tree is excluded by default |

Install build-only dependencies into the private prefix. When present, the deploy script copies `iox-roudi`, `iox-introspection-client`, and `fast-discovery-server` into the public `bin/`. The first two enter the default runtime package. [vkit.ignore](../../deploy/vkit.ignore) excludes the last one. The SDK does not automatically include all private dependencies either.

### 3.5 Using the packages

These examples use Linux x86_64 packages without a device suffix. Run each block in a separate Bash session from the directory containing the corresponding archive.

**Load the runtime on the target**

```bash
tar -xzf vkit-linux-x86_64-runtime.tgz
source vkit-linux-x86_64-runtime/vkit-runtime-setup.sh
```

**Load the SDK on the development host**

```bash
tar -xzf vkit-linux-x86_64-sdk.tgz
source vkit-linux-x86_64-sdk/vkit-sdk-setup.sh
```

The SDK script sets `CMAKE_TOOLCHAIN_FILE` for downstream CMake projects. Source both setup scripts in their respective shells.

---

## 4. Daily Commands

### 4.1 Single-component build

Source the environment at the workspace root, then enter the component directory. This example inspects and uses the VLink configuration.

```bash
source vkit-setup.sh
cd middleware/vlink
llcfg
mmm
```

| Command | Behavior |
| --- | --- |
| `llcfg` | Show the configuration arguments for this component |
| `mmm` | Build with the configured arguments and any additional command-line options |
| `mm -DENABLE_VIEWER=ON` | Pass options directly to CMake without reading the component’s configuration record |
| `mm --target <name>` / `mmm --target <name>` | Build a named CMake target and skip automatic installation. Use a target defined by the project |
| `mm clean` | Clean the component build directory and keep files installed by CMake |
| `mm dclean` | Uninstall files listed in the install manifest, if present, then clean the build directory |
| `mmc` / `mmmc` | Run clang-tidy during C++ compilation with `mm` / `mmm` |
| `mmc fix` / `mmmc fix` | Allow clang-tidy to edit source files. Review the diff afterward |
| `rdb` | Launch GDB. QNX uses the architecture-specific debugger and Linux ARM64 prefers the cross GDB when available |

`vkit-setup.sh` provides `mmc`, `mmmc`, and `rdb`. For a single component, put configuration options before `--target`. Batch builds reuse the existing cache. After editing a `.cfg` file, run `mm clean` in the affected component directory before rebuilding. **Omitting an option does not clear its cached value.** To undo the example above, run `mm -DENABLE_VIEWER=OFF`. With Ninja, use `mm --target <name> -- -v` to see commands for that target. Arguments after `--` go directly to the build tool and also skip automatic installation. When switching compilers or generators, run `mm clean` before reconfiguring.

### 4.2 Batch build

Choose one layer or run `mm_all` for all layers. The latter is equivalent to `make install`.

```bash
mm_thirdparty
mm_vendor
mm_middleware
mm_app
mm_all
```

### 4.3 Make entries

| Command | Use |
| --- | --- |
| `make` | Build, install, and deploy. Produces a runtime package by default |
| `make install` | Build components and run installation for CMake projects. Skips deployment and packaging |
| `make deploy` | Deploy from the existing installation and produce a runtime package by default |
| `make deploy_sdk` | Deploy from the existing installation with SDK packaging enabled |
| `make import_full` / `make import_dev` | Import repositories from the selected manifests in section 2.2 |
| `make pull` | Update existing workspace repositories |
| `make clean` | Clean existing components listed in the active configuration. Other build directories may remain |
| `make dclean` | Clear the build, public and private installation, and staging directories for the current platform and device |
| `make aclean` | Clear build, installation, and packaging outputs for every platform and device |

Switching devices usually requires no cleanup. **Back up local changes before a deep clean.** `make rclean` also tries to clean and restore files for the current platform and device in the prebuilt Git repositories. The Bash entry point removes the corresponding archives on `dclean` and `rclean`. The Windows batch entry point leaves the archives in the root of `packup`. On Windows, `aclean` removes the entire prebuilt directories, including their Git metadata.

---

## 5. Onboarding and Customization

### 5.1 Add a component

Register the repository in `repos/<dev|full>/<layer>.repos`:

```yaml
repositories:
  middleware/my-component:
    type: git
    url: <git-url>
    version: <branch-or-tag>
```

Add the build entry to `config/<platform>/<layer>.cfg`:

```cfg
middleware/my-component; -DBUILD_SHARED_LIBS=ON
```

VKit selects the first matching entry point below. CMake components should provide install rules. Script and Makefile components handle their own arguments and installation.

| Entry point | Search order |
| --- | --- |
| Bash / Zsh | `CMakeLists.txt` → `cmake/CMakeLists.txt` → `build.sh` → `Makefile` |
| Windows batch | `CMakeLists.txt` → `cmake/CMakeLists.txt` → `build.cmd` → `build.bat` → `Makefile` |

### 5.2 Add a link-only dependency

Dependencies that are only needed for compile or link time can explicitly install into the private prefix:

```cfg
thirdparty/my-headers; -DENABLE_INSTALL_PRIVATE=ON -DBUILD_SHARED_LIBS=OFF
```

These dependencies remain searchable by later components but do not enter deployment packages by default. This is suitable for header-only libraries, static libraries, and build-time tools.

### 5.3 Add a device layer

Work from the workspace root. Set `EDITOR` to an available editor and check that the cross compilers used in this example are installed.

```bash
mkdir -p config/linux-aarch64-mydev
cp config/linux-aarch64/middleware.cfg config/linux-aarch64-mydev/
$EDITOR config/linux-aarch64-mydev/middleware.cfg

export VKIT_PLATFORM=linux-aarch64
export VKIT_DEVICE=mydev
export CROSS_COMPILE_PREFIX=aarch64-linux-gnu-
source vkit-setup.sh
make
```

Replace the example prefix with the prefix of your installed toolchain. VKit resolves each file separately. If the device directory lacks `thirdparty.cfg`, VKit uses the platform copy. A device file replaces the entire platform file, and an empty file disables that layer. This example uses the output directory name `linux-aarch64-mydev`.

### 5.4 External toolchain

Use an external toolchain script for OE / Yocto / vendor SDKs. Recommended location:

```text
~/vkit-toolchains/<name>/<name>_setup.sh
```

For example, save the following in `~/vkit-toolchains/myoe/myoe_setup.sh` and adjust the SDK paths.

```bash
export OE_CMAKE_TOOLCHAIN_FILE=/opt/myoe/cmake-toolchain.cmake
export SYSROOT=/opt/myoe/sysroot
export CC=$SYSROOT/usr/bin/aarch64-poky-linux-gcc
export CXX=$SYSROOT/usr/bin/aarch64-poky-linux-g++
export VKIT_PLATFORM=linux-aarch64
```

Use it:

```bash
source vkit-setup.sh myoe
make
```

### 5.5 Add a new platform or architecture

When the target is outside the existing platform matrix, add it in this order:

1. Add a `VKIT_PLATFORM` dispatch branch in `cmake/toolchain.cmake`.
2. Add the matching toolchain file under `cmake/<os>/`.
3. Copy `config/<platform>/` from the closest existing platform and keep the layers/components that should build.
4. Set `VKIT_PLATFORM=<new-platform>` and run `make` to verify.

Prefer reusing existing component CMake projects. Platform differences should not force component directory layout changes.

---

## 6. Reference

### 6.1 Platform matrix

| Target | Compiler | Required env |
| --- | --- | --- |
| `linux-x86_64` | system `gcc/g++` or `CC` / `CXX` | - |
| `linux-aarch64` | Native compiler or AArch64 cross toolchain | None for native builds. For cross builds, use `CROSS_COMPILE_PREFIX`, the relevant `CC` / `CXX`, or an external toolchain |
| `qnx-aarch64` / `qnx-x86_64` | `qcc` / `q++` | `QNX_HOST` + `QNX_TARGET` |
| `android-aarch64` / `android-x86_64` | NDK clang | `ANDROID_NDK` |
| `darwin-arm64` / `darwin-x86_64` | AppleClang | - |
| `win32-x86_64` | MSVC | Use an initialized x64 developer command prompt. See section 2.5 |

For Linux AArch64 cross builds using both C and C++, specify both compilers. Use `readelf -h` to verify the architecture of the built artifacts.

### 6.2 Common environment variables

| Variable | Description |
| --- | --- |
| `VKIT_PLATFORM` | Target platform |
| `VKIT_DEVICE` | Device layer |
| `VKIT_DEVICE_PLATFORM` | Artifact directory name derived from platform and device |
| `VKIT_DEBUG=1` | Select Debug. Set before the first configuration for single-config generators |
| `VKIT_STRIP=1` | Strip during CMake installation |
| `VKIT_DISABLE_CCACHE=1` | Disable VKit’s ccache integration |
| `VKIT_PACKUP_RUNTIME` / `VKIT_PACKUP_SDK` | The default packager uses `1` for on and `0` for off. Defaults are `1` and `0`, respectively |
| `VKIT_BUILD_CPU_CORE` | Component build parallelism. Use `make -j4` with the Bash entry point or `set "VKIT_BUILD_CPU_CORE=4"` in Windows cmd |
| `VKIT_SBAR_DISABLE=1` | Disable the interactive Bash / Zsh build status bar |
| `VKIT_MIDDLEWARE_RELWITHDEBINFO=1` / `VKIT_APP_RELWITHDEBINFO=1` | Append `-DCMAKE_BUILD_TYPE=RelWithDebInfo` during batch builds of the corresponding layer |
| `CROSS_COMPILE_PREFIX` | linux-aarch64 compiler prefix |
| `QNX_HOST` / `QNX_TARGET` | QNX SDP paths |
| `ANDROID_NDK` | Android NDK path |
| `OE_CMAKE_TOOLCHAIN_FILE` | External CMake toolchain |

---

## 7. Troubleshooting

| Symptom | Suggestion |
| --- | --- |
| Options do not take effect | Check `llcfg` and the component’s `CMakeCache.txt`. Set the value explicitly or run `mm clean` followed by `mmm` to restore configured defaults |
| Wrong architecture after switching devices or compilers | Set `VKIT_PLATFORM` explicitly, source the environment again, and check the compiler and cache. To remove old installed files, review the manifest before running `mm dclean` |
| All components show Skipped | Check repository imports and device overrides. If there are no buildable components in the entire batch, `make install` fails |
| Platform config cannot be found | Check whether `VKIT_PLATFORM` has a matching `config/<platform>/` |
| QNX or Android toolchain is not detected | Check `QNX_HOST` / `QNX_TARGET` or `ANDROID_NDK` in the current shell |
| Need to confirm the current component options | Run `llcfg` inside the component directory |
| Need the full build command | Run `mm -DCMAKE_VERBOSE_MAKEFILE=ON` and explicitly set it to `OFF` afterward |
| Environment looks uninitialized | Run `source vkit-setup.sh` again, then check `VKIT_PLATFORM` and `VKIT_DEVICE_PLATFORM` |

---

## License

This project is licensed under the [MIT License](LICENSE).
