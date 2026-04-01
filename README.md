# ReviewMD

ReviewMD 是一个面向 macOS 的 Markdown 阅读器，专注于把本地 `.md` 文件变成舒适、稳定、可导出的阅读体验。它适合写作者、知识管理用户、技术文档读者，以及希望在桌面端快速查看 Markdown 内容的人。

本仓库以公开发布为目标整理，只保留必要源码、构建脚本和 Release 工作流；本地构建产物、截图素材、试验目录和中间文件都不会进入 GitHub 仓库。

## 核心特性

- 三种阅读模式：预览、分屏、源码
- 更完整的 Markdown 兼容：GFM 表格、任务列表、删除线、代码块
- 面向知识管理场景的扩展支持：Frontmatter、WikiLink、Callout、`==高亮==`
- 文档侧边栏：目录、Frontmatter 字段、阅读统计
- 多主题阅读体验：经典蓝、松林绿、琥珀暖、石墨灰、自定义配色
- 拖拽打开、Finder 直接打开、`Command + O` 打开文件
- 文件变更后自动重载，适合边写边看
- macOS 端支持导出 PDF / DOCX

## 下载方式

- DMG 安装包：前往 GitHub Releases 下载 `ReviewMD-<版本号>.dmg`
- 源码压缩包：GitHub Release 会自动附带 `Source code (zip)` 和 `Source code (tar.gz)`

如果仓库已经发布到 GitHub，请从 Releases 页面获取最新版：

`https://github.com/GAEAincloud/ReviewMD/releases`

## 系统要求

- macOS 13.0 及以上
- 开发环境需要 Swift 5.9+ 和 Xcode Command Line Tools

## 仓库结构

```text
.
├── .github/workflows/   # CI 与 Release 自动化
├── app/                 # .app 打包脚本
├── dmg/                 # DMG 生成脚本
├── source/              # macOS 应用源码
├── LICENSE
├── README.md
└── .gitignore
```

其中：

- `source/` 保存 Swift 源码、图标源文件、`Info.plist` 和示例文档
- `app/` 负责把 SwiftPM 可执行程序封装成 `ReviewMD.app`
- `dmg/` 负责把 `.app` 打成用户可下载的 DMG
- `.github/workflows/release.yml` 会在推送版本 tag 时自动生成 Release 并上传 DMG

## 本地开发

```bash
cd source
swift package resolve
swift run ReviewMD
```

如果你只是想验证 release 产物：

```bash
cd app
./build_app.sh

cd ../dmg
./create_dmg.sh
```

## 发布流程

### 1. 准备代码

- 确认只提交公开仓库需要的文件
- 确认 `README.md`、`LICENSE`、`.gitignore`、构建脚本和源码都已齐备

### 2. 创建版本 tag

首次发布从 `1.0.0` 开始：

```bash
git tag 1.0.0
git push origin 1.0.0
```

### 3. GitHub 自动生成 Release

当 `1.0.0` 这类语义化版本 tag 被推送后，Release 工作流会：

- 构建 `ReviewMD.app`
- 生成 `ReviewMD-1.0.0.dmg`
- 生成 SHA256 校验文件
- 创建对应的 GitHub Release
- 上传 DMG 和校验文件

GitHub 会自动为该 Release 附加源码压缩包，所以无需手工再打源码 zip。

## 公开仓库边界

这个公开仓库应该只包含以下内容：

- `source/` 下的 macOS 应用源码与必要资源
- `app/` 与 `dmg/` 的打包脚本
- README、LICENSE、CI / Release 工作流

不应提交到公开仓库的内容包括：

- `source/.build/`
- `app/ReviewMD.app`
- `dmg/*.dmg`
- `build/`
- `ios/`
- App Store 截图、支持站点素材、临时文件

## 已知说明

- 默认构建产物采用 ad-hoc 签名，适合开发验证和受控分发
- 如果要面向更广泛用户分发，建议后续接入 Developer ID 签名与 Apple notarization

## 许可证

MIT
