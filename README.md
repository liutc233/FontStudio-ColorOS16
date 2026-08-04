# Font Studio for ColorOS 16

> 3.1.0 安全修复：Android CJK `.ttc` 目标现使用结构与索引兼容的字体集合；
> 挂载脚本会拒绝 TTF/TTC 容器不匹配，避免字体服务启动失败。

KernelSU 搭配 Hybrid Mount/meta-overlayfs 时会自动使用 `hybrid-direct` 模式，
对 ColorOS 运行时实际使用的系统、OPlus、Roboto Flex 与 Source Sans Pro 字体
执行同容器安全绑定。App 自带的字体文件和网页字体不会被强制覆盖。

作者：liutc233  
当前版本：3.1.0

适用于 OnePlus 13 / ColorOS 16 的 systemless 字体模块。默认使用 Google Sans
Flex 显示拉丁字符，使用 PingFang SC（苹方）显示简体中文，并提供离线双语
WebUI，可预览、替换及恢复字体。

## 功能

- Google Sans Flex + PingFang SC 系统字体映射。
- 兼容 ColorOS 的 `/my_product/fonts` 与 OPlus/OPPO/OnePlus 字体目标。
- 支持 KernelSU 标准启动和 late-load 模式，并提供 service 绑定兜底。
- 中文、English 双语 WebUI。
- 独立替换英文或中文 TTF/OTF 字体。
- 字体格式、大小及基础字形校验。
- 一键恢复内置 Google Sans Flex 与六档 PingFang SC。
- 不依赖模块 Action。

## 构建

在 Windows PowerShell 中执行：

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\build.ps1
```

输出文件：

`FontStudio-GoogleSans-PingFangSC-ColorOS16-v3.1.0.zip`

## 字体来源

- Google Sans Flex：[Google Fonts](https://fonts.google.com/specimen/Google+Sans+Flex?preview.script=Latn)
- PingFang SC：[refinec/PingFangSC](https://github.com/refinec/PingFangSC)

字体名称、商标、著作权及使用许可归各自权利人所有。本项目记录上游来源，
不对第三方字体重新授权。使用或再分发前，请自行确认对应许可及适用范围。

## 项目结构

- `GoogleSansFlex-ColorOS16/`：模块源码。
- `Google Sans Flex.ttf`：英文源字体。
- `ttf/`：PingFang SC 源字体。
- `build.ps1`：模块打包脚本。

完整安装、恢复和救援说明见
[`GoogleSansFlex-ColorOS16/README.md`](GoogleSansFlex-ColorOS16/README.md)。
