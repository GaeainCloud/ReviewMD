# ReviewMD DMG 打包

这里负责把 `app/ReviewMD.app` 转成最终可分发的 DMG 安装包。

## 使用方式

```bash
cd dmg
./create_dmg.sh
```

如果你想让输出文件带版本号：

```bash
REVIEWMD_VERSION=1.0.0 ./create_dmg.sh
```

这会生成：

```text
dmg/ReviewMD-1.0.0.dmg
```

## 脚本会做什么

- 检查 `../app/ReviewMD.app` 是否已存在
- 创建临时 DMG 目录
- 复制 `.app` 和 `/Applications` 快捷方式
- 生成可拖拽安装的 DMG
- 尝试设置 Finder 窗口布局
- 输出压缩后的最终 DMG

## 可用环境变量

- `REVIEWMD_VERSION`: 让输出文件名带版本号
- `REVIEWMD_SIGN_IDENTITY`: 对 DMG 做正式签名
- `REVIEWMD_NOTARY_PROFILE`: 使用 `notarytool` 公证并装订票据

## 说明

- 默认情况下，脚本不会对 DMG 做 Developer ID 签名
- 如果没有接入 Apple 开发者证书，公开分发时可能会遇到 Gatekeeper 提示
- 这不影响 GitHub Release 附件生成，但会影响最终安装体验
