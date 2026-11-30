@echo off
setlocal EnableExtensions EnableDelayedExpansion

if not defined MDE4CPP_HOME set "MDE4CPP_HOME=%CD%"

call "%~dp0common.bat"

call "%~dp0common.bat" print_header "run_gradle_install" "Running Gradle install to download third-party dependencies..."

call "%MDE4CPP_HOME%\setenv.bat"

cd /D "%MDE4CPP_HOME%"
set "GRADLE_WRAPPER=%MDE4CPP_HOME%\application\tools\gradlew.bat"
if exist "%GRADLE_WRAPPER%" (
    call "%GRADLE_WRAPPER%" install --no-daemon
    if errorlevel 1 (
        echo %C_ERROR%ERROR: Gradle install task failed ^(exit !errorlevel!^)%C_RESET%
        exit /b !errorlevel!
    )
    echo %C_SUCCESS%Gradle install completed successfully.%C_RESET%
) else (
    echo %C_ERROR%ERROR: Gradle wrapper not found at %GRADLE_WRAPPER%%C_RESET%
    exit /b 1
)
