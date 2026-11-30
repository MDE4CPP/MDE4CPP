@echo off
REM Common functions for MDE4CPP Windows bootstrap scripts
REM %PROJECT_DIR% variable is set in bootstrap.bat file

if "%~1"=="load_properties" goto :load_properties
if "%~1"=="setup_colors" goto :setup_colors
if "%~1"=="print_header" goto :print_header
if "%~1"=="download_file" goto :download_file
if "%~1"=="decide_reinstall_action" goto :decide_reinstall_action
if "%~1"=="ask_path_with_default" goto :ask_path_with_default
if "%~1"=="" goto :auto_load
exit /b 0

:auto_load
call :setup_colors
if not defined MDE4CPP_JAVA_VERSION (
    call :load_properties
)
exit /b 0

:load_properties
set "TEMPLATE_FILE=%PROJECT_DIR%\MDE4CPP_default.properties"
set "CUSTOM_FILE=%PROJECT_DIR%\MDE4CPP_custom.properties"

if exist "%TEMPLATE_FILE%" call :parse_properties_file "%TEMPLATE_FILE%"
if exist "%CUSTOM_FILE%" call :parse_properties_file "%CUSTOM_FILE%"
exit /b 0

:parse_properties_file
for /f "usebackq eol=# tokens=1* delims==" %%A in ("%~1") do (
    call :trim_ws "%%~A" KEY
    call :trim_ws "%%~B" VAL
    if defined KEY if defined VAL call set "%%KEY%%=%%VAL%%"
)
exit /b 0

:setup_colors
for /F %%a in ('echo prompt $E ^| cmd') do set "ESC=%%a"
if not exist "%PROJECT_DIR%\bootstrap\colors.properties" exit /b 0
for /f "usebackq eol=# tokens=1* delims==" %%A in ("%PROJECT_DIR%\bootstrap\colors.properties") do (
    call :trim_ws "%%~A" KEY
    call :trim_ws "%%~B" VAL
    if defined KEY if defined VAL call set "%%KEY%%=%%ESC%%[%%VAL%%"
)
exit /b 0

:trim_ws
setlocal EnableExtensions DisableDelayedExpansion
set "STR=%~1"
for /f "tokens=* delims= " %%T in ("%STR%") do set "STR=%%T"
:trim_ws_right
if not defined STR goto trim_ws_done
if "%STR:~-1%"==" " (
    set "STR=%STR:~0,-1%"
    goto trim_ws_right
)
:trim_ws_done
endlocal & set "%~2=%STR%"
exit /b 0

:print_header
echo %C_WARN%===========================================================%C_RESET%
echo %C_PURPLE%[%~2]%C_WARN% %~3%C_RESET%
echo %C_WARN%===========================================================%C_RESET%
exit /b 0

:download_file
REM Usage: call "%~dp0common.bat" download_file "URL" "DESTINATION"
set "URL=%~2"
set "DEST=%~3"
if exist "%DEST%" del /q "%DEST%" >nul 2>&1

where certutil >nul 2>&1
if not errorlevel 1 (
    certutil -urlcache -split -f "%URL%" "%DEST%" >nul 2>&1
    if not errorlevel 1 if exist "%DEST%" exit /b 0
)

where bitsadmin >nul 2>&1
if not errorlevel 1 (
    bitsadmin /transfer mde4cpp_download /download /priority normal "%URL%" "%DEST%" >nul 2>&1
    if not errorlevel 1 if exist "%DEST%" exit /b 0
)

echo %C_ERROR%ERROR: Download failed for %URL%%C_RESET%
echo %C_ERROR%ERROR: Required downloader not available ^(certutil/bitsadmin^).%C_RESET%
exit /b 1
exit /b 0

:decide_reinstall_action
setlocal EnableExtensions EnableDelayedExpansion
set "TOOL_TAG=%~2"
set "INSTALLED_VERSION=%~3"
set "REQUIRED_VERSION=%~4"
set "ACTION=skip"

if /I "!FORCE_REINSTALL!"=="true" (
    echo %C_PURPLE%[!TOOL_TAG!]%C_INFO% FORCE_REINSTALL=true ^- reinstalling required version !REQUIRED_VERSION!.%C_RESET%
    set "ACTION=install"
    goto decide_done
)

if /I "!CI!"=="true" (
    echo %C_PURPLE%[!TOOL_TAG!]%C_ERROR% ERROR: Version mismatch ^(found !INSTALLED_VERSION!, required !REQUIRED_VERSION!^).%C_RESET%
    echo %C_PURPLE%[!TOOL_TAG!]%C_ERROR% ERROR: Re-run bootstrap with parameter force_reinstall.%C_RESET%
    set "ACTION=fail"
    goto decide_done
)
if /I "!GITHUB_ACTIONS!"=="true" (
    echo %C_PURPLE%[!TOOL_TAG!]%C_ERROR% ERROR: Version mismatch ^(found !INSTALLED_VERSION!, required !REQUIRED_VERSION!^).%C_RESET%
    echo %C_PURPLE%[!TOOL_TAG!]%C_ERROR% ERROR: Re-run bootstrap with parameter force_reinstall.%C_RESET%
    set "ACTION=fail"
    goto decide_done
)

set "USER_INPUT="
set /P USER_INPUT=[!TOOL_TAG!] Found version !INSTALLED_VERSION!, required !REQUIRED_VERSION!. Reinstall required version? [y/N]: 
if /I "!USER_INPUT!"=="y" (
    set "ACTION=install"
) else if /I "!USER_INPUT!"=="yes" (
    set "ACTION=install"
) else (
    echo %C_PURPLE%[!TOOL_TAG!]%C_INFO% Keeping existing version !INSTALLED_VERSION!. Skipping installation.%C_RESET%
    set "ACTION=skip"
)

:decide_done
endlocal & set "%~5=%ACTION%"
exit /b 0

:ask_path_with_default
setlocal EnableExtensions EnableDelayedExpansion
set "TAG=%~2"
set "PROMPT_TEXT=%~3"
set "DEFAULT_VALUE=%~4"
set "ANSWER="

if /I "%FORCE_REINSTALL%"=="true" (
    set "ANSWER=!DEFAULT_VALUE!"
    goto ask_path_done
)

set /P ANSWER=[!TAG!] !PROMPT_TEXT! [!DEFAULT_VALUE!]: 
if not defined ANSWER set "ANSWER=!DEFAULT_VALUE!"

:ask_path_done
endlocal & set "%~5=%ANSWER%"
exit /b 0
