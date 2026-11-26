#!/usr/bin/env bash
# Common functions for MDE4CPP bootstrap scripts

setup_colors() {
    local common_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
    local prop_file="${common_dir}/../colors.properties"
    if [ -f "$prop_file" ]; then
        while IFS='=' read -r key value; do
            if [[ "$key" =~ ^#.* ]] || [[ -z "$key" ]]; then
                continue
            fi
            key=$(echo "$key" | xargs)
            value=$(echo "$value" | tr -d '\r' | xargs)
            export "$key"=$'\033['"$value"
        done < "$prop_file"
    fi
}

print_header() {
    local prefix="$1"
    local message="$2"
    echo "${C_WARN}===========================================================${C_RESET}"
    echo "${C_PURPLE}[${prefix}]${C_WARN} ${message}${C_RESET}"
    echo "${C_WARN}===========================================================${C_RESET}"
}

# Function to read properties file and export variables
load_properties() {
    local prop_file="$1"
    if [ -f "$prop_file" ]; then
        echo "Loading properties from $prop_file..."
        while IFS='=' read -r key value; do
            # Ignore comments and empty lines
            if [[ "$key" =~ ^#.* ]] || [[ -z "$key" ]]; then
                continue
            fi
            # Remove leading/trailing whitespaces and carriage returns
            key=$(echo "$key" | xargs)
            value=$(echo "$value" | tr -d '\r' | xargs)
            export "$key"="$value"
            # echo "  $key=$value"
        done < "$prop_file"
    else
        echo "Error: Properties file $prop_file not found!"
        exit 1
    fi
}

download_file() {
    local url="$1"
    local output="$2"
    if command -v curl >/dev/null 2>&1; then
        curl -fL "$url" -o "$output"
    elif command -v wget >/dev/null 2>&1; then
        wget -O "$output" "$url"
    else
        echo "ERROR: Neither curl nor wget is available to download $url"
        exit 1
    fi
}

get_arch() {
    local arch
    arch="$(uname -m)"
    if [[ "$arch" == "x86_64" ]]; then
        echo "x86_64"
    elif [[ "$arch" == "aarch64" || "$arch" == "arm64" ]]; then
        echo "aarch64"
    else
        echo "unknown"
    fi
}

# Function to automatically load the default and custom properties files
load_mde4cpp_properties_files() {
    local base_dir="${1:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)}"
    local template_file="${base_dir}/MDE4CPP_default.properties"
    local custom_file="${base_dir}/MDE4CPP_custom.properties"

    if [[ -f "$template_file" ]]; then
        load_properties "$template_file"
    fi
    if [[ -f "$custom_file" ]]; then
        load_properties "$custom_file"
    fi
}

# Decide how to handle a version mismatch.
# Returns one of: install, skip, fail
decide_reinstall_action() {
    local tool_tag="$1"
    local installed_version="$2"
    local required_version="$3"
    local force_reinstall="${FORCE_REINSTALL:-false}"

    if [[ "$force_reinstall" == "true" ]]; then
        echo "${C_PURPLE}[${tool_tag}]${C_INFO} FORCE_REINSTALL=true -> reinstalling required version ${required_version}.${C_RESET}" >&2
        echo "install"
        return 0
    fi

    if [[ ! -t 0 || "${CI:-}" == "true" || "${GITHUB_ACTIONS:-}" == "true" ]]; then
        echo "${C_PURPLE}[${tool_tag}]${C_ERROR} ERROR: Version mismatch (found ${installed_version}, required ${required_version}).${C_RESET}" >&2
        echo "${C_PURPLE}[${tool_tag}]${C_ERROR} ERROR: Re-run bootstrap with parameter force_reinstall.${C_RESET}" >&2
        echo "fail"
        return 0
    fi

    read -r -p "[${tool_tag}] Found version ${installed_version}, required ${required_version}. Reinstall required version? [y/N]: " reply
    case "$reply" in
        y|Y|yes|YES)
            echo "install"
            ;;
        *)
            echo "${C_PURPLE}[${tool_tag}]${C_INFO} Keeping existing version ${installed_version}. Skipping installation.${C_RESET}" >&2
            echo "skip"
            ;;
    esac
}

# Auto-load properties if not already set
if [[ -z "${MDE4CPP_JAVA_VERSION:-}" ]]; then
    load_mde4cpp_properties_files "$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
fi

setup_colors
