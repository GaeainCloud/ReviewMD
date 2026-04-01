#!/bin/bash

# 创建 macOS 应用程序图标 (.icns)

set -euo pipefail

ICONSET_DIR="AppIcon.iconset"
ICNS_FILE="AppIcon.icns"
RENDER_SCRIPT="scripts/render_app_icon.swift"

echo "创建应用程序图标..."

if ! command -v swift >/dev/null 2>&1; then
    echo "错误: 找不到 swift，无法生成图标"
    exit 1
fi

if ! command -v iconutil >/dev/null 2>&1; then
    echo "错误: 找不到 iconutil，无法打包 .icns"
    exit 1
fi

if [ ! -f "${RENDER_SCRIPT}" ]; then
    echo "错误: 找不到图标渲染脚本 ${RENDER_SCRIPT}"
    exit 1
fi

rm -rf "${ICONSET_DIR}"

echo "生成不同尺寸的图标..."
swift "${RENDER_SCRIPT}" "${ICONSET_DIR}"

echo "创建 .icns 文件..."
rm -f "${ICNS_FILE}"
iconutil -c icns "${ICONSET_DIR}" -o "${ICNS_FILE}"

rm -rf "${ICONSET_DIR}"

echo "✅ 图标创建完成: ${ICNS_FILE}"
