# ReviewMD 源码目录

这里存放 ReviewMD 的 macOS 应用源码、图标源文件、Swift Package 配置和构建所需元数据。

## 目录结构

```text
source/
├── Assets/                 # 图标源文件
├── Sources/ReviewMD/       # SwiftUI / Markdown 渲染源码
├── scripts/                # 图标生成脚本
├── Info.plist              # macOS 应用元数据
├── Package.swift           # SwiftPM 清单
├── Package.resolved        # 依赖锁定文件
└── sample.md               # 示例文档
```

## 技术栈

- SwiftUI
- AppKit
- WebKit
- [apple/swift-markdown](https://github.com/apple/swift-markdown)

## 主要模块

- `ReviewMDApp.swift`: 应用入口、窗口管理、Finder 打开文件
- `ContentView.swift`: 空状态、文件导入、拖拽打开
- `MarkdownReaderView.swift`: 阅读界面、分屏、源码视图、侧边栏
- `MarkdownReaderViewModel.swift`: 文件加载、自动重载、导出逻辑、主题状态
- `MarkdownRendering.swift`: Markdown 预处理、HTML 渲染、Frontmatter / WikiLink 兼容
- `DocumentExporter.swift`: PDF / DOCX 导出
- `ReaderPreferences.swift`: 主题系统与阅读偏好

## 本地运行

```bash
cd source
swift package resolve
swift run ReviewMD
```

## 本地构建

```bash
cd ../app
./build_app.sh
```

如果需要带版本号的构建，可传入环境变量：

```bash
REVIEWMD_VERSION=1.0.0 REVIEWMD_BUILD_NUMBER=1 ./build_app.sh
```

## 说明

- `AppIcon.icns` 是构建时从 `Assets/AppIcon.svg` 动态生成的，不应提交
- `.build/` 为本地缓存和中间产物，不应提交
- `Package.resolved` 建议提交，用于锁定发布依赖版本
