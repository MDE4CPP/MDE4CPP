#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${SCRIPT_DIR}/common.sh"

print_header "installCompiler" "Running Compiler installation..."

echo "${C_PURPLE}[install_compiler]${C_ORANGE} MDE4CPP_COMPILER_VERSION=${MDE4CPP_COMPILER_VERSION:-}${C_RESET}"
if [[ -z "${MDE4CPP_COMPILER_VERSION:-}" ]]; then
    echo "${C_PURPLE}[install_compiler]${C_ERROR} ERROR: MDE4CPP_COMPILER_VERSION is not set.${C_RESET}"
    exit 1
fi

FORCE_REINSTALL="${FORCE_REINSTALL:-false}"

if [ "$(uname -s)" = "Darwin" ]; then
    GCC_MAJOR="${MDE4CPP_COMPILER_VERSION%%.*}"
    if command -v "g++-$GCC_MAJOR" >/dev/null 2>&1; then
        echo "${C_PURPLE}[install_compiler]${C_SUCCESS} g++-$GCC_MAJOR is already installed.${C_RESET}"
        exit 0
    fi
    echo "${C_PURPLE}[install_compiler]${C_INFO} Installing gcc@$GCC_MAJOR via Homebrew...${C_RESET}"
    brew install "gcc@$GCC_MAJOR"
else
    # Linux logic
    GPP_PATH=""
    CPP_PATH=""

    if command -v g++ >/dev/null 2>&1; then
      INSTALLED_GCC="$(g++ -dumpfullversion 2>&1)"
      if [[ "${INSTALLED_GCC}" == "${MDE4CPP_COMPILER_VERSION}"* ]]; then
        echo "${C_PURPLE}[install_compiler]${C_SUCCESS} GCC ${INSTALLED_GCC} is already installed. Skipping.${C_RESET}"
        exit 0
      fi
      action="$(decide_reinstall_action "install_compiler" "${INSTALLED_GCC}" "${MDE4CPP_COMPILER_VERSION}")"
      case "$action" in
        install) ;;
        skip) exit 0 ;;
        fail) exit 1 ;;
      esac
      echo "${C_PURPLE}[install_compiler]${C_INFO} Installing GCC ${MDE4CPP_COMPILER_VERSION}.${C_RESET}"
    else
      echo "${C_PURPLE}[install_compiler]${C_INFO} GCC is not installed. Installing GCC ${MDE4CPP_COMPILER_VERSION}.${C_RESET}"
    fi

    pkg_mgr=""
    install_cmd=""
    update_cmd=""
    install_pkgs=""

    if command -v apt-get >/dev/null 2>&1; then
      pkg_mgr="apt"
      update_cmd="apt-get update"
      install_cmd="apt-get install -y"
      install_pkgs="g++-${MDE4CPP_COMPILER_VERSION%%.*} gcc-${MDE4CPP_COMPILER_VERSION%%.*} make"
    elif command -v dnf >/dev/null 2>&1; then
      pkg_mgr="dnf"
      update_cmd="dnf makecache"
      install_cmd="dnf install -y"
      install_pkgs="gcc-c++ gcc make"
    elif command -v yum >/dev/null 2>&1; then
      pkg_mgr="yum"
      update_cmd="yum makecache"
      install_cmd="yum install -y"
      install_pkgs="gcc-c++ gcc make"
    elif command -v zypper >/dev/null 2>&1; then
      pkg_mgr="zypper"
      update_cmd="zypper refresh"
      install_cmd="zypper install -yn"
      install_pkgs="gcc-c++ gcc make"
    elif command -v pacman >/dev/null 2>&1; then
      pkg_mgr="pacman"
      update_cmd="pacman -Sy --noconfirm"
      install_cmd="pacman -S --noconfirm"
      install_pkgs="gcc make"
    else
      echo "${C_PURPLE}[install_compiler]${C_ERROR} ERROR: No supported package manager found.${C_RESET}"
      exit 1
    fi

    echo "${C_PURPLE}[install_compiler]${C_INFO} Using package manager: ${pkg_mgr}${C_RESET}"
    sudo ${update_cmd}
    sudo ${install_cmd} ${install_pkgs}

    if [[ "${pkg_mgr}" == "apt" ]] && command -v update-alternatives >/dev/null 2>&1; then
      sudo update-alternatives --install /usr/bin/gcc gcc "/usr/bin/gcc-${MDE4CPP_COMPILER_VERSION%%.*}" 100
      sudo update-alternatives --install /usr/bin/g++ g++ "/usr/bin/g++-${MDE4CPP_COMPILER_VERSION%%.*}" 100
    fi

    if [[ -z "${GPP_PATH}" ]]; then
      GPP_PATH="$(command -v g++ || true)"
    fi
    if [[ -z "${CPP_PATH}" ]]; then
      CPP_PATH="$(command -v "cpp-${MDE4CPP_COMPILER_VERSION%%.*}" || command -v cpp || true)"
    fi

    if [[ -n "${GPP_PATH}" && -n "${CPP_PATH}" ]]; then
      echo "${C_PURPLE}[install_compiler]${C_INFO} Installed compiler versions:${C_RESET}"
      "${GPP_PATH}" --version | head -n1
      "${CPP_PATH}" --version | head -n1
    else
      echo "${C_PURPLE}[install_compiler]${C_INFO} WARNING: Could not detect g++ or cpp path after installation.${C_RESET}"
    fi
fi
