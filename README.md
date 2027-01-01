# 出云尼子

《出云尼子》是一部面向 Windows 和 Android 的 ADV（视觉小说）。玩家在全幅背景前阅读对白，立绘按交付画布完整显示。

可以从标题开始阅读已接入的场次。对白来自 Drive `RELEASE/json` 下载的剧本，没有另写正文。立绘是交付原图，没有重绘，也没有再裁切。阿雾、阿萤、尼子经久、毛利元就用了清理后的立绘。剧本点到阿雾童装时显示童装图，不再改用月影形态。背景对不上原编号时，用同一地点已有的底图，并在 `content/resolve.json` 里留下记录。严岛、白鹿城、布部山没有自己的底图；只有找不到更近的图时，才借用附近场次的图，并注明那不是当地原图。

配乐和音效只用音频计划里已经上传的文件。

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
- 语速：在慢、中、快之间切换出字速度。默认是中，大约每秒八个字。标题上也可以改。
- 标出的词：点开或悬停查看词条。词条开在对话框上方，不挡住正在读的句子。
- 自动 / 跳过 / 隐藏 / 回看 / 标题：在对话框底行
- 长段按句分页，一页只留几行。页码在对话框左下。
- 窗口拉成竖屏时，舞台改用手机竖排

无界面自检：

```bash
godot --headless --path . --import
godot --headless --path . -- --smoke-test
godot --headless --path . -- --walk-scenes
```

## 立绘约定

- 已交付立绘保持原图。多数画布底边已经被裁切，壳把它们当胸像，整张画布完整显示。
- 不再做椭圆裁切、方框头像裁切，也不把人物塞进对话框后面。
- 阿穗等完整画布同样整张显示，不另裁成胸像。
- 有毛边时，运行时加干净外轮廓。残留的键控色只在显示时清掉，源文件不改，也不再裁画布。
- 源文件保持透明 PNG。不要再压成 JPEG 或有损 WebP。
- 剧本把人物写成孩子时，只按原文显示，不另做性化处理。

立绘原图见 `assets/sprites/README.md`。

## 构建 exe 与 apk

先安装与本机 Godot 版本匹配的导出模板。Android 还需要 JDK 17+ 和 Android SDK（`platform-tools`、`platforms;android-36`、`build-tools;36.1.0`）。

```bash
# 模板示例：解压 Godot_v4.8-stable_export_templates.tpz 到
# ~/.local/share/godot/export_templates/4.8.stable/

export ANDROID_HOME="$HOME/android-sdk"
export JAVA_HOME="/usr/lib/jvm/java-21-openjdk-amd64"
tools/export.sh
```
