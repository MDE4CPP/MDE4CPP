@echo off
setlocal EnableExtensions EnableDelayedExpansion

call "%~dp0common.bat"
if errorlevel 1 exit /b 1

if not defined MDE4CPP_HOME set "MDE4CPP_HOME=%CD%"

call "%~dp0common.bat" print_header "installJava" "Running Java installation..."

echo %C_PURPLE%[install_java]%C_ORANGE% MDE4CPP_JAVA_VERSION=!MDE4CPP_JAVA_VERSION!%C_RESET%
if "!MDE4CPP_JAVA_VERSION!"=="" (
    echo %C_PURPLE%[install_java]%C_ERROR% ERROR: MDE4CPP_JAVA_VERSION is not set.%C_RESET%
    exit /b 1
)

REM Detect existing Java installation using multiple strategies.
set "JAVA_EXE="

REM Read JAVA_HOME from system registry
for /f "tokens=2*" %%A in ('reg query "HKLM\SYSTEM\CurrentControlSet\Control\Session Manager\Environment" /v JAVA_HOME 2^>nul ^| findstr /I "JAVA_HOME"') do (
    if exist "%%B\bin\java.exe" (
        set "JAVA_EXE=%%B\bin\java.exe"
        echo %C_PURPLE%[install_java]%C_INFO% Found Java via registry: %%B%C_RESET%
    )
)

REM Scan common installation directories
if not defined JAVA_EXE (
    for %%V in ("Eclipse Adoptium" "Java") do (
        if not defined JAVA_EXE (
            for /d %%I in ("%ProgramFiles%\%%~V\jdk-!MDE4CPP_JAVA_VERSION!*") do (
                if exist "%%~fI\bin\java.exe" (
                    set "JAVA_EXE=%%~fI\bin\java.exe"
                    echo %C_PURPLE%[install_java]%C_INFO% Found Java at: %%~fI%C_RESET%
                )
            )
        )
    )
)

REM Check current PATH
if not defined JAVA_EXE (
    where java >nul 2>&1
    if not errorlevel 1 (
        for /f "delims=" %%P in ('where java') do set "JAVA_EXE=%%P"
    )
)

REM Parse the major version from the discovered Java executable
set "INSTALLED_MAJOR="
set "EXPORT_JAVA_HOME="
if defined JAVA_EXE (
    for %%J in ("!JAVA_EXE!\..\..") do set "EXPORT_JAVA_HOME=%%~fJ"
    for /f "tokens=3" %%A in ('""!JAVA_EXE!" -version 2^>^&1 ^| findstr /I "version""') do (
        for /f "tokens=1 delims=." %%B in ("%%~A") do (
            if not defined INSTALLED_MAJOR set "INSTALLED_MAJOR=%%B"
        )
    )
)

if defined INSTALLED_MAJOR (
    if "!INSTALLED_MAJOR!"=="!MDE4CPP_JAVA_VERSION!" (
        echo %C_PURPLE%[install_java]%C_SUCCESS% Java !MDE4CPP_JAVA_VERSION! is already installed. Skipping.%C_RESET%
        endlocal & set "JAVA_HOME=%EXPORT_JAVA_HOME%" & exit /b 0
    )
    set "REINSTALL_ACTION=skip"
    call "%~dp0common.bat" decide_reinstall_action "install_java" "!INSTALLED_MAJOR!" "!MDE4CPP_JAVA_VERSION!" REINSTALL_ACTION
    if /I "!REINSTALL_ACTION!"=="fail" exit /b 1
    if /I "!REINSTALL_ACTION!"=="skip" endlocal & set "JAVA_HOME=%EXPORT_JAVA_HOME%" & exit /b 0
) else (
    echo %C_PURPLE%[install_java]%C_INFO% Java !MDE4CPP_JAVA_VERSION! not detected. Installing.%C_RESET%
)

REM Resolve Java install directory from setenv.bat or checkout-local default.
if not defined JAVA_HOME set "JAVA_HOME=%MDE4CPP_HOME%\..\tools\java\jdk-%MDE4CPP_JAVA_VERSION%"
call "%~dp0common.bat" ask_path_with_default "install_java" "Java installation directory" "%JAVA_HOME%" JAVA_HOME

if not defined JAVA_HOME (
    echo %C_PURPLE%[install_java]%C_ERROR% ERROR: Installation directory is required.%C_RESET%
    exit /b 1
)

REM Install from Eclipse Temurin archive into selected directory.
set "ECLIPSE_TEMURIN_URL=https://api.adoptium.net/v3/binary/latest/!MDE4CPP_JAVA_VERSION!/ga/windows/x64/jdk/hotspot/normal/eclipse"
for %%I in ("%JAVA_HOME%\..") do set "JAVA_TARGET_BASE=%%~fI"
set "TMP_DIR=%MDE4CPP_HOME%\..\install_tmp\java"
set "ARCHIVE_PATH=%TMP_DIR%\openjdk.zip"
set "EXTRACT_DIR=%TMP_DIR%\extracted"
set "EXTRACTED_JDK_DIR="

echo [install_java] Fetching Eclipse Temurin JDK !MDE4CPP_JAVA_VERSION! archive...
if exist "%TMP_DIR%" rmdir /s /q "%TMP_DIR%"
mkdir "%TMP_DIR%" >nul 2>&1
mkdir "%EXTRACT_DIR%" >nul 2>&1
curl.exe -fL --output "%ARCHIVE_PATH%" "%ECLIPSE_TEMURIN_URL%"
if errorlevel 1 (
    echo %C_PURPLE%[install_java]%C_ERROR% ERROR: Java download failed.%C_RESET%
    exit /b 1
)
powershell -NoProfile -ExecutionPolicy Bypass -Command "Expand-Archive -Path '%ARCHIVE_PATH%' -DestinationPath '%EXTRACT_DIR%' -Force"
if errorlevel 1 (
    echo %C_PURPLE%[install_java]%C_ERROR% ERROR: Java archive extraction failed.%C_RESET%
    rmdir /s /q "%TMP_DIR%" >nul 2>&1
    exit /b 1
)

for /d %%I in ("%EXTRACT_DIR%\jdk*") do (
    if not defined EXTRACTED_JDK_DIR set "EXTRACTED_JDK_DIR=%%~fI"
)

if not defined EXTRACTED_JDK_DIR (
    echo %C_PURPLE%[install_java]%C_ERROR% ERROR: Extracted JDK directory not found.%C_RESET%
    rmdir /s /q "%TMP_DIR%" >nul 2>&1
    exit /b 1
)

if not exist "%JAVA_TARGET_BASE%" mkdir "%JAVA_TARGET_BASE%" >nul 2>&1
if exist "%JAVA_HOME%" rmdir /s /q "%JAVA_HOME%"
robocopy "%EXTRACTED_JDK_DIR%" "%JAVA_HOME%" /E >nul
if not exist "%JAVA_HOME%\bin\java.exe" (
    echo %C_PURPLE%[install_java]%C_ERROR% ERROR: java.exe not found after installation.%C_RESET%
    rmdir /s /q "%TMP_DIR%" >nul 2>&1
    exit /b 1
)

rmdir /s /q "%TMP_DIR%" >nul 2>&1

:verify
REM Verify installation succeeded.
set "VERIFY_JAVA="
if exist "%JAVA_HOME%\bin\java.exe" set "VERIFY_JAVA=%JAVA_HOME%"
if defined VERIFY_JAVA (
    echo %C_PURPLE%[install_java]%C_SUCCESS% Verified: Java installed at !VERIFY_JAVA!%C_RESET%
    "!VERIFY_JAVA!\bin\java.exe" -version 2>&1
    endlocal & set "JAVA_HOME=%VERIFY_JAVA%" & exit /b 0
)

echo %C_PURPLE%[install_java]%C_ERROR% ERROR: Java installation could not be verified.%C_RESET%
echo [install_java] Checked path: %JAVA_HOME%
exit /b 1
