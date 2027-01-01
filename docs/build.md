# 构建说明

交付物是 Windows x86_64 exe 和 Android arm64 apk。生成步骤见仓库根目录 `README.md` 的「构建 exe 与 apk」。

预设在 `export_presets.cfg`：

| 预设 | 目标 | 输出 |
| --- | --- | --- |
| Windows | x86_64，pck 内嵌 | `build/windows/izumo-amago.exe` |
| Android | arm64，非 Gradle APK | `build/android/izumo-amago.apk` |

签名：Windows 不签名。Android 使用调试库或 `tools/export.sh` 生成的一次性库。
