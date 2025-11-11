#!/bin/bash
# HomeVault Quick Start Script for macOS
# Run this script on your Mac to get started

echo "🔐 HomeVault Setup Script"
echo "=========================="
echo ""

# Check if running on macOS
if [[ "$OSTYPE" != "darwin"* ]]; then
    echo "❌ Error: This script must be run on macOS"
    exit 1
fi

# Check Swift version
echo "📌 Checking Swift installation..."
if ! command -v swift &> /dev/null; then
    echo "❌ Swift not found. Please install Xcode from the App Store."
    exit 1
fi

swift --version

# Check if in HomeVault directory
if [ ! -f "Package.swift" ]; then
    echo "❌ Please run this script from the HomeVault directory"
    exit 1
fi

echo ""
echo "✅ Environment looks good!"
echo ""
echo "Choose an option:"
echo "1) Open in Xcode (Recommended)"
echo "2) Build from command line"
echo "3) Run tests"
echo ""
read -p "Enter choice [1-3]: " choice

case $choice in
    1)
        echo "🚀 Opening in Xcode..."
        open Package.swift
        ;;
    2)
        echo "🔨 Building project..."
        swift build
        echo ""
        echo "✅ Build complete!"
        echo ""
        echo "To run the server:"
        echo "  .build/debug/Client"
        ;;
    3)
        echo "🧪 Running tests..."
        swift test
        ;;
    *)
        echo "Invalid choice"
        exit 1
        ;;
esac
