#!/bin/bash
#
# package.sh - Package Anura OS apps into zip files for distribution
#
# This script packages each app in the app-sources/ directory into a
# zip file under apps/, ready for distribution via the app store.
#
# Usage:
#   ./package.sh              # Package all apps
#   ./package.sh <app-name>   # Package a specific app
#
# Directory structure:
#   app-sources/
#     sample-app/
#       manifest.json
#       index.html
#       ...
#   apps/
#     sample-app.zip    (generated)
#

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SOURCE_DIR="${SCRIPT_DIR}/app-sources"
OUTPUT_DIR="${SCRIPT_DIR}/apps"

# Colors for output (disabled if not a terminal)
if [ -t 1 ]; then
    GREEN='\033[0;32m'
    YELLOW='\033[1;33m'
    RED='\033[0;31m'
    BLUE='\033[0;34m'
    NC='\033[0m'
else
    GREEN=''
    YELLOW=''
    RED=''
    BLUE=''
    NC=''
fi

log_info()  { echo -e "${BLUE}[INFO]${NC}  $*"; }
log_ok()    { echo -e "${GREEN}[OK]${NC}    $*"; }
log_warn()  { echo -e "${YELLOW}[WARN]${NC}  $*"; }
log_error() { echo -e "${RED}[ERROR]${NC} $*" >&2; }

usage() {
    echo "Usage: $(basename "$0") [options] [app-name]"
    echo ""
    echo "Package Anura OS apps into zip files for distribution."
    echo ""
    echo "Options:"
    echo "  -h, --help     Show this help message"
    echo "  -c, --clean    Remove existing zips before packaging"
    echo "  -l, --list     List available apps without packaging"
    echo ""
    echo "Arguments:"
    echo "  app-name       Package only the specified app (default: all apps)"
    echo ""
    echo "Directory structure:"
    echo "  app-sources/<app-name>/    Source files for each app"
    echo "  apps/<app-name>.zip        Generated zip files"
}

# Check that zip is available
check_dependencies() {
    if ! command -v zip &> /dev/null; then
        log_error "'zip' command not found. Please install it:"
        log_error "  sudo apt-get install zip"
        exit 1
    fi
}

# Validate an app source directory has the minimum required files
validate_app() {
    local app_dir="$1"
    local app_name
    app_name="$(basename "$app_dir")"
    local valid=true

    if [ ! -f "${app_dir}/manifest.json" ]; then
        log_warn "${app_name}: missing manifest.json (recommended for Anura OS apps)"
    fi

    # Check the directory is not empty
    if [ -z "$(ls -A "$app_dir" 2>/dev/null)" ]; then
        log_error "${app_name}: source directory is empty"
        valid=false
    fi

    if [ "$valid" = false ]; then
        return 1
    fi
    return 0
}

# Package a single app into a zip
package_app() {
    local app_dir="$1"
    local app_name
    app_name="$(basename "$app_dir")"
    local zip_path="${OUTPUT_DIR}/${app_name}.zip"

    log_info "Packaging '${app_name}'..."

    # Validate source directory
    if ! validate_app "$app_dir"; then
        log_error "Skipping '${app_name}' due to validation errors"
        return 1
    fi

    # Remove old zip if it exists
    if [ -f "$zip_path" ]; then
        rm "$zip_path"
    fi

    # Create zip from the app source directory
    # Use -j to not store directory paths, or use the directory structure
    # We cd into app-sources so the zip contains <app-name>/files
    (cd "${SOURCE_DIR}" && zip -r "${zip_path}" "${app_name}/" -x "${app_name}/.*")

    if [ -f "$zip_path" ]; then
        local size
        size=$(du -h "$zip_path" | cut -f1)
        log_ok "Created ${zip_path} (${size})"
    else
        log_error "Failed to create ${zip_path}"
        return 1
    fi
}

# Main
main() {
    local clean=false
    local list_only=false
    local target_app=""

    # Parse arguments
    while [[ $# -gt 0 ]]; do
        case "$1" in
            -h|--help)
                usage
                exit 0
                ;;
            -c|--clean)
                clean=true
                shift
                ;;
            -l|--list)
                list_only=true
                shift
                ;;
            -*)
                log_error "Unknown option: $1"
                usage
                exit 1
                ;;
            *)
                target_app="$1"
                shift
                ;;
        esac
    done

    check_dependencies

    # Verify source directory exists
    if [ ! -d "$SOURCE_DIR" ]; then
        log_error "Source directory not found: ${SOURCE_DIR}"
        log_info "Create it and add your app directories:"
        log_info "  mkdir -p app-sources/my-app"
        log_info "  # Add your app files to app-sources/my-app/"
        log_info "  ./package.sh"
        exit 1
    fi

    # Find all app directories (non-hidden subdirectories of app-sources)
    local apps=()
    if [ -n "$target_app" ]; then
        if [ ! -d "${SOURCE_DIR}/${target_app}" ]; then
            log_error "App not found: ${target_app}"
            log_info "Available apps:"
            for d in "${SOURCE_DIR}"/*/; do
                [ -d "$d" ] && echo "  - $(basename "$d")"
            done
            exit 1
        fi
        apps=("${SOURCE_DIR}/${target_app}")
    else
        for d in "${SOURCE_DIR}"/*/; do
            [ -d "$d" ] && apps+=("$d")
        done
    fi

    if [ ${#apps[@]} -eq 0 ]; then
        log_warn "No apps found in ${SOURCE_DIR}/"
        log_info "Add app directories to app-sources/ and run again."
        exit 0
    fi

    # List mode
    if [ "$list_only" = true ]; then
        log_info "Available apps (${#apps[@]}):"
        for app_dir in "${apps[@]}"; do
            local name
            name="$(basename "$app_dir")"
            local file_count
            file_count=$(find "$app_dir" -type f | wc -l)
            echo "  - ${name} (${file_count} files)"
        done
        exit 0
    fi

    # Ensure output directory exists
    mkdir -p "$OUTPUT_DIR"

    # Clean mode
    if [ "$clean" = true ]; then
        log_info "Cleaning existing zip files in ${OUTPUT_DIR}/"
        rm -f "${OUTPUT_DIR}"/*.zip
    fi

    # Package each app
    local success=0
    local failed=0

    for app_dir in "${apps[@]}"; do
        if package_app "$app_dir"; then
            success=$((success + 1))
        else
            failed=$((failed + 1))
        fi
    done

    # Summary
    echo ""
    log_info "Packaging complete: ${success} succeeded, ${failed} failed"

    if [ "$failed" -gt 0 ]; then
        exit 1
    fi
}

main "$@"
