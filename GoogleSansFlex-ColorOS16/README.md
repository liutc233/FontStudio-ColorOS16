# Font Studio for OnePlus 13 / ColorOS 16

> 3.1.0 安全修复：不再将单字体 TTF 直接挂载到 Android TTC 路径。Android
> CJK 目标改用包含 0–3 有效索引的兼容 TTC，并在挂载前强制检查容器类型。

在安装 Hybrid Mount、meta-overlayfs 等 KernelSU metamodule 时，模块会使用
`hybrid-direct` 模式：Hybrid Mount 提供模块目录覆盖，启动脚本再绑定 Android 16
字体服务实际缓存的安全 TTF 目标。`sans-serif`、`sys-sans-en`、`op-sans-en`、
`source-sans-pro`、`roboto-flex` 等 ColorOS 常用英文字体家族都会统一映射到当前
选择的 Google Sans Flex 或 WebUI 自定义英文字体。

版本：3.1.0
作者：liutc233

默认字体：

- 英文、数字及西文字符：Google Sans Flex。
- 简体中文：PingFang SC（苹方）六档字重。
- 日文、韩文、繁体中文、Emoji 和符号继续使用系统回退字体。

## WebUI

在支持模块 WebUI 的 KernelSU、APatch 或 Magisk 管理器中打开本模块：

1. 可分别选择英文和中文 TTF/OTF 字体，并在写入前预览。
2. 自动检查字体格式、文件大小及基本中英文字形。
3. 中文单字体会映射到系统的六档 PingFang SC 字重。
4. 可单独恢复英文、中文，或全部恢复内置的 Google Sans Flex + PingFang SC。
5. 每次应用或恢复后需要重启。
6. 右上角可在中文和 English 之间切换，语言选择会保存在本机。

WebUI 不依赖模块 Action，也不需要联网。原始默认字体保存在 `common` 目录，自定义字体只写入活动副本。

## 3.1 修复

模块同时支持标准 `post-fs-data`、KernelSU `late-load`、`post-mount` 及 service
兜底阶段。除了常规的 `system/` 覆盖，还会把字体直接绑定到手机当前
`sans-serif`、ColorOS/OPlus 以及 `zh-Hans` 实际使用的字体文件，因此不会只出现
WebUI 生效而系统字体未改变的情况。

## 安装

1. 在「设置 → 壁纸与个性化 → 字体」中选择系统默认字体或 Roboto。
2. 在 Root 管理器的模块页面安装 ZIP。
3. 重启手机。
4. 以后可直接进入模块 WebUI 替换或恢复字体。

## 卸载与救援

- 正常情况：在 Root 管理器中卸载模块并重启。
- 若界面异常：在安全模式、Recovery 或 Root ADB 中删除
  `/data/adb/modules/googlesansflex_coloros16`，再重启。

部分应用、锁屏 AOD 或主题组件可能内置独立字体，不遵循 Android 系统字体配置。字体文件的授权由字体提供者及使用者负责。

## 字体来源

- Google Sans Flex：[Google Fonts](https://fonts.google.com/specimen/Google+Sans+Flex?preview.script=Latn)
- PingFang SC：[refinec/PingFangSC](https://github.com/refinec/PingFangSC)

字体名称、商标、著作权及使用许可归各自权利人所有。本项目仅记录文件来源，
不对第三方字体重新授权；使用者应自行确认其使用场景符合对应许可。
