#!/bin/bash
set -e

# Cleanup older app bundle
echo "Cleaning up old app bundles..."
rm -rf "E-Filling Bot App.app"
rm -rf "E-Filling Bot App (Apple Silicon).app"
rm -rf "E-Filling Bot App (Intel).app"
rm -rf "E-FillingFlow.app"
rm -rf "E-FillingFlow (Apple Silicon).app"
rm -rf "E-FillingFlow (Intel).app"

# Compile both architectures separately
echo "Compiling ARM64 (Apple Silicon) in Release mode..."
swift build -c release --arch arm64

echo "Compiling x86_64 (Intel) in Release mode..."
swift build -c release --arch x86_64

# Generate common AppIcon.icns first
echo "Generating icons..."
ICON_FILE=""
if [ -f "e-filling-bot.png" ]; then
    mkdir -p AppIcon.iconset
    sips -z 16 16 e-filling-bot.png --out AppIcon.iconset/icon_16x16.png > /dev/null 2>&1
    sips -z 32 32 e-filling-bot.png --out AppIcon.iconset/icon_16x16@2x.png > /dev/null 2>&1
    sips -z 32 32 e-filling-bot.png --out AppIcon.iconset/icon_32x32.png > /dev/null 2>&1
    sips -z 64 64 e-filling-bot.png --out AppIcon.iconset/icon_32x32@2x.png > /dev/null 2>&1
    sips -z 128 128 e-filling-bot.png --out AppIcon.iconset/icon_128x128.png > /dev/null 2>&1
    sips -z 256 256 e-filling-bot.png --out AppIcon.iconset/icon_128x128@2x.png > /dev/null 2>&1
    sips -z 256 256 e-filling-bot.png --out AppIcon.iconset/icon_256x256.png > /dev/null 2>&1
    sips -z 512 512 e-filling-bot.png --out AppIcon.iconset/icon_256x256@2x.png > /dev/null 2>&1
    sips -z 512 512 e-filling-bot.png --out AppIcon.iconset/icon_512x512.png > /dev/null 2>&1
    sips -z 1024 1024 e-filling-bot.png --out AppIcon.iconset/icon_512x512@2x.png > /dev/null 2>&1
    
    iconutil -c icns AppIcon.iconset
    ICON_FILE="AppIcon.icns"
    rm -rf AppIcon.iconset
    echo "Icons generated successfully from e-filling-bot.png."
elif [ -f "AppIcon.icns" ]; then
    ICON_FILE="AppIcon.icns"
    echo "Using existing AppIcon.icns."
fi

# Function to package app bundle
package_target() {
    local arch=$1
    local name=$2
    local binary_src=$3
    local bundle_dir="${name}.app"
    
    echo "Creating bundle: ${bundle_dir}..."
    rm -rf "${bundle_dir}"
    mkdir -p "${bundle_dir}/Contents/MacOS"
    mkdir -p "${bundle_dir}/Contents/Resources"
    
    echo "Copying binary for ${arch}..."
    cp "${binary_src}" "${bundle_dir}/Contents/MacOS/EFillingBot"
    
    if [ -n "${ICON_FILE}" ] && [ -f "${ICON_FILE}" ]; then
        cp "${ICON_FILE}" "${bundle_dir}/Contents/Resources/AppIcon.icns"
    fi
    
    echo "Writing Info.plist for ${name}..."
    cat <<EOF > "${bundle_dir}/Contents/Info.plist"
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleExecutable</key>
    <string>EFillingBot</string>
    <key>CFBundleIconFile</key>
    <string>AppIcon</string>
    <key>CFBundleIdentifier</key>
    <string>com.example.efillingflow.swiftui.${arch}</string>
    <key>CFBundleName</key>
    <string>${name}</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleShortVersionString</key>
    <string>1.0.0</string>
    <key>CFBundleVersion</key>
    <string>1</string>
    <key>LSMinimumSystemVersion</key>
    <string>13.0</string>
    <key>NSHighResolutionCapable</key>
    <true/>
</dict>
</plist>
EOF
    echo "Created: ${bundle_dir}"
}

# Package both targets
package_target "arm64" "E-FillingFlow (Apple Silicon)" ".build/arm64-apple-macosx/release/EFillingBot"
package_target "x86_64" "E-FillingFlow (Intel)" ".build/x86_64-apple-macosx/release/EFillingBot"

echo "Both app packages created successfully!"
