# 出云尼子

《出云尼子》是一部面向 Windows 和 Android 的 ADV（视觉小说）。玩家在全幅背景前阅读对白，立绘按交付画布完整站在对话框上方。

当前仓库是可玩的播放壳：标题、舞台、对话框、中文字体，以及 Windows / Android 导出。正式剧本还没有接入。壳演示里的对白是占位，不是剧情。立绘样例来自已有 Drive 原图，没有重绘，也没有再裁切。

## 交付物

正式交付是两个安装包：

- Windows x86_64：`build/windows/izumo-amago.exe`
- Android arm64：`build/android/izumo-amago.apk`

源码用 Godot 4 打开，用来继续接剧本和其余原图。

## 运行

需要 Godot 4.3 或更新版本，渲染器为 GL Compatibility。

```bash
godot --path .
```

也可以用 Godot 编辑器打开本目录，运行主场景 `scenes/main.tscn`。

操作：

- 点击或空格：先显示全文，再进入下一句
- 自动 / 跳过 / 隐藏 / 回看 / 标题：在对话框底行
- 窗口拉成竖屏时，舞台改用手机竖排

无界面自检：

```bash
godot --headless --path . --import
godot --headless --path . -- --smoke-test
```

## 立绘约定

- 已交付立绘保持原图。多数画布底边已经被裁切，壳把它们当胸像，整张画布完整显示。
- 不再做椭圆裁切、方框头像裁切，也不把人物塞进对话框后面。
- 阿穗等完整画布同样整张显示，不另裁成胸像。
- 有毛边时，运行时加干净外轮廓。残留的键控色只在显示时清掉，源文件不改，也不再裁画布。
- 源文件保持透明 PNG。不要再压成 JPEG 或有损 WebP。

壳演示目前只放入三张原图样例，见 `assets/sprites/README.md`。其余立绘和背景仍在 Drive，后续接入。

## 构建 exe 与 apk

先安装与本机 Godot 版本匹配的导出模板。Android 还需要 JDK 17+ 和 Android SDK（`platform-tools`、`platforms;android-36`、`build-tools;36.1.0`）。

```bash
# 模板示例：解压 Godot_v4.8-stable_export_templates.tpz 到
# ~/.local/share/godot/export_templates/4.8.stable/

export ANDROID_HOME="$HOME/android-sdk"
export JAVA_HOME="/usr/lib/jvm/java-21-openjdk-amd64"
tools/export.sh
```

脚本会：

1. 若还没有调试库，生成一次性 `android/keystore/debug.keystore`（不入库）
2. 写入本机 Godot 编辑器设置里的 SDK / JDK 路径
3. 导出内嵌 pck 的 `build/windows/izumo-amago.exe`
4. 用调试签名导出 `build/android/izumo-amago.apk`（arm64）

编辑器导出也可以：项目 → 导出，选用 `Windows` 或 `Android` 预设。Windows 预设关闭了代码签名。Android 可用调试库或自备的临时库；商店发布需要自己的发行库，不在本壳范围内。

手动命令：

```bash
godot --headless --path . --import
godot --headless --path . --export-release "Windows" build/windows/izumo-amago.exe
godot --headless --path . --export-debug "Android" build/android/izumo-amago.apk
```

Android 调试导出前设置：

```bash
export GODOT_ANDROID_KEYSTORE_DEBUG_PATH="$PWD/android/keystore/debug.keystore"
export GODOT_ANDROID_KEYSTORE_DEBUG_USER="androiddebugkey"
export GODOT_ANDROID_KEYSTORE_DEBUG_PASSWORD="android"
```

## 字体

界面使用 `fonts/NotoSansSC-Regular.subset.ttf`（Noto Sans SC，SIL OFL，见 `fonts/OFL.txt`），覆盖 GB2312 和壳界面用字。不依赖系统中文字体。

## 许可

代码按仓库根目录的 MIT License。字体按 SIL Open Font License。立绘与背景原图权利归原作者 / 项目交付方，本仓库只保存接入样例。
