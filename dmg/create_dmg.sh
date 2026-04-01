#!/bin/bash

# 创建 ReviewMD 的 DMG 安装镜像

set -euo pipefail

APP_NAME="ReviewMD"
APP_DIR="../app/${APP_NAME}.app"
RELEASE_VERSION="${REVIEWMD_VERSION:-}"
DMG_BASENAME="${APP_NAME}"
if [ -n "${RELEASE_VERSION}" ]; then
    DMG_BASENAME="${APP_NAME}-${RELEASE_VERSION}"
fi
DMG_NAME="${DMG_BASENAME}.dmg"
TEMP_DMG_NAME="${DMG_BASENAME}.tmp.dmg"
DMG_VOLUME_NAME="${APP_NAME}"
TEMP_DMG_DIR="dmg_temp"
DMG_SIZE="100m"
SIGN_IDENTITY="${REVIEWMD_SIGN_IDENTITY:-}"
NOTARY_PROFILE="${REVIEWMD_NOTARY_PROFILE:-}"

echo "开始创建 DMG 镜像..."

# 检查应用程序是否存在
if [ ! -d "${APP_DIR}" ]; then
    echo "错误: 找不到应用程序 ${APP_DIR}"
    echo "请先运行 ../app/build_app.sh 构建应用程序"
    exit 1
fi

# 清理旧的临时目录和 DMG 文件
if [ -d "${TEMP_DMG_DIR}" ]; then
    echo "清理旧的临时目录..."
    rm -rf "${TEMP_DMG_DIR}"
fi

if [ -f "${DMG_NAME}" ]; then
    echo "删除旧的 DMG 文件..."
    rm -f "${DMG_NAME}"
fi

# 创建临时目录结构
echo "创建临时目录结构..."
mkdir -p "${TEMP_DMG_DIR}"

# 复制应用程序到临时目录
echo "复制应用程序..."
cp -R "${APP_DIR}" "${TEMP_DMG_DIR}/"

# 创建到 Applications 文件夹的快捷方式（可选）
echo "创建 Applications 文件夹快捷方式..."
ln -s /Applications "${TEMP_DMG_DIR}/Applications"

# 创建 DMG 文件
echo "创建 DMG 镜像文件..."
hdiutil create -srcfolder "${TEMP_DMG_DIR}" \
    -volname "${DMG_VOLUME_NAME}" \
    -fs HFS+ \
    -fsargs "-c c=64,a=16,e=16" \
    -format UDRW \
    -size ${DMG_SIZE} \
    "${TEMP_DMG_NAME}"

# 挂载 DMG
echo "挂载 DMG 文件..."
DEVICE=$(hdiutil attach -readwrite -noverify -noautoopen "${TEMP_DMG_NAME}" | \
    egrep '^/dev/' | sed 1q | awk '{print $1}')

echo "设备: ${DEVICE}"

# 等待设备挂载
sleep 2

# 设置 DMG 窗口属性
VOLUME_PATH="/Volumes/${DMG_VOLUME_NAME}"

if [ -d "${VOLUME_PATH}" ]; then
    echo "设置 DMG 窗口属性..."
    
    # 等待卷完全挂载
    sleep 3
    
    # 设置窗口背景和图标位置（使用 AppleScript）
    osascript <<EOF || echo "警告: 无法设置 DMG 窗口属性，将使用默认设置"
        tell application "Finder"
            tell disk "${DMG_VOLUME_NAME}"
                open
                set current view of container window to icon view
                set toolbar visible of container window to false
                set statusbar visible of container window to false
                set the bounds of container window to {400, 100, 900, 420}
                set viewOptions to the icon view options of container window
                set arrangement of viewOptions to not arranged
                set icon size of viewOptions to 72
                try
                    set position of item "${APP_NAME}.app" of container window to {150, 205}
                end try
                try
                    set position of item "Applications" of container window to {360, 205}
                end try
                close
                open
                update without registering applications
                delay 2
            end tell
        end tell
EOF

    # 设置文件属性（如果 SetFile 可用）
    if command -v SetFile &> /dev/null; then
        SetFile -a E "${VOLUME_PATH}/${APP_NAME}.app" 2>/dev/null || true
        SetFile -a C "${VOLUME_PATH}/Applications" 2>/dev/null || true
    fi
    
    # 同步
    sync
    sleep 1
else
    echo "警告: 无法找到挂载的卷 ${VOLUME_PATH}"
fi

# 卸载 DMG
echo "卸载 DMG..."
hdiutil detach "${DEVICE}"

# 压缩 DMG 文件
echo "压缩 DMG 文件..."
hdiutil convert "${TEMP_DMG_NAME}" \
    -format UDZO \
    -imagekey zlib-level=9 \
    -o "${DMG_NAME}"

# 可选：对最终 DMG 做正式签名与公证。
if [ -n "${SIGN_IDENTITY}" ] && [ "${SIGN_IDENTITY}" != "-" ]; then
    echo "签名 DMG..."
    xattr -cr "${DMG_NAME}" || true
    codesign --force --sign "${SIGN_IDENTITY}" "${DMG_NAME}"

    if [ -n "${NOTARY_PROFILE}" ]; then
        echo "提交 DMG 公证..."
        xcrun notarytool submit "${DMG_NAME}" \
            --keychain-profile "${NOTARY_PROFILE}" \
            --wait

        echo "装订公证票据..."
        xcrun stapler staple "${DMG_NAME}"
    else
        echo "提示: 未设置 REVIEWMD_NOTARY_PROFILE，已跳过公证。"
    fi
else
    echo "提示: 当前 DMG 未使用 Developer ID 签名；跨机器分发时可能被 Gatekeeper 拦截。"
fi

# 清理临时文件
echo "清理临时文件..."
rm -f "${DMG_NAME}.tmp.dmg"
rm -f "${TEMP_DMG_NAME}"
rm -rf "${TEMP_DMG_DIR}"

echo ""
echo "✅ DMG 镜像创建完成！"
echo "文件位置: $(pwd)/${DMG_NAME}"
echo ""
echo "您可以通过以下方式分发："
echo "  - 直接双击 ${DMG_NAME} 打开"
echo "  - 将应用程序拖拽到 Applications 文件夹"
echo "  - 分享给其他用户安装"
