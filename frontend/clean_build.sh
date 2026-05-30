#!/bin/bash

# Exit on error
set -e

# Add log level selector with default to INFO
LOG_LEVEL=${1:-info}

case $LOG_LEVEL in
    info|debug|trace)
        export RUST_LOG=$LOG_LEVEL
        ;;
    *)
        echo "Invalid log level: $LOG_LEVEL. Valid options: info, debug, trace"
        exit 1
        ;;
esac

# Check and install CMake if needed
echo "Checking CMake version..."
if ! command -v cmake &> /dev/null; then
    if command -v brew &> /dev/null; then
        echo "CMake not found. Installing via Homebrew..."
        brew install cmake
    else
        echo "CMake not found. Please install CMake (3.5+)."
        exit 1
    fi
else
    CMAKE_VERSION=$(cmake --version | head -n1 | awk '{print $3}')
    LOWEST=$(printf '%s\n' "$CMAKE_VERSION" "3.5" | sort -V | head -n1)
    if [ "$LOWEST" = "$CMAKE_VERSION" ] && [ "$CMAKE_VERSION" != "3.5" ]; then
        if command -v brew &> /dev/null; then
            echo "CMake version $CMAKE_VERSION is too old. Updating via Homebrew..."
            brew upgrade cmake
        else
            echo "CMake version $CMAKE_VERSION is too old (needs 3.5+). Please update CMake manually."
            exit 1
        fi
    else
        echo "CMake version $CMAKE_VERSION is OK."
    fi
fi

# Clean up previous builds
echo "Cleaning up previous builds..."
rm -rf target/
rm -rf src-tauri/target
rm -rf src-tauri/gen

# Clean up npm, pnp and next
echo "Cleaning up npm, pnp and next..."
rm -rf node_modules
rm -rf .next
rm -rf .pnp.cjs
rm -rf out

echo "Installing dependencies..."
pnpm install

# Build the Next.js application first
echo "Building Next.js application..."
pnpm run build

# Set environment variables for the build
export APPIMAGELAUNCHER_DISABLE=1

echo "Building Tauri app..."
pnpm run tauri build
sleep

