#!/usr/bin/env bash
set -euo pipefail

CONFIG="${1:-release}"
APP_NAME="itsyclaude"
BUILD_DIR=".build/${CONFIG}"
APP_BUNDLE="${APP_NAME}.app"

echo "==> swift build -c ${CONFIG}"
swift build -c "${CONFIG}"

echo "==> assembling ${APP_BUNDLE}"
rm -rf "${APP_BUNDLE}"
mkdir -p "${APP_BUNDLE}/Contents/MacOS"
mkdir -p "${APP_BUNDLE}/Contents/Resources"

cp "${BUILD_DIR}/${APP_NAME}" "${APP_BUNDLE}/Contents/MacOS/${APP_NAME}"
cp "Resources/Info.plist" "${APP_BUNDLE}/Contents/Info.plist"

# Copy any SwiftPM-processed resources bundle alongside binary if present
if [ -d "${BUILD_DIR}/${APP_NAME}_${APP_NAME}.bundle" ]; then
  cp -R "${BUILD_DIR}/${APP_NAME}_${APP_NAME}.bundle" "${APP_BUNDLE}/Contents/Resources/"
fi

# Ad-hoc code signature so macOS lets it launch locally
codesign --force --sign - "${APP_BUNDLE}" >/dev/null 2>&1 || true

echo "==> built ${APP_BUNDLE}"
echo "    run: open ${APP_BUNDLE}"
