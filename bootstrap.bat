@echo off
setlocal EnableExtensions EnableDelayedExpansion

REM ########################################
REM # Windows Bootstrap script for MDE4CPP #
REM ########################################

set "PROJECT_DIR=%~dp0"
REM Remove trailing slash for PROJECT_DIR
if "%PROJECT_DIR:~-1%"=="\" set "PROJECT_DIR=%PROJECT_DIR:~0,-1%"

set "FORCE_REINSTALL=false"
:parse_args
if "%~1"=="" goto args_done
if /I "%~1"=="force_reinstall" (
    set "FORCE_REINSTALL=true"
    shift
    goto parse_args
)
if /I "%~1"=="-h" goto show_help
if /I "%~1"=="--help" goto show_help
echo Unknown option: %~1
echo Use: bootstrap.bat [force_reinstall]
exit /b 1

:show_help
echo Usage: bootstrap.bat [force_reinstall]
echo   force_reinstall   Reinstall required tool versions on mismatch ^(also in CI^).
exit /b 0

:args_done

set "SETENV_FILE=%PROJECT_DIR%\setenv.bat"

call "%PROJECT_DIR%\bootstrap\windows\common.bat"

if exist "%SETENV_FILE%" (
    pushd "%PROJECT_DIR%" >nul
    call "%SETENV_FILE%" >nul 2>&1
    popd >nul
)

call "%PROJECT_DIR%\bootstrap\windows\common.bat" print_header "bootstrap" "MDE4CPP Bootstrap Script for Windows"

call "%PROJECT_DIR%\bootstrap\windows\common.bat" print_header "bootstrap" "Installing system tools..."
echo %C_PURPLE%[bootstrap]%C_INFO% FORCE_REINSTALL=!FORCE_REINSTALL!%C_RESET%

call "%PROJECT_DIR%\bootstrap\windows\install_java.bat"
if errorlevel 1 (
    echo %C_ERROR%ERROR: install_java.bat failed ^(exit !errorlevel!^)%C_RESET%
    exit /b !errorlevel!
)

call "%PROJECT_DIR%\bootstrap\windows\install_compiler.bat"
if errorlevel 1 (
    echo %C_ERROR%ERROR: install_compiler.bat failed ^(exit !errorlevel!^)%C_RESET%
    exit /b !errorlevel!
)

call "%PROJECT_DIR%\bootstrap\windows\install_cmake.bat"
if errorlevel 1 (
    echo %C_ERROR%ERROR: install_cmake.bat failed ^(exit !errorlevel!^)%C_RESET%
    exit /b !errorlevel!
)

call "%PROJECT_DIR%\bootstrap\windows\install_eclipse.bat"
if errorlevel 1 (
    echo %C_ERROR%ERROR: install_eclipse.bat failed ^(exit !errorlevel!^)%C_RESET%
    exit /b !errorlevel!
)

call "%PROJECT_DIR%\bootstrap\windows\install_eclipse_plugins.bat"
if errorlevel 1 (
    echo %C_ERROR%ERROR: install_eclipse_plugins.bat failed ^(exit !errorlevel!^)%C_RESET%
    exit /b !errorlevel!
)

call "%PROJECT_DIR%\bootstrap\windows\generate_setenv.bat"
if errorlevel 1 exit /b 1

call "%PROJECT_DIR%\bootstrap\windows\run_gradle_install.bat"
if errorlevel 1 exit /b 1

echo %C_WARN%===========================================================%C_RESET%
echo %C_SUCCESS%Bootstrap completed successfully!%C_RESET%
echo To activate the environment, please run:
echo   call setenv.bat
echo %C_WARN%===========================================================%C_RESET%

endlocal
exit /b 0


