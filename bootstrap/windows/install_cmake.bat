@echo off
setlocal EnableExtensions EnableDelayedExpansion

call "%~dp0common.bat"
if errorlevel 1 exit /b 1

if not defined MDE4CPP_HOME set "MDE4CPP_HOME=%CD%"

call "%~dp0common.bat" print_header "installCMake" "Running CMake installation..."

REM Use CMAKE_BUILD as CMAKE_BUILD_VERSION for compatibility
set "MDE4CPP_CMAKE_BUILD_VERSION=!MDE4CPP_CMAKE_BUILD!"

echo %C_PURPLE%[install_cmake]%C_ORANGE% MDE4CPP_CMAKE_VERSION=!MDE4CPP_CMAKE_VERSION!%C_RESET%
echo %C_PURPLE%[install_cmake]%C_ORANGE% MDE4CPP_CMAKE_BUILD_VERSION=!MDE4CPP_CMAKE_BUILD_VERSION!%C_RESET%

if "!MDE4CPP_CMAKE_VERSION!"=="" (
    echo %C_PURPLE%[install_cmake]%C_ERROR% ERROR: MDE4CPP_CMAKE_VERSION is not set.%C_RESET%
    exit /b 1
)
if "!MDE4CPP_CMAKE_BUILD_VERSION!"=="" (
    echo %C_PURPLE%[install_cmake]%C_ERROR% ERROR: MDE4CPP_CMAKE_BUILD is not set.%C_RESET%
    exit /b 1
)

REM Resolve version and install directory.
set "CMAKE_FULL_VERSION=%MDE4CPP_CMAKE_VERSION%.%MDE4CPP_CMAKE_BUILD_VERSION%"
if not defined CMAKE_HOME set "CMAKE_HOME=%MDE4CPP_HOME%\..\tools\cmake"
call "%~dp0common.bat" ask_path_with_default "install_cmake" "CMake installation directory" "%CMAKE_HOME%" CMAKE_HOME
if not defined CMAKE_HOME (
    echo %C_PURPLE%[install_cmake]%C_ERROR% ERROR: Installation directory is required.%C_RESET%
    exit /b 1
)

REM Skip when requested CMake is already installed at selected location.
set "INSTALLED_VERSION="
if exist "%CMAKE_HOME%\bin\cmake.exe" (
    for /f "tokens=3" %%V in ('"%CMAKE_HOME%\bin\cmake.exe" --version 2^>nul ^| findstr /b "cmake version"') do set "INSTALLED_VERSION=%%V"
)

if defined INSTALLED_VERSION (
    if /I "%INSTALLED_VERSION%"=="%CMAKE_FULL_VERSION%" (
        echo %C_PURPLE%[install_cmake]%C_SUCCESS% CMake %CMAKE_FULL_VERSION% is already installed. Skipping.%C_RESET%
        exit /b 0
    ) else (
        set "REINSTALL_ACTION=skip"
        call "%~dp0common.bat" decide_reinstall_action "install_cmake" "%INSTALLED_VERSION%" "%CMAKE_FULL_VERSION%" REINSTALL_ACTION
        if /I "!REINSTALL_ACTION!"=="fail" exit /b 1
        if /I "!REINSTALL_ACTION!"=="skip" exit /b 0
    )
) else (
    echo %C_PURPLE%[install_cmake]%C_INFO% CMake not found at %CMAKE_HOME%. Installing %CMAKE_FULL_VERSION%.%C_RESET%
)

set "TMP_DIR=%MDE4CPP_HOME%\..\install_tmp\cmake"
set "ARCHIVE_PATH=%TMP_DIR%\cmake.zip"
set "DOWNLOAD_URL=https://github.com/Kitware/CMake/releases/download/v%CMAKE_FULL_VERSION%/cmake-%CMAKE_FULL_VERSION%-windows-x86_64.zip"

echo %C_PURPLE%[install_cmake]%C_INFO% Install mode=portable%C_RESET%
echo %C_PURPLE%[install_cmake]%C_INFO% Using CMake version=%CMAKE_FULL_VERSION%%C_RESET%
echo %C_PURPLE%[install_cmake]%C_INFO% Downloading %DOWNLOAD_URL%%C_RESET%

if exist "%TMP_DIR%" rmdir /s /q "%TMP_DIR%"
mkdir "%TMP_DIR%" >nul 2>&1
if errorlevel 1 (
    echo %C_PURPLE%[install_cmake]%C_ERROR% ERROR: Failed to create temp dir %TMP_DIR%.%C_RESET%
    exit /b 1
)

call "%~dp0common.bat" download_file "%DOWNLOAD_URL%" "%ARCHIVE_PATH%"
if errorlevel 1 (
    rmdir /s /q "%TMP_DIR%"
    exit /b 1
)

mkdir "%TMP_DIR%\extracted" >nul 2>&1
tar -xf "%ARCHIVE_PATH%" -C "%TMP_DIR%\extracted"
if errorlevel 1 (
    echo %C_PURPLE%[install_cmake]%C_ERROR% ERROR: Extraction failed ^(tar^).%C_RESET%
    rmdir /s /q "%TMP_DIR%"
    exit /b 1
)

if exist "%CMAKE_HOME%" rmdir /s /q "%CMAKE_HOME%"
mkdir "%CMAKE_HOME%" >nul 2>&1
if errorlevel 1 (
    echo %C_PURPLE%[install_cmake]%C_ERROR% ERROR: Failed to create install directory %CMAKE_HOME%.%C_RESET%
    rmdir /s /q "%TMP_DIR%"
    exit /b 1
)

set "EXTRACTED_CMAKE_DIR=%TMP_DIR%\extracted\cmake-%CMAKE_FULL_VERSION%-windows-x86_64"
if not exist "!EXTRACTED_CMAKE_DIR!" (
    echo %C_PURPLE%[install_cmake]%C_ERROR% ERROR: Extracted CMake folder not found.%C_RESET%
    rmdir /s /q "%TMP_DIR%"
    exit /b 1
)

robocopy "!EXTRACTED_CMAKE_DIR!" "%CMAKE_HOME%" /E >nul
if not exist "%CMAKE_HOME%\bin\cmake.exe" (
    echo %C_PURPLE%[install_cmake]%C_ERROR% ERROR: cmake.exe not found after installation.%C_RESET%
    rmdir /s /q "%TMP_DIR%"
    exit /b 1
)

REM Cleanup and report installed binary location.
rmdir /s /q "%TMP_DIR%"
echo %C_PURPLE%[install_cmake]%C_INFO% Installed portable CMake %CMAKE_FULL_VERSION% at %CMAKE_HOME%%C_RESET%
echo %C_PURPLE%[install_cmake]%C_INFO% Binary: %CMAKE_HOME%\bin\cmake.exe%C_RESET%

endlocal & exit /b 0
