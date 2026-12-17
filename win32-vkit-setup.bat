@echo off
setlocal EnableExtensions EnableDelayedExpansion

set "VSLANG=1033"
set "DOTNET_CLI_UI_LANGUAGE=en"

set "VKIT_ROOT_DIR=%~dp0"
if "%VKIT_ROOT_DIR:~-1%"=="\" set "VKIT_ROOT_DIR=%VKIT_ROOT_DIR:~0,-1%"
set "VKIT_HOST_OS=win32"
set "VKIT_HOST_TYPE="
set "VKIT_HOST_ARCH=x86_64"
set "VKIT_HOST_PLATFORM=%VKIT_HOST_OS%-%VKIT_HOST_ARCH%"
set "VKIT_PLATFORM=%VKIT_HOST_PLATFORM%"
set "VKIT_DEVICE_PLATFORM=%VKIT_PLATFORM%"
if defined VKIT_DEVICE set "VKIT_DEVICE_PLATFORM=%VKIT_PLATFORM%-%VKIT_DEVICE%"
set "VKIT_PLATFORM_CONFIG_DIR="
if exist "%VKIT_ROOT_DIR%\config\%VKIT_DEVICE_PLATFORM%" (
    set "VKIT_PLATFORM_CONFIG_DIR=%VKIT_ROOT_DIR%\config\%VKIT_DEVICE_PLATFORM%"
) else if exist "%VKIT_ROOT_DIR%\config\%VKIT_PLATFORM%" (
    set "VKIT_PLATFORM_CONFIG_DIR=%VKIT_ROOT_DIR%\config\%VKIT_PLATFORM%"
)
set "VKIT_PLATFORM_DEPLOY_DIR="
if exist "%VKIT_ROOT_DIR%\deploy\%VKIT_DEVICE_PLATFORM%" (
    set "VKIT_PLATFORM_DEPLOY_DIR=%VKIT_ROOT_DIR%\deploy\%VKIT_DEVICE_PLATFORM%"
) else if exist "%VKIT_ROOT_DIR%\deploy\%VKIT_PLATFORM%" (
    set "VKIT_PLATFORM_DEPLOY_DIR=%VKIT_ROOT_DIR%\deploy\%VKIT_PLATFORM%"
)
if not defined VKIT_PLATFORM_CONFIG_DIR (
    echo Error: Can not find platform config!
    exit /b 1
)
for %%L in (thirdparty vendor middleware app) do (
    set "_cfg_%%L=%VKIT_PLATFORM_CONFIG_DIR%\%%L.cfg"
    if not exist "%VKIT_PLATFORM_CONFIG_DIR%\%%L.cfg" set "_cfg_%%L=%VKIT_ROOT_DIR%\config\%VKIT_PLATFORM%\%%L.cfg"
)
set "VKIT_HOST_TOOL_DIR=%VKIT_ROOT_DIR%\tools\%VKIT_HOST_PLATFORM%"
set "VKIT_BUILD_DIR=%VKIT_ROOT_DIR%\build\%VKIT_DEVICE_PLATFORM%"
set "VKIT_PREBUILT_DIR=%VKIT_ROOT_DIR%\prebuilt\%VKIT_DEVICE_PLATFORM%"
set "VKIT_PREBUILT_PRIVATE_DIR=%VKIT_ROOT_DIR%\prebuilt-private\%VKIT_DEVICE_PLATFORM%"
set "VKIT_PACKUP_DIR=%VKIT_ROOT_DIR%\packup\%VKIT_DEVICE_PLATFORM%"
set "VKIT_ETC_DIR=%VKIT_PREBUILT_DIR%\etc"
set "VKIT_CODE_COMPLETE_DIR=%VKIT_ETC_DIR%\vkit-completions"
set "VKIT_VCS_TOOL=ripvcs"
set "CMAKE_TOOLCHAIN_FILE=%VKIT_ROOT_DIR%\cmake\toolchain.cmake"
set "CMAKE_INSTALL_PREFIX=%VKIT_PREBUILT_DIR%"

set "VLINK_ROOT_DIR=%VKIT_PREBUILT_DIR%"
set "VLINK_ETC_DIR=%VKIT_ETC_DIR%"

call :_prepend_path "%VKIT_HOST_TOOL_DIR%\bin"
where /q %VKIT_VCS_TOOL%
if errorlevel 1 (
    set "VKIT_VCS_TOOL=vcs"
)
if exist "%VKIT_ROOT_DIR%\build" (
    if not exist "%VKIT_BUILD_DIR%" mkdir "%VKIT_BUILD_DIR%"
)
if exist "%VKIT_ROOT_DIR%\prebuilt" (
    if not exist "%VKIT_PREBUILT_DIR%" mkdir "%VKIT_PREBUILT_DIR%"
)
if exist "%VKIT_ROOT_DIR%\prebuilt-private" (
    if not exist "%VKIT_PREBUILT_PRIVATE_DIR%" mkdir "%VKIT_PREBUILT_PRIVATE_DIR%"
)
if exist "%VKIT_ROOT_DIR%\middleware\vmsgs\schemas" (
    if not defined VLINK_PROTO_DIR set "VLINK_PROTO_DIR=%VKIT_ROOT_DIR%\middleware\vmsgs\schemas"
    if not defined VLINK_FBS_DIR set "VLINK_FBS_DIR=%VKIT_ROOT_DIR%\middleware\vmsgs\schemas"
    set "VLINK_SCHEMA_PLUGIN=vmsgs"
)

if not defined VKIT_BUILD_CPU_CORE (
    set "VKIT_BUILD_CPU_CORE=%NUMBER_OF_PROCESSORS%"
)
set "MAKEFLAGS="
set "MAKELEVEL="
set "USER_ARGS="
set "__cache_mm_project="
set "__cache_mm_dir="
set "__cache_mmm_cfg="

if "%~1"=="" (
    cls
    echo Setup VKIT build environment...
    echo +--------------------------------------+
    echo ^|  _    __   __      _           __    ^|
    echo ^| ^| ^|  / /  / /     ^(_^) ____    / /__  ^|
    echo ^| ^| ^| / /  / /     / / / __ \  / //_ / ^|
    echo ^| ^| ^|/ /  / /___  / / / / / / / ,^<     ^|
    echo ^| ^|___/  /_____/ /_/ /_/ /_/ /_/^|_^|    ^|
    echo ^|                                      ^|
    echo +--------------------------------------+
    echo Platform: %VKIT_PLATFORM%
    echo Device: %VKIT_DEVICE%
    echo.
    echo Note: You can run the following command:
    echo       mmm            Build a component with config compile flags
    echo       mm             [ "-D{CMAKE_FLAG}" ^| clean ]   "Build a component"
    echo       mm_thirdparty  [ "-D{CMAKE_FLAG}" ^| clean ]   "Build thirdparty"
    echo       mm_vendor      [ "-D{CMAKE_FLAG}" ^| clean ]   "Build vendor"
    echo       mm_middleware  [ "-D{CMAKE_FLAG}" ^| clean ]   "Build middleware"
    echo       mm_app         [ "-D{CMAKE_FLAG}" ^| clean ]   "Build app"
    echo       mm_all         [ "-D{CMAKE_FLAG}" ^| clean ]   "Build ALL"
    echo.

    if /I "%VKIT_PLATFORM%"=="%VKIT_HOST_PLATFORM%" (
        call :_prepend_path "%VKIT_PREBUILT_DIR%\bin"
        endlocal & set "PATH=%PATH%"
        if exist "%VKIT_CODE_COMPLETE_DIR%" (
            for %%F in ("%VKIT_CODE_COMPLETE_DIR%\*.cmd") do (
                if exist "%%~fF" call "%%~fF"
            )
        )
    )
    doskey mm=call "%~f0" :mm $*
    doskey mmm=call "%~f0" :mmm $*
    doskey llcfg=call "%~f0" :llcfg $*
    doskey mm_thirdparty=call "%~f0" :mm_thirdparty $*
    doskey mm_vendor=call "%~f0" :mm_vendor $*
    doskey mm_middleware=call "%~f0" :mm_middleware $*
    doskey mm_app=call "%~f0" :mm_app $*
    doskey mm_all=call "%~f0" :mm_all $*
    exit /b 0
) else (
    set "ALL_ARGS=%*"
    for /f "tokens=1* delims= " %%a in ("!ALL_ARGS!") do set "USER_ARGS=%%b"
    if /I "%~1"==":mm" (
        call :mm !USER_ARGS!
        exit /b !ERRORLEVEL!
    )
    if /I "%~1"==":mmm" (
        call :mmm !USER_ARGS!
        exit /b !ERRORLEVEL!
    )
    if /I "%~1"==":llcfg" (
        call :llcfg !USER_ARGS!
        exit /b !ERRORLEVEL!
    )
    if /I "%~1"==":mm_thirdparty" (
        call :mm_thirdparty !USER_ARGS!
        exit /b !ERRORLEVEL!
    )
    if /I "%~1"==":mm_vendor" (
        call :mm_vendor !USER_ARGS!
        exit /b !ERRORLEVEL!
    )
    if /I "%~1"==":mm_middleware" goto mm_layer_entry
    if /I "%~1"==":mm_app" goto mm_layer_entry
    if /I "%~1"==":mm_all" goto mm_layer_entry
    if /I "%~1"=="import" (
        if "%~2"=="" exit /b 1
        call :_require_tool git-lfs "Warning: git-lfs is not installed."
        call :_require_tool %VKIT_VCS_TOOL% "Error: Can not find %VKIT_VCS_TOOL% command!"
        if errorlevel 1 exit /b 1
        if not exist "%VKIT_ROOT_DIR%\repos\%~2" (
            echo Error: Can not find repo [%VKIT_ROOT_DIR%\repos\%~2]!
            exit /b 1
        )
        echo Please wait...
        call :_import_repo "%VKIT_ROOT_DIR%\repos\%~2\setup.repos" || exit /b 1
        call :_import_repo "%VKIT_ROOT_DIR%\repos\%~2\prebuilt.repos" --shallow || exit /b 1
        call :_import_repo "%VKIT_ROOT_DIR%\repos\%~2\thirdparty.repos" --shallow || exit /b 1
        call :_import_repo "%VKIT_ROOT_DIR%\repos\%~2\vendor.repos" || exit /b 1
        call :_import_repo "%VKIT_ROOT_DIR%\repos\%~2\middleware.repos" || exit /b 1
        call :_import_repo "%VKIT_ROOT_DIR%\repos\%~2\app.repos" || exit /b 1
        exit /b 0
    )
    if /I "%~1"=="import_dev" (
        call :_require_tool git-lfs "Warning: git-lfs is not installed."
        call :_require_tool %VKIT_VCS_TOOL% "Error: Can not find %VKIT_VCS_TOOL% command!"
        if errorlevel 1 exit /b 1
        if not exist "%VKIT_ROOT_DIR%\repos\dev" (
            echo Error: Can not find repo [%VKIT_ROOT_DIR%\repos\dev]!
            exit /b 1
        )
        echo Please wait...
        call :_import_repo "%VKIT_ROOT_DIR%\repos\dev\setup.repos" || exit /b 1
        call :_import_repo "%VKIT_ROOT_DIR%\repos\dev\prebuilt.repos" --shallow || exit /b 1
        call :_import_repo "%VKIT_ROOT_DIR%\repos\dev\thirdparty.repos" --shallow || exit /b 1
        call :_import_repo "%VKIT_ROOT_DIR%\repos\dev\vendor.repos" || exit /b 1
        call :_import_repo "%VKIT_ROOT_DIR%\repos\dev\middleware.repos" || exit /b 1
        call :_import_repo "%VKIT_ROOT_DIR%\repos\dev\app.repos" || exit /b 1
        exit /b 0
    )
    if /I "%~1"=="import_full" (
        call :_require_tool git-lfs "Warning: git-lfs is not installed."
        call :_require_tool %VKIT_VCS_TOOL% "Error: Can not find %VKIT_VCS_TOOL% command!"
        if errorlevel 1 exit /b 1
        if not exist "%VKIT_ROOT_DIR%\repos\full" (
            echo Error: Can not find repo [%VKIT_ROOT_DIR%\repos\full]!
            exit /b 1
        )
        echo Please wait...
        call :_import_repo "%VKIT_ROOT_DIR%\repos\full\setup.repos" || exit /b 1
        call :_import_repo "%VKIT_ROOT_DIR%\repos\full\prebuilt.repos" --shallow || exit /b 1
        call :_import_repo "%VKIT_ROOT_DIR%\repos\full\thirdparty.repos" --shallow || exit /b 1
        call :_import_repo "%VKIT_ROOT_DIR%\repos\full\vendor.repos" || exit /b 1
        call :_import_repo "%VKIT_ROOT_DIR%\repos\full\middleware.repos" || exit /b 1
        call :_import_repo "%VKIT_ROOT_DIR%\repos\full\app.repos" || exit /b 1
        exit /b 0
    )
    if /I "%~1"=="pull" (
        call :_require_tool git-lfs "Warning: git-lfs is not installed."
        call :_require_tool %VKIT_VCS_TOOL% "Error: Can not find %VKIT_VCS_TOOL% command!"
        if errorlevel 1 exit /b 1
        echo Please wait...
        set _pull_list="%VKIT_ROOT_DIR%"
        for %%L in (setup prebuilt prebuilt-private thirdparty vendor middleware app) do (
            if exist "%VKIT_ROOT_DIR%\%%L" set _pull_list=!_pull_list! "%VKIT_ROOT_DIR%\%%L"
        )
        if /I not "%VKIT_VCS_TOOL%"=="ripvcs" (
            %VKIT_VCS_TOOL% pull !_pull_list!
            exit /b !ERRORLEVEL!
        )
        set "_pull_log=%TEMP%\vkit-pull-!RANDOM!-!RANDOM!.log"
        ripvcs pull !_pull_list! >"!_pull_log!"
        set "_pull_rc=!ERRORLEVEL!"
        type "!_pull_log!"
        if "!_pull_rc!"=="0" findstr /r /c:"Failed to pull Git repository .*\. Error: " "!_pull_log!" >nul && set "_pull_rc=1"
        del "!_pull_log!"
        exit /b !_pull_rc!
    )
    if /I "%~1"=="install" (
        call :mm_all
        exit /b !ERRORLEVEL!
    )
    if /I "%~1"=="clean" (
        call :mm_all clean
        exit /b !ERRORLEVEL!
    )
    if /I "%~1"=="rclean" (
        if exist "%VKIT_BUILD_DIR%" rmdir /s /q "%VKIT_BUILD_DIR%"
        if exist "%VKIT_PACKUP_DIR%" rmdir /s /q "%VKIT_PACKUP_DIR%"
        if exist "%VKIT_ROOT_DIR%\prebuilt\.git" (
            if exist "%VKIT_PREBUILT_DIR%" (
                pushd "%VKIT_PREBUILT_DIR%"
                git clean -fdx .
                git checkout HEAD .
                popd
            ) else if exist "%VKIT_ROOT_DIR%\prebuilt" (
                pushd "%VKIT_ROOT_DIR%\prebuilt"
                git checkout HEAD "%VKIT_DEVICE_PLATFORM%"
                popd
            )
        ) else (
            if exist "%VKIT_PREBUILT_DIR%" rmdir /s /q "%VKIT_PREBUILT_DIR%"
        )
        if exist "%VKIT_ROOT_DIR%\prebuilt-private\.git" (
            if exist "%VKIT_PREBUILT_PRIVATE_DIR%" (
                pushd "%VKIT_PREBUILT_PRIVATE_DIR%"
                git clean -fdx .
                git checkout HEAD .
                popd
            ) else if exist "%VKIT_ROOT_DIR%\prebuilt-private" (
                pushd "%VKIT_ROOT_DIR%\prebuilt-private"
                git checkout HEAD "%VKIT_DEVICE_PLATFORM%"
                popd
            )
        ) else (
            if exist "%VKIT_PREBUILT_PRIVATE_DIR%" rmdir /s /q "%VKIT_PREBUILT_PRIVATE_DIR%"
        )
        exit /b 0
    )
    if /I "%~1"=="dclean" (
        if exist "%VKIT_PREBUILT_DIR%" rmdir /s /q "%VKIT_PREBUILT_DIR%"
        if exist "%VKIT_PREBUILT_PRIVATE_DIR%" rmdir /s /q "%VKIT_PREBUILT_PRIVATE_DIR%"
        if exist "%VKIT_BUILD_DIR%" rmdir /s /q "%VKIT_BUILD_DIR%"
        if exist "%VKIT_PACKUP_DIR%" rmdir /s /q "%VKIT_PACKUP_DIR%"
        exit /b 0
    )
    if /I "%~1"=="aclean" (
        if exist "%VKIT_ROOT_DIR%\build" rmdir /s /q "%VKIT_ROOT_DIR%\build"
        if exist "%VKIT_ROOT_DIR%\prebuilt" rmdir /s /q "%VKIT_ROOT_DIR%\prebuilt"
        if exist "%VKIT_ROOT_DIR%\prebuilt-private" rmdir /s /q "%VKIT_ROOT_DIR%\prebuilt-private"
        if exist "%VKIT_ROOT_DIR%\packup" rmdir /s /q "%VKIT_ROOT_DIR%\packup"
        exit /b 0
    )
    if /I "%~1"=="deploy_sdk" set "VKIT_PACKUP_SDK=1"
    if /I "%~1"=="deploy_sdk" goto deploy
    if /I "%~1"=="deploy" goto deploy
    exit /b 1
)

:deploy
if exist "%VKIT_ROOT_DIR%\deploy\vkit-deploy.cmd" (
    call "%VKIT_ROOT_DIR%\deploy\vkit-deploy.cmd"
    exit /b !ERRORLEVEL!
)
if exist "%VKIT_ROOT_DIR%\deploy\vkit-deploy.bat" (
    call "%VKIT_ROOT_DIR%\deploy\vkit-deploy.bat"
    exit /b !ERRORLEVEL!
)
set "_bash="
for /f "delims=" %%B in ('where bash.exe 2^>nul') do (
    if /I not "%%~dpB"=="%SystemRoot%\System32\" if /I not "%%~dpB"=="%SystemRoot%\Sysnative\" if /I not "%%~dpB"=="%SystemRoot%\SysWOW64\" if /I not "%%~dpB"=="%LOCALAPPDATA%\Microsoft\WindowsApps\" if not defined _bash set "_bash=%%~fB"
)
if not defined _bash (
    for /f "delims=" %%G in ('where git.exe 2^>nul') do (
        if not defined _bash if exist "%%~dpG..\bin\bash.exe" set "_bash=%%~dpG..\bin\bash.exe"
    )
)
if not defined _bash (
    echo Error: Deploy requires Bash from Git for Windows or a vkit-deploy.cmd or .bat hook.
    exit /b 1
)
pushd "%VKIT_ROOT_DIR%" || exit /b 1
set "VKIT_ROOT_DIR="
"%_bash%" ./vkit-setup.sh deploy
set "_deploy_rc=%ERRORLEVEL%"
popd
exit /b %_deploy_rc%

:llcfg
set "_PWD=%CD%"
call :_mmm_ll_cfg "%_PWD%" _CFG_FOUND _CFG_FLAGS
if not "%_CFG_FOUND%"=="1" (
    echo Error: Can not find cfg [%_PWD%]!
    exit /b 1
)
set "_PRINT_FLAGS=%_CFG_FLAGS%"
if defined _PRINT_FLAGS set "_PRINT_FLAGS=%_PRINT_FLAGS:  = %"
echo mm %_PRINT_FLAGS%
exit /b 0

:mm_thirdparty
set "_MM_USER_ARGS=%*"
call :_mm_for_cfg "%_cfg_thirdparty%" %*
exit /b %ERRORLEVEL%

:mm_vendor
set "_MM_USER_ARGS=%*"
call :_mm_for_cfg "%_cfg_vendor%" %*
exit /b %ERRORLEVEL%

:mm_middleware
set "_MM_USER_ARGS=%*"
set "_layer_type="
if /I not "%~1"=="clean" if /I not "%~1"=="dclean" if /I "%VKIT_MIDDLEWARE_RELWITHDEBINFO%"=="1" set "_layer_type=RelWithDebInfo"
if defined _layer_type set "_MM_USER_ARGS=-DCMAKE_BUILD_TYPE=%_layer_type% %*"
call :_mm_for_cfg "%_cfg_middleware%" %*
exit /b %ERRORLEVEL%

:mm_app
set "_MM_USER_ARGS=%*"
set "_layer_type="
if /I not "%~1"=="clean" if /I not "%~1"=="dclean" if /I "%VKIT_APP_RELWITHDEBINFO%"=="1" set "_layer_type=RelWithDebInfo"
if defined _layer_type set "_MM_USER_ARGS=-DCMAKE_BUILD_TYPE=%_layer_type% %*"
call :_mm_for_cfg "%_cfg_app%" %*
exit /b %ERRORLEVEL%

:mm_layer_entry
call %~1 %USER_ARGS%
exit /b %ERRORLEVEL%

:mm_all
set "_MM_USER_ARGS=%*"
set "_HAS_COMPONENT=0"
if exist "%_cfg_thirdparty%" (
    call :mm_thirdparty %*
    if errorlevel 1 exit /b 1
)
if exist "%_cfg_vendor%" (
    call :mm_vendor %*
    if errorlevel 1 exit /b 1
)
if exist "%_cfg_middleware%" (
    call :mm_middleware %*
    if errorlevel 1 exit /b 1
)
if exist "%_cfg_app%" (
    call :mm_app %*
    if errorlevel 1 exit /b 1
)
if /I not "%~1"=="clean" if /I not "%~1"=="dclean" if "!_HAS_COMPONENT!"=="0" (
    echo Error: Can not find any project to build!
    exit /b 1
)
exit /b 0

:mm
if /I "%~1"=="-h"  goto :mm_help
if /I "%~1"=="--help" goto :mm_help
set "__cache_mm_project=%__cache_mm_project%"
set "__cache_mm_dir=%__cache_mm_dir%"
if defined __cache_mm_dir (
    set "_project_dir=%__cache_mm_dir%"
) else (
    set "_project_dir=%CD%"
)
if defined __cache_mm_project (
    set "_project=!__cache_mm_project!"
) else if /i not "!_project_dir:%VKIT_ROOT_DIR%\=!"=="!_project_dir!" (
    set "_project=!_project_dir:%VKIT_ROOT_DIR%\=!"
) else (
    for %%i in ("!_project_dir!") do set "_project=%%~nxi"
)
set "_build_type="
if exist "%_project_dir%\CMakeLists.txt" (
    set "_build_type=cmake"
) else if exist "%_project_dir%\cmake\CMakeLists.txt" (
    set "_build_type=cmake"
    set "_project_dir=%_project_dir%\cmake"
) else if exist "%_project_dir%\build.cmd" (
    set "_build_type=script"
) else if exist "%_project_dir%\build.bat" (
    set "_build_type=script"
) else if exist "%_project_dir%\Makefile" (
    set "_build_type=make"
    if /I "%_project_dir%"=="%VKIT_ROOT_DIR%" (
        echo Error: Can not mm project [%_project_dir%]!
        exit /b 1
    )
) else (
    dir /b "%_project_dir%" >nul 2>&1
    if defined __cache_mm_dir if errorlevel 1 (
        echo === Note: Skip [%_project%] ===
        exit /b 0
    )
    echo Error: Can not mm project [%_project_dir%]!
    exit /b 1
)
set "_HAS_COMPONENT=1"
if /I "%~1"=="clean" goto mm_clean
if /I "%~1"=="dclean" goto mm_clean
echo.
echo === Build [%_project%] ===
if /I "%_build_type%"=="cmake" (
    set "_dir=%VKIT_BUILD_DIR%\%_project%"
    set "_options= %*"
    set "_build_args="
    set "_parts=!_options: --target=|--target!"
    if "!_parts!"=="!_options!" set "_parts=!_parts: -- =|-- !"
    for /f "tokens=1* delims=|" %%A in ("x!_parts!") do (
        set "_options=%%A"
        set "_options=!_options:~2!"
        set "_build_args=%%B"
    )
    if defined _build_args set "_build_args=!_build_args:|--target= --target!"
    if defined _build_args set "_build_args=!_build_args:|-- = -- !"
    set "_configure="
    if not exist "!_dir!\CMakeCache.txt" set "_configure=1"
    if not exist "!_dir!\cmake_install.cmake" set "_configure=1"
    if defined _options if not defined __cache_mm_dir set "_configure=1"
    if defined _options if defined USER_ARGS set "_configure=1"
    if defined _options if not exist "!_dir!\install_manifest.txt" set "_configure=1"
    if defined _configure (
        cmake -S "%_project_dir%" -B "!_dir!" -DCMAKE_TOOLCHAIN_FILE="%CMAKE_TOOLCHAIN_FILE%" !_options!
        if errorlevel 1 goto :mm_fail
    )
    set "_config="
    set "_types="
    set "_type="
    for /f "tokens=1,2,* delims=:=" %%A in ('findstr /c:"CMAKE_CONFIGURATION_TYPES:" /c:"CMAKE_BUILD_TYPE:" "!_dir!\CMakeCache.txt"') do (
        if "%%A"=="CMAKE_CONFIGURATION_TYPES" set "_types=%%C"
        if "%%A"=="CMAKE_BUILD_TYPE" set "_type=%%C"
    )
    if defined _types (
        if not defined _type if defined _layer_type set "_type=!_layer_type!"
        if not defined _type if "%VKIT_DEBUG%"=="1" set "_type=Debug"
        if not defined _type if "!_types:;=!"=="!_types!" set "_type=!_types!"
        if not defined _type set "_type=Release"
        set "_config=--config !_type!"
    )
    cmake --build "!_dir!" !_config! -j%VKIT_BUILD_CPU_CORE% !_build_args!
    if errorlevel 1 goto :mm_fail
    if defined _build_args exit /b 0
    if "%VKIT_STRIP%"=="1" (
        cmake --install "!_dir!" !_config! --strip 1>nul
    ) else (
        cmake --install "!_dir!" !_config! 1>nul
    )
) else if /I "%_build_type%"=="script" (
    if not exist "%VKIT_BUILD_DIR%\%_project%" mkdir "%VKIT_BUILD_DIR%\%_project%"
    cmake -E copy_directory "%_project_dir%" "%VKIT_BUILD_DIR%\%_project%" || exit /b 1
    if exist "%_project_dir%\build.cmd" (
        call "%VKIT_BUILD_DIR%\%_project%\build.cmd" %*
    ) else (
        call "%VKIT_BUILD_DIR%\%_project%\build.bat" %*
    )
) else if /I "%_build_type%"=="make" (
    make -C "%_project_dir%" %* -j%VKIT_BUILD_CPU_CORE%
)
if errorlevel 1 goto :mm_fail
echo.
exit /b 0

:mm_clean
if /I "%_build_type%"=="make" (
    make -C "%_project_dir%" clean || exit /b 1
)
if /I "%~1"=="dclean" if /I "%_build_type%"=="cmake" if exist "%VKIT_BUILD_DIR%\%_project%\install_manifest.txt" (
    cmake --build "%VKIT_BUILD_DIR%\%_project%" --target __uninstall || exit /b 1
)
if exist "%VKIT_BUILD_DIR%\%_project%" (
    rmdir /s /q "%VKIT_BUILD_DIR%\%_project%" || exit /b 1
)
exit /b 0

:mmm
set "_PWD=%CD%"
call :_mmm_ll_cfg "%_PWD%" _CFG_FOUND _CFG_FLAGS
if not "%_CFG_FOUND%"=="1" (
    echo Error: Can not mmm project [%_PWD%]!
    exit /b 1
)
if /I "%~1"=="clean" set "_CFG_FLAGS="
if /I "%~1"=="dclean" set "_CFG_FLAGS="
call :mm %_CFG_FLAGS% %*
exit /b %ERRORLEVEL%

:mm_help
echo Usage:
echo        mm
echo        mm "-D{CMAKE_FLAG}"
echo        mm clean
exit /b 0

:mm_fail
echo.
echo === Build [%_project%] failed ===
exit /b 1


:_mm_for_cfg
set "_cfg_path=%~1"
if not exist "%_cfg_path%" (
    echo Error: Path [%_cfg_path%] not exists!
    exit /b 1
)
set "_logical_line="
for /f "usebackq tokens=* delims=" %%L in ("%_cfg_path%") do (
    set "_current_line=%%L"
    if "!_current_line:~-1!" == "\" (
        set "_logical_line=!_logical_line!!_current_line:~0,-1!"
    ) else (
        set "_logical_line=!_logical_line!!_current_line!"
        call :_process_logical_line %*
        if errorlevel 1 (
            exit /b 1
        )
        set "_logical_line="
    )
)
if defined _logical_line (
    if not "!_logical_line!"=="" (
        call :_process_logical_line %*
        if errorlevel 1 (
            exit /b 1
        )
    )
)

exit /b 0

:_parse_cfg_line
set "_line="
for /f "tokens=*" %%P in ("!_logical_line!") do set "_line=%%P"
if not defined _line exit /b 1
if "!_line:~0,1!"=="#" exit /b 1
if "!_line:~0,1!"==";" exit /b 1
if "!_line:~0,2!"=="//" exit /b 1
for /f "tokens=1* delims=;" %%A in ("!_line!") do (
    set "_project=%%~A"
    set "_project=!_project:/=\!"
    set "_cfg_arg=%%B"
    goto trim_project
)
exit /b 1

:trim_project
if "!_project:~-1!"==" " (
    set "_project=!_project:~0,-1!"
    goto trim_project
)
if not defined _project exit /b 1
exit /b 0

:_process_logical_line
call :_parse_cfg_line || exit /b 0
set "__cache_mm_project=%_project%"
set "__cache_mm_dir=%VKIT_ROOT_DIR%\%_project%"
if not exist "%__cache_mm_dir%" (
    echo === Note: Skip [%_project%] ===
    exit /b 0
)
if /I "%~2"=="clean" set "_cfg_arg="
if /I "%~2"=="dclean" set "_cfg_arg="
call :mm !_cfg_arg! %_MM_USER_ARGS%
exit /b %ERRORLEVEL%


:_mmm_get_cfg
set "__cache_mmm_cfg="
set "_cfg_path=%~1"
set "_pwd=%~2"
if not exist "%_cfg_path%" (
    exit /b 1
)
set "_logical_line="
for /f "usebackq tokens=* delims=" %%L in ("%_cfg_path%") do (
    set "_current_line=%%L"
    if "!_current_line:~-1!" == "\" (
        set "_logical_line=!_logical_line!!_current_line:~0,-1!"
    ) else (
        set "_logical_line=!_logical_line!!_current_line!"
        call :_mmm_process_logical_line "%_pwd%"
        if not errorlevel 1 (
            exit /b 0
        )
        set "_logical_line="
    )
)
if defined _logical_line (
    if not "!_logical_line!"=="" (
        call :_mmm_process_logical_line "%_pwd%"
        if not errorlevel 1 (
            exit /b 0
        )
    )
)
exit /b 1

:_mmm_process_logical_line
call :_parse_cfg_line || exit /b 1
if /I not "%VKIT_ROOT_DIR%\%_project%"=="%~f1" exit /b 1
set "__cache_mmm_cfg=!_cfg_arg!"
exit /b 0

:_mmm_ll_cfg
set "_project_dir=%~1"
set "_skip_app=0"
set "_skip_middleware=0"
set "_skip_vendor=0"
set "_skip_thirdparty=0"
set "__cache_mmm_cfg="
set "_FOUND=0"
call :_starts_with "%_project_dir%" "%VKIT_ROOT_DIR%\app\" && set "_skip_app=1" && call :_mmm_get_cfg "%_cfg_app%" "%_project_dir%" && set "_FOUND=1"
if "%_FOUND%"=="1" set "%~2=%_FOUND%" && set "%~3=%__cache_mmm_cfg%" && exit /b 0
call :_starts_with "%_project_dir%" "%VKIT_ROOT_DIR%\middleware\" && set "_skip_middleware=1" && call :_mmm_get_cfg "%_cfg_middleware%" "%_project_dir%" && set "_FOUND=1"
if "%_FOUND%"=="1" set "%~2=%_FOUND%" && set "%~3=%__cache_mmm_cfg%" && exit /b 0
call :_starts_with "%_project_dir%" "%VKIT_ROOT_DIR%\vendor\" && set "_skip_vendor=1" && call :_mmm_get_cfg "%_cfg_vendor%" "%_project_dir%" && set "_FOUND=1"
if "%_FOUND%"=="1" set "%~2=%_FOUND%" && set "%~3=%__cache_mmm_cfg%" && exit /b 0
call :_starts_with "%_project_dir%" "%VKIT_ROOT_DIR%\thirdparty\" && set "_skip_thirdparty=1" && call :_mmm_get_cfg "%_cfg_thirdparty%" "%_project_dir%" && set "_FOUND=1"
if "%_FOUND%"=="1" set "%~2=%_FOUND%" && set "%~3=%__cache_mmm_cfg%" && exit /b 0
if not "%_skip_app%"=="1" call :_mmm_get_cfg "%_cfg_app%" "%_project_dir%" && set "_FOUND=1"
if "%_FOUND%"=="1" set "%~2=%_FOUND%" && set "%~3=%__cache_mmm_cfg%" && exit /b 0
if not "%_skip_middleware%"=="1" call :_mmm_get_cfg "%_cfg_middleware%" "%_project_dir%" && set "_FOUND=1"
if "%_FOUND%"=="1" set "%~2=%_FOUND%" && set "%~3=%__cache_mmm_cfg%" && exit /b 0
if not "%_skip_vendor%"=="1" call :_mmm_get_cfg "%_cfg_vendor%" "%_project_dir%" && set "_FOUND=1"
if "%_FOUND%"=="1" set "%~2=%_FOUND%" && set "%~3=%__cache_mmm_cfg%" && exit /b 0
if not "%_skip_thirdparty%"=="1" call :_mmm_get_cfg "%_cfg_thirdparty%" "%_project_dir%" && set "_FOUND=1"
if "%_FOUND%"=="1" set "%~2=%_FOUND%" && set "%~3=%__cache_mmm_cfg%" && exit /b 0
exit /b 1

:_import_repo
set "_REPO=%~1"
set "_SHALLOW=%~2"
set "_FILE_EMPTY=1"
if exist "%_REPO%" (
    for %%A in ("%_REPO%") do if not %%~zA==0 set "_FILE_EMPTY=0"
)
if "%_FILE_EMPTY%"=="0" (
    %VKIT_VCS_TOOL% import --input "%_REPO%" --workers %VKIT_BUILD_CPU_CORE% %_SHALLOW%
    if errorlevel 1 exit /b 1
)
exit /b 0

:_prepend_path
set "_pp=%~1"
if not defined _pp exit /b 0
echo %PATH%| find /I "%_pp%" >nul
if errorlevel 1 (
    set "PATH=%_pp%;%PATH%"
)
exit /b 0

:_starts_with
set "_hay=%~1"
set "_needle=%~2"
if not defined _needle exit /b 0
if not defined _hay exit /b 1
set "_n=!_needle!"
set "_n_len=0"
:_sw_count
if defined _n (
    set "_n=!_n:~1!"
    set /a _n_len+=1
    goto :_sw_count
)
set "_prefix=!_hay:~0,%_n_len%!"
if /I "!_prefix!"=="!_needle!" exit /b 0
exit /b 1

:_require_tool
where /q %~1
if errorlevel 1 (
    echo %~2
    exit /b 1
)
exit /b 0
