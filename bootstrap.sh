#!/usr/bin/env bash
# Main bootstrap script for MDE4CPP

set -e

DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"
MDE4CPP_HOME="$PWD"
export MDE4CPP_HOME

if [ -f "$MDE4CPP_HOME/setenv.sh" ]; then
    # shellcheck disable=SC1090
    source "$MDE4CPP_HOME/setenv.sh"
fi

source "$DIR/bootstrap/unix/common.sh"

FORCE_REINSTALL="false"
for arg in "$@"; do
    case "$arg" in
        force_reinstall)
            FORCE_REINSTALL="true"
            ;;
        -h|--help)
            echo "Usage: ./bootstrap.sh [force_reinstall]"
            echo "  force_reinstall   Reinstall required tool versions on mismatch (also in CI)."
            exit 0
            ;;
        *)
            echo "Unknown option: $arg"
            echo "Use ./bootstrap.sh --help"
            exit 1
            ;;
    esac
done
export FORCE_REINSTALL

OS="$(uname -s)"
OS_DIR=""
case "$OS" in
    Linux*)     
        echo "Detected OS: Linux"
        OS_DIR="Linux"
        ;;
    Darwin*)    
        echo "Detected OS: Mac OS"
        OS_DIR="MacOS"
        ;;
    CYGWIN*|MINGW*|MSYS*) 
        echo "Detected OS: Windows"
        if [ -f "$DIR/bootstrap/Windows/bootstrap.bat" ]; then
            cmd.exe /c "$(cygpath -w "$DIR/bootstrap/Windows/bootstrap.bat")"
        else
            echo "Windows script not found."
            exit 1
        fi
        exit 0
        ;;
    *)          
        echo "Detected OS: Unknown ($OS)"
        echo "Cannot bootstrap automatically."
        exit 1
        ;;
esac

print_header "bootstrap" "Installing system tools for $OS_DIR..."
echo "${C_PURPLE}[bootstrap]${C_INFO} FORCE_REINSTALL=${FORCE_REINSTALL}${C_RESET}"

if [ "$OS_DIR" = "MacOS" ]; then
    echo "${C_PURPLE}[bootstrap]${C_INFO} Checking Homebrew...${C_RESET}"
    if ! command -v brew &> /dev/null; then
        echo "${C_PURPLE}[bootstrap]${C_INFO} Homebrew not found. Installing Homebrew...${C_RESET}"
        /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
        eval "$(/opt/homebrew/bin/brew shellenv 2>/dev/null || /usr/local/bin/brew shellenv 2>/dev/null)"
    else
        echo "${C_PURPLE}[bootstrap]${C_SUCCESS} Homebrew is installed.${C_RESET}"
    fi
fi

bash "$DIR/bootstrap/unix/install_java.sh"
if [ $? -ne 0 ]; then echo "${C_PURPLE}[bootstrap]${C_ERROR} ERROR: install_java.sh failed${C_RESET}"; exit 1; fi

bash "$DIR/bootstrap/unix/install_compiler.sh"
if [ $? -ne 0 ]; then echo "${C_PURPLE}[bootstrap]${C_ERROR} ERROR: install_compiler.sh failed${C_RESET}"; exit 1; fi

bash "$DIR/bootstrap/unix/install_cmake.sh"
if [ $? -ne 0 ]; then echo "${C_PURPLE}[bootstrap]${C_ERROR} ERROR: install_cmake.sh failed${C_RESET}"; exit 1; fi

bash "$DIR/bootstrap/unix/install_eclipse.sh"
if [ $? -ne 0 ]; then echo "${C_PURPLE}[bootstrap]${C_ERROR} ERROR: install_eclipse.sh failed${C_RESET}"; exit 1; fi

bash "$DIR/bootstrap/unix/install_eclipse_plugins.sh"
if [ $? -ne 0 ]; then echo "${C_PURPLE}[bootstrap]${C_ERROR} ERROR: install_eclipse_plugins.sh failed${C_RESET}"; exit 1; fi

bash "$DIR/bootstrap/unix/generate_setenv.sh"
if [ $? -ne 0 ]; then echo "${C_PURPLE}[bootstrap]${C_ERROR} ERROR: generate_setenv.sh failed${C_RESET}"; exit 1; fi

bash "$DIR/bootstrap/unix/run_gradle_install.sh"
if [ $? -ne 0 ]; then echo "${C_PURPLE}[bootstrap]${C_ERROR} ERROR: run_gradle_install.sh failed${C_RESET}"; exit 1; fi

echo "${C_WARN}===========================================================${C_RESET}"
echo "${C_SUCCESS}Bootstrap completed successfully!${C_RESET}"
echo "To activate the environment, please run:"
echo "  source setenv.sh"
echo "${C_WARN}===========================================================${C_RESET}"
