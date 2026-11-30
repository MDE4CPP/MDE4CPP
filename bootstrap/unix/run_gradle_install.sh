#!/usr/bin/env bash

set -e

MDE4CPP_HOME="${MDE4CPP_HOME:-$PWD}"
source "$MDE4CPP_HOME/bootstrap/unix/common.sh"

print_header "run_gradle_install" "Running Gradle install to download third-party dependencies..."

source "$MDE4CPP_HOME/setenv.sh"
cd "$MDE4CPP_HOME"

GRADLE_WRAPPER="$MDE4CPP_HOME/application/tools/gradlew"
if [[ -f "$GRADLE_WRAPPER" ]]; then
    set +e
    "$GRADLE_WRAPPER" install --no-daemon
    GRADLE_EXIT=$?
    set -e
    if [[ $GRADLE_EXIT -ne 0 ]]; then
        echo "${C_ERROR}ERROR: Gradle install task failed (exit $GRADLE_EXIT)${C_RESET}"
        exit $GRADLE_EXIT
    fi
    echo "${C_SUCCESS}Gradle install completed successfully.${C_RESET}"
else
    echo "WARNING: Gradle wrapper not found at $GRADLE_WRAPPER, skipping Gradle install."
fi
