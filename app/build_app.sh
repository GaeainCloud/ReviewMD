#!/bin/bash

# 构建 ReviewMD 应用程序包

set -euo pipefail

APP_NAME="ReviewMD"
SOURCE_DIR="../source"
BUILD_DIR="${SOURCE_DIR}/.build"
APP_DIR="${APP_NAME}.app"
CONTENTS_DIR="${APP_DIR}/Contents"
MACOS_DIR="${CONTENTS_DIR}/MacOS"
RESOURCES_DIR="${CONTENTS_DIR}/Resources"
SIGN_IDENTITY="${REVIEWMD_SIGN_IDENTITY:--}"
RELEASE_VERSION="${REVIEWMD_VERSION:-}"
BUILD_NUMBER="${REVIEWMD_BUILD_NUMBER:-}"
PLIST_BUDDY="/usr/libexec/PlistBuddy"

echo "开始构建 ${APP_NAME}..."

# 检查源代码目录
if [ ! -d "${SOURCE_DIR}" ]; then
    echo "错误: 找不到源代码目录 ${SOURCE_DIR}"
    exit 1
fi

# 清理旧的构建
if [ -d "${APP_DIR}" ]; then
    echo "清理旧的应用程序包..."
    rm -rf "${APP_DIR}"
fi

# 切换到源代码目录构建
echo "编译 Swift 包..."
cd "${SOURCE_DIR}"
swift build -c release
cd - > /dev/null

# 重新生成图标，确保打包始终带上最新版本
echo "生成应用程序图标..."
if [ -f "${SOURCE_DIR}/scripts/create_icon.sh" ]; then
    cd "${SOURCE_DIR}"
    ./scripts/create_icon.sh
    cd - > /dev/null
else
    echo "错误: 找不到图标生成脚本"
    exit 1
fi

# 创建应用程序包结构
echo "创建应用程序包结构..."
mkdir -p "${MACOS_DIR}"
mkdir -p "${RESOURCES_DIR}"

# 复制可执行文件
echo "复制可执行文件..."
EXECUTABLE_PATH="${BUILD_DIR}/release/${APP_NAME}"
if [ -f "${EXECUTABLE_PATH}" ]; then
    cp "${EXECUTABLE_PATH}" "${MACOS_DIR}/${APP_NAME}"
    chmod +x "${MACOS_DIR}/${APP_NAME}"
else
    echo "错误: 找不到可执行文件 ${EXECUTABLE_PATH}"
    exit 1
fi

# 复制 Info.plist
echo "复制 Info.plist..."
if [ -f "${SOURCE_DIR}/Info.plist" ]; then
    cp "${SOURCE_DIR}/Info.plist" "${CONTENTS_DIR}/Info.plist"
else
    echo "错误: 找不到 Info.plist"
    exit 1
fi

if [ -n "${RELEASE_VERSION}" ]; then
    echo "写入版本号: ${RELEASE_VERSION}"
    "${PLIST_BUDDY}" -c "Set :CFBundleShortVersionString ${RELEASE_VERSION}" "${CONTENTS_DIR}/Info.plist"
fi

if [ -n "${BUILD_NUMBER}" ]; then
    echo "写入构建号: ${BUILD_NUMBER}"
    "${PLIST_BUDDY}" -c "Set :CFBundleVersion ${BUILD_NUMBER}" "${CONTENTS_DIR}/Info.plist"
fi

# 创建 PkgInfo
echo "APPL????" > "${CONTENTS_DIR}/PkgInfo"

# 复制图标
if [ -f "${SOURCE_DIR}/AppIcon.icns" ]; then
    echo "复制应用程序图标..."
    cp "${SOURCE_DIR}/AppIcon.icns" "${RESOURCES_DIR}/AppIcon.icns"
else
    echo "警告: 找不到 AppIcon.icns，应用程序将使用默认图标"
fi

# 清理扩展属性，避免签名时把无关元数据带进包里
echo "清理应用程序包扩展属性..."
xattr -cr "${APP_DIR}" || true

# 对整个 bundle 做签名。默认使用 ad-hoc，方便本机测试；
# 若提供 REVIEWMD_SIGN_IDENTITY，则使用正式证书。
if [ "${SIGN_IDENTITY}" = "-" ]; then
    echo "执行 ad-hoc 签名..."
else
    echo "使用签名身份: ${SIGN_IDENTITY}"
fi

codesign --force --deep --sign "${SIGN_IDENTITY}" "${APP_DIR}"
codesign --verify --deep --strict --verbose=2 "${APP_DIR}"

echo ""
echo "✅ 构建完成！"
echo "应用程序包位置: $(pwd)/${APP_DIR}"

if [ "${SIGN_IDENTITY}" = "-" ]; then
    echo "提示: 当前是 ad-hoc 签名，只适合本机/受控环境测试。"
    echo "如需分发到其他 Mac，建议设置 REVIEWMD_SIGN_IDENTITY 并执行公证。"
fi

echo ""
echo "您可以通过以下方式运行:"
echo "  open ${APP_DIR}"
echo "或者直接双击 ${APP_DIR} 图标"
