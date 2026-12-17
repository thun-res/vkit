# VKit

**面向 [VLink](https://vlink.work) workspace 的跨平台构建与交付工具**

![](https://img.shields.io/badge/version-v1.0.0-informational.svg) ![](https://img.shields.io/badge/build-CMake-informational.svg) ![](https://img.shields.io/badge/license-MIT-informational.svg) ![](https://img.shields.io/badge/platform-Linux%20|%20QNX%20|%20Android%20|%20macOS%20|%20Windows-informational.svg)

[English](tools/doc/README.en_us.md) | 中文 · [官方网站](https://vlink.work) · [变更日志](tools/doc/CHANGELOG.md) · [许可证](tools/doc/LICENSE)

VKit 是 VLink workspace 的统一构建入口。它把多仓库源码、跨平台工具链、分层组件、部署目录和 SDK / Runtime 包装在一套命令里，让 VLink 及其依赖在 Linux / QNX / Android / macOS / Windows 上保持一致的构建与交付方式。

<p align="center"><img src="tools/doc/images/architecture.png" alt="VKit 架构总览" width="94%"></p>

---

## 1. 核心能力

| 能力 | 说明 |
| --- | --- |
| 多平台构建 | 通过 `VKIT_PLATFORM` 选择目标平台，VKit 负责派发 CMake toolchain 和安装前缀 |
| 多设备隔离 | 通过 `VKIT_DEVICE` 派生设备层，同一 workspace 可并行维护多套设备产物 |
| 分层组件编排 | 按 `thirdparty → vendor → middleware → app` 顺序构建，组件仍保持原生 CMake 工程 |
| 单组件迭代 | 进入组件目录后用 `mm` / `mmm` 快速构建，不需要手写 build 路径 |
| 交付打包 | `make` 默认产 runtime 包，`make deploy_sdk` 额外产 SDK 包 |

VKit 不替代 CMake，也不主打通用依赖管理。它关注的是 VLink 这类多仓库、多平台、多设备工程如何稳定构建和交付。

适合使用 VKit 的场景：

- 一个 workspace 下有多个仓库，且组件之间存在固定构建顺序。
- 同一套代码需要面向多个目标平台或多个设备配置交付。
- 既要支持本地单组件迭代，也要让 CI 使用同一套入口产出 runtime / SDK 包。

不必使用 VKit 的场景：

- 只需要管理第三方库版本，优先考虑 Conan / vcpkg。
- 单仓库、单平台的小项目，直接使用 CMake 会更轻量。

---

## 2. 快速开始

### 2.1 主机依赖

以下示例使用 Ubuntu 和 Bash，推荐 Ubuntu 22.04，最低 Ubuntu 20.04。Windows 用户请直接看第 2.5 节。

```bash
sudo apt-get -y install \
    git git-lfs \
    autoconf automake tclsh \
    build-essential ninja-build \
    ccache rsync \
    python3 openjdk-17-jdk \
    doxygen graphviz
```

VKit 按**主机**选择工具目录，交叉编译时也使用主机工具。

| 主机 | 仓库提供的主要工具 |
| --- | --- |
| Linux x86_64 / AArch64 | CMake、ripvcs、protoc、flatc、fastddsgen |
| macOS Intel / Apple Silicon | ripvcs |
| Windows x86_64 | CMake、GNU Make、ripvcs、protoc、flatc |

按组件需要补齐缺少的工具。fastddsgen 需要 Java，代码检查和调试分别需要 clang-tidy 和 GDB。macOS 请先安装 Xcode 命令行工具。

优先使用 `ripvcs`。仅当它不可用时，才需要提供 `vcs` 命令。Ubuntu 上可以在 Python 虚拟环境中安装备用工具。

```bash
sudo apt-get install -y python3-venv
python3 -m venv ~/.venvs/vkit
source ~/.venvs/vkit/bin/activate
python -m pip install vcs2l
```

### 2.2 拉取源码

将 `VKIT_URL` 设为 VKit 的仓库地址后执行以下命令。

```bash
git clone "$VKIT_URL" vkit
cd vkit
```

在仓库根目录选择一套清单。两套都会导入 `setup`、`prebuilt`、`prebuilt-private` 和 `thirdparty`。区别在于中间件仓库。

| 场景 | 先检查仓库地址与分支 | 中间件 | 导入命令 |
| --- | --- | --- | --- |
| 从零开始 | `repos/full/*.repos` | vlink、vmsgs | `make import_full` |
| 本地已有 `middleware/vlink/` | `repos/dev/*.repos` | vmsgs | `make import_dev` |

也可以用 `make import full` 或 `make import dev`。单独执行 `make import` 会因缺少集合名而失败。

### 2.3 选择目标平台

仅当 `VKIT_PLATFORM` 未设置或为 `auto` 时，脚本才按下表从上到下选择第一个满足条件的目标。

| 已设置的变量 | 自动选择 |
| --- | --- |
| `QNX_HOST` 和 `QNX_TARGET` | `qnx-aarch64` |
| `ANDROID_NDK` | `android-aarch64` |
| `CROSS_COMPILE_PREFIX` | `linux-aarch64` |
| 以上均未设置 | 主机平台 |

**切换目标时请显式设置平台，再重新加载环境。** 已初始化的终端会保留原平台。仅设置 `CC` 和 `CXX` 不会触发自动选择。建议每个目标使用独立终端。

本机编译可以直接进入第 2.4 节。以下示例仅用于已安装对应交叉编译器的 Linux AArch64 交叉编译。

```bash
export VKIT_PLATFORM=linux-aarch64
export CROSS_COMPILE_PREFIX=aarch64-linux-gnu-
```

QNX 需先加载 SDP 环境脚本，Android 需将 `ANDROID_NDK` 指向 NDK 根目录。构建对应的 x86_64 目标时，显式设置 `VKIT_PLATFORM=qnx-x86_64` 或 `VKIT_PLATFORM=android-x86_64`。

### 2.4 构建

```bash
source vkit-setup.sh
make
```

默认生成 runtime 包。要额外生成 SDK 包，执行以下命令。它会打包现有安装目录，源码有变化时请先重新构建。

```bash
make deploy_sdk
```

### 2.5 Windows 快速开始

安装 Git、Git LFS 和 Visual Studio C++ 工具链。在 **x64 Native Tools Command Prompt** 中进入 VKit 根目录，按第 2.2 节检查清单。以下示例使用 `full` 集合。

```bat
set "PATH=%CD%\tools\win32-x86_64\bin;%PATH%"
call win32-vkit-setup.bat
make import_full
make install
```

批处理固定构建 `win32-x86_64`。选择设备时先运行 `set "VKIT_DEVICE=mydev"`。交互式 cmd 支持 `mm`、`mmm`、`llcfg` 和各层构建宏。在其他批处理脚本中，从组件目录显式调用入口，例如在 `middleware\vlink` 下运行 `call ..\..\win32-vkit-setup.bat :mmm`。

`make`、`make deploy` 和 `make deploy_sdk` 需要部署环境。VKit 依次查找 `deploy\vkit-deploy.cmd` 和 `deploy\vkit-deploy.bat`，存在时由该脚本负责交付。否则请安装 Git for Windows。VKit 在 PATH 中查找 Bash，跳过常见的 WSL 系统入口，找不到时再检查 Git 安装目录下的 `bin\bash.exe`。

---

## 3. 工作区模型

### 3.1 平台、设备与目录

`VKIT_PLATFORM` 表示目标平台，例如 `linux-aarch64`。`VKIT_DEVICE` 表示可选设备层，例如 `myecu`。

两者组合得到 `VKIT_DEVICE_PLATFORM`，并用于隔离产物：

```text
build/<DEVICE_PLATFORM>/
prebuilt/<DEVICE_PLATFORM>/
prebuilt-private/<DEVICE_PLATFORM>/
packup/<DEVICE_PLATFORM>/
```

例如，`VKIT_PLATFORM=linux-aarch64` 和 `VKIT_DEVICE=myecu` 对应 `linux-aarch64-myecu`。设备名为空时直接使用平台名。以上是 VKit 管理的目录。自定义 Makefile 在源码目录构建时，组件需要自行隔离中间文件。

### 3.2 构建流水线

<p align="center"><img src="tools/doc/images/build-pipeline.png" alt="编译流水线" width="100%"></p>

| 层 | 命令 | 配置文件 |
| --- | --- | --- |
| thirdparty | `mm_thirdparty` | `thirdparty.cfg` |
| vendor | `mm_vendor` | `vendor.cfg` |
| middleware | `mm_middleware` | `middleware.cfg` |
| app | `mm_app` | `app.cfg` |

每条 `.cfg` 记录指定一个组件。第一个分号前是相对工作区根目录的路径，后面是构建参数。没有参数时可省略分号。用行尾的 `\` 续行，反斜杠后不要留空格。

```cfg
middleware/my-component; \
    -DBUILD_SHARED_LIBS=ON \
    -DMY_FEATURE=ON \
    -DMY_LIST=a;b
```

以 `#`、`;` 或 `//` 开头的行会被跳过。请把注释放在单独一行。跨平台配置尽量使用不含空格的参数值。

### 3.3 产物类型

| 产物 | 说明 |
| --- | --- |
| `prebuilt/<DEVICE_PLATFORM>/` | 公有安装目录，部署时从中筛选文件 |
| `prebuilt-private/<DEVICE_PLATFORM>/` | 私有安装目录，供编译、链接或工具调用 |
| `packup/vkit-<DEVICE_PLATFORM>-runtime.tgz` | 目标设备运行时包 |
| `packup/vkit-<DEVICE_PLATFORM>-sdk.tgz` | 开发用 SDK 包 |

`packup/<DEVICE_PLATFORM>/` 是打包暂存目录。默认脚本将运行时文件直接放在 runtime 解压目录下。SDK 解压目录包含 `cmake/`、`host/` 和 `target/`。交叉开发仍要准备对应的目标工具链。

### 3.4 公私安装前缀

| 前缀 | 用途 | 是否进入 runtime |
| --- | --- | --- |
| `prebuilt/<DEVICE_PLATFORM>/` | 可执行文件、共享库、配置和资源 | 按打包规则筛选 |
| `prebuilt-private/<DEVICE_PLATFORM>/` | 静态库、头文件和内部工具 | 默认不打包整个目录 |

仅供编译或链接的依赖应安装到私有前缀。部署脚本会将存在的 `iox-roudi`、`iox-introspection-client` 和 `fast-discovery-server` 从私有目录复制到公有 `bin/`。前两个进入默认 runtime 包，最后一个由 [vkit.ignore](deploy/vkit.ignore) 排除。SDK 也不会自动包含全部私有依赖。

### 3.5 使用交付包

以下示例针对未指定设备的 Linux x86_64 包。在两个独立的 Bash 终端中分别执行，当前目录应包含对应的压缩包。

**在目标机加载 runtime**

```bash
tar -xzf vkit-linux-x86_64-runtime.tgz
source vkit-linux-x86_64-runtime/vkit-runtime-setup.sh
```

**在开发机加载 SDK**

```bash
tar -xzf vkit-linux-x86_64-sdk.tgz
source vkit-linux-x86_64-sdk/vkit-sdk-setup.sh
```

SDK 脚本设置 `CMAKE_TOOLCHAIN_FILE`，下游工程可直接使用 CMake。两种脚本都需要在当前 shell 中加载。

---

## 4. 常用命令

### 4.1 单组件构建

在工作区根目录加载环境，再进入组件目录。例如，下面的命令会查看并使用 VLink 的配置。

```bash
source vkit-setup.sh
cd middleware/vlink
llcfg
mmm
```

| 命令 | 行为 |
| --- | --- |
| `llcfg` | 查看当前组件在配置文件中的参数 |
| `mmm` | 使用配置文件中的参数构建，命令行可追加参数 |
| `mm -DENABLE_VIEWER=ON` | 直接传入 CMake 参数，不读取该组件的配置行 |
| `mm --target <目标>` / `mmm --target <目标>` | 构建指定 CMake 目标，跳过自动安装。使用已定义的目标名 |
| `mm clean` | 清理当前组件的构建目录，保留 CMake 安装文件 |
| `mm dclean` | 有安装清单时先卸载其中记录的文件，再清理构建目录 |
| `mmc` / `mmmc` | 在 `mm` / `mmm` 的 C++ 编译步骤运行 clang-tidy |
| `mmc fix` / `mmmc fix` | 允许 clang-tidy 直接修改源码，运行后检查差异 |
| `rdb` | 调用 GDB。QNX 使用对应架构的调试器，Linux ARM64 优先使用可用的交叉 GDB |

`mmc`、`mmmc` 和 `rdb` 由 `vkit-setup.sh` 提供。单组件构建时，配置参数写在 `--target` 前。批量构建会复用已有缓存，修改 `.cfg` 后先在对应组件目录运行 `mm clean`。**省略参数不会自动撤销缓存值。** 例如，要关闭上面启用的选项，执行 `mm -DENABLE_VIEWER=OFF`。使用 Ninja 时可用 `mm --target <目标> -- -v` 查看该目标的编译命令。`--` 后的参数直接传给底层构建工具，此时也会跳过自动安装。更换编译器或生成器时，先执行 `mm clean`，再重新配置。

### 4.2 批量构建

按需选择一个层的命令，或执行 `mm_all` 构建全部层，效果与 `make install` 相同。

```bash
mm_thirdparty
mm_vendor
mm_middleware
mm_app
mm_all
```

### 4.3 Make 入口

| 命令 | 用途 |
| --- | --- |
| `make` | 依次构建、安装、部署，默认输出 runtime 包 |
| `make install` | 构建组件，CMake 组件还会执行安装，不部署打包 |
| `make deploy` | 使用已有安装目录部署，默认输出 runtime 包 |
| `make deploy_sdk` | 使用已有安装目录部署，并启用 SDK 打包 |
| `make import_full` / `make import_dev` | 按所选清单导入仓库，详见第 2.2 节 |
| `make pull` | 更新工作区中已有的仓库 |
| `make clean` | 按当前配置逐个清理存在的组件，未列入配置的构建目录可能保留 |
| `make dclean` | 清理当前平台和设备的构建目录、公私安装目录及打包暂存目录 |
| `make aclean` | 清理所有平台和设备的构建、安装及打包产物 |

切换设备通常无需清理。**执行深度清理前先备份本地改动。** `make rclean` 还会尝试用 Git 清理和还原预编译仓库中当前平台和设备的文件。Bash 入口的 `dclean` 和 `rclean` 会删除对应的压缩包，Windows 批处理会保留 `packup` 根目录的压缩包。Windows 的 `aclean` 会删除整个预编译目录，包括其中的 Git 元数据。

---

## 5. 接入与定制

### 5.1 新增组件

在 `repos/<dev|full>/<层>.repos` 注册仓库：

```yaml
repositories:
  middleware/my-component:
    type: git
    url: <git-url>
    version: <branch-or-tag>
```

在 `config/<平台>/<层>.cfg` 加入构建项：

```cfg
middleware/my-component; -DBUILD_SHARED_LIBS=ON
```

组件入口按以下顺序选择。CMake 组件应提供安装规则。脚本和 Makefile 组件自行处理构建参数和安装。

| 入口 | 查找顺序 |
| --- | --- |
| Bash / Zsh | `CMakeLists.txt` → `cmake/CMakeLists.txt` → `build.sh` → `Makefile` |
| Windows 批处理 | `CMakeLists.txt` → `cmake/CMakeLists.txt` → `build.cmd` → `build.bat` → `Makefile` |

### 5.2 新增仅链接依赖

仅用于编译或链接、不需要进入 runtime 包的依赖，可以显式安装到私有前缀：

```cfg
thirdparty/my-headers; -DENABLE_INSTALL_PRIVATE=ON -DBUILD_SHARED_LIBS=OFF
```

这类依赖仍会被后续组件搜索到，但不会默认进入部署包，适合 header-only 库、静态库和构建期工具。

### 5.3 新增设备层

在工作区根目录操作。先将 `EDITOR` 设为可用的编辑器，并确认已安装示例所用的交叉编译器。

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

将示例前缀换成已安装工具链的前缀。VKit 按文件查找配置。设备目录缺少 `thirdparty.cfg` 时仍使用平台的同名文件。设备目录里已有的文件会完整替代平台文件，空文件会禁用该层。此例产物目录名为 `linux-aarch64-mydev`。

### 5.4 外置 toolchain

外置 toolchain 用于接入 OE / Yocto / 厂商 SDK。推荐位置：

```text
~/vkit-toolchains/<name>/<name>_setup.sh
```

例如，把下列内容写入 `~/vkit-toolchains/myoe/myoe_setup.sh`，按实际 SDK 修改路径。

```bash
export OE_CMAKE_TOOLCHAIN_FILE=/opt/myoe/cmake-toolchain.cmake
export SYSROOT=/opt/myoe/sysroot
export CC=$SYSROOT/usr/bin/aarch64-poky-linux-gcc
export CXX=$SYSROOT/usr/bin/aarch64-poky-linux-g++
export VKIT_PLATFORM=linux-aarch64
```

使用：

```bash
source vkit-setup.sh myoe
make
```

### 5.5 新增平台或架构

当目标不属于现有平台矩阵时，按以下顺序接入：

1. 在 `cmake/toolchain.cmake` 中增加新的 `VKIT_PLATFORM` 分发分支。
2. 在 `cmake/<os>/` 下增加对应 toolchain 文件。
3. 从相近平台复制一份 `config/<platform>/`，保留需要构建的层和组件。
4. 设置 `VKIT_PLATFORM=<new-platform>` 后执行 `make` 验证。

新增平台时优先复用现有组件的 CMake 工程，不要为平台差异改动组件目录结构。

---

## 6. 参考

### 6.1 平台矩阵

| Target | 编译器 | 必需环境变量 |
| --- | --- | --- |
| `linux-x86_64` | 系统 `gcc/g++` 或 `CC` / `CXX` | - |
| `linux-aarch64` | 原生编译器或 AArch64 交叉工具链 | 原生无需设置。交叉编译用 `CROSS_COMPILE_PREFIX`、对应语言的 `CC` / `CXX` 或外置工具链 |
| `qnx-aarch64` / `qnx-x86_64` | `qcc` / `q++` | `QNX_HOST` + `QNX_TARGET` |
| `android-aarch64` / `android-x86_64` | NDK clang | `ANDROID_NDK` |
| `darwin-arm64` / `darwin-x86_64` | AppleClang | - |
| `win32-x86_64` | MSVC | 使用已初始化的 x64 开发者命令提示符，详见第 2.5 节 |

Linux AArch64 交叉编译同时使用 C 和 C++ 时，建议明确指定两种编译器。可用 `readelf -h` 核对目标产物。

### 6.2 常用环境变量

| 变量 | 说明 |
| --- | --- |
| `VKIT_PLATFORM` | 目标平台 |
| `VKIT_DEVICE` | 设备层 |
| `VKIT_DEVICE_PLATFORM` | 平台与设备组合后的产物目录名 |
| `VKIT_DEBUG=1` | 选择 Debug 构建，单配置生成器请在首次配置前设置 |
| `VKIT_STRIP=1` | CMake 安装时执行 strip |
| `VKIT_DISABLE_CCACHE=1` | 关闭 VKit 的 ccache 集成 |
| `VKIT_PACKUP_RUNTIME` / `VKIT_PACKUP_SDK` | 默认打包脚本使用 `1` 开启、`0` 关闭，默认值分别为 `1` 和 `0` |
| `VKIT_BUILD_CPU_CORE` | 组件构建并行度。Bash 入口可用 `make -j4`，Windows cmd 可用 `set "VKIT_BUILD_CPU_CORE=4"` |
| `VKIT_SBAR_DISABLE=1` | 关闭 Bash / Zsh 交互式构建状态栏 |
| `VKIT_MIDDLEWARE_RELWITHDEBINFO=1` / `VKIT_APP_RELWITHDEBINFO=1` | 对应层批量构建时追加 `-DCMAKE_BUILD_TYPE=RelWithDebInfo` |
| `CROSS_COMPILE_PREFIX` | linux-aarch64 编译器前缀 |
| `QNX_HOST` / `QNX_TARGET` | QNX SDP 路径 |
| `ANDROID_NDK` | Android NDK 路径 |
| `OE_CMAKE_TOOLCHAIN_FILE` | 外置 CMake toolchain |

---

## 7. 排查

| 现象 | 建议 |
| --- | --- |
| 参数未按预期生效 | 用 `llcfg` 核对配置行，检查组件的 `CMakeCache.txt`。要恢复默认值可显式传值，或 `mm clean` 后执行 `mmm` |
| 切换设备或编译器后架构不对 | 显式设置 `VKIT_PLATFORM` 并重新加载环境，检查编译器及旧缓存。若要清除原安装文件，先核对安装清单再运行 `mm dclean` |
| 所有组件都显示 Skipped | 检查仓库是否导入，以及设备配置是否覆盖了所需的层。整批没有可构建组件时 `make install` 会失败 |
| 找不到平台配置 | 检查 `VKIT_PLATFORM` 是否存在对应的 `config/<platform>/` |
| QNX 或 Android 工具链未识别 | 检查 `QNX_HOST` / `QNX_TARGET` 或 `ANDROID_NDK` 是否在当前 shell 中生效 |
| 想确认当前组件会使用哪些参数 | 进入组件目录执行 `llcfg` |
| 想看完整构建命令 | 运行 `mm -DCMAKE_VERBOSE_MAKEFILE=ON`，查看后可显式设为 `OFF` |
| 怀疑环境未初始化 | 重新执行 `source vkit-setup.sh`，再检查 `VKIT_PLATFORM` 和 `VKIT_DEVICE_PLATFORM` |

---

## 许可证

本项目采用 [MIT License](tools/doc/LICENSE) 开源。
