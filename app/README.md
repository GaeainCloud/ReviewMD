# ReviewMD `.app` 打包

这个目录只负责一件事：把 `source/` 中的 SwiftPM 可执行程序封装成标准 macOS 应用包 `ReviewMD.app`。

## 使用方式

```bash
cd app
./build_app.sh
```

如需写入发布版本号：

```bash
REVIEWMD_VERSION=1.0.0 REVIEWMD_BUILD_NUMBER=1 ./build_app.sh
```

## 脚本会做什么

- 编译 `source/` 中的 Swift 代码
- 重新生成应用图标
- 创建标准 `.app` bundle 结构
- 复制可执行文件、`Info.plist` 和图标资源
- 执行 ad-hoc 或指定身份签名

## 可用环境变量

- `REVIEWMD_VERSION`: 写入 `CFBundleShortVersionString`
- `REVIEWMD_BUILD_NUMBER`: 写入 `CFBundleVersion`
- `REVIEWMD_SIGN_IDENTITY`: 自定义签名身份；默认使用 ad-hoc 签名

## 构建结果

成功后会在当前目录生成：

```text
app/ReviewMD.app
```

可直接运行：

```bash
open ReviewMD.app
```
