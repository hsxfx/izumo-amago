# 雾都暗蚀：福尔摩斯的共犯

《雾都暗蚀：福尔摩斯的共犯》是一部面向 Windows 和 Android 的 ADV（视觉小说）。玩家在全幅背景前阅读对白，立绘按交付画布完整显示。

可以从标题开始阅读已接入的场次。对白来自 Drive 文件夹《雾都暗蚀：福尔摩斯的共犯》的 `01_剧本JSON`，没有另写正文。后来的《深渊共犯》和《绯烬共犯》是另一套改写，没有当作这部作品的成品剧本。立绘使用 `03_美术资产/processed/sprites` 里的交付原图，没有重绘，也没有再裁切。画布底边被裁过的立绘，壳把它们当胸像，整张画布完整坐在对话框上沿。

背景编号都能对上已交付的底图。事件 CG 在剧本点到时作为全幅画面显示。

配乐和音效是为本作新写的雾都气氛循环和按键声，没有使用第三方录音。

## 交付物

正式交付是两个安装包：

- Windows x86_64：`build/windows/fog-holmes.exe`
- Android arm64：`build/android/fog-holmes.apk`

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
- 有毛边时，运行时加干净外轮廓。残留的键控色只在显示时清掉，源文件不改，也不再裁画布。
- 源文件保持透明 PNG。不要再压成 JPEG 或有损 WebP。

## 构建 exe 与 apk

先安装与本机 Godot 版本匹配的导出模板。Android 还需要 JDK 17+ 和 Android SDK（`platform-tools`、`platforms;android-36`、`build-tools;36.1.0`）。

```bash
export ANDROID_HOME="$HOME/android-sdk"
export JAVA_HOME="/usr/lib/jvm/java-21-openjdk-amd64"
tools/export.sh
```
