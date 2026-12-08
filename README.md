# LexKit（律匣）— macOS 诉讼材料预处理快速操作

面向律师实务的 macOS 本地访达右键工具：**纯本地离线运行、不上传云端、零依赖、秒级出成品**（支持 macOS 14+，同时兼容 Apple Silicon M 芯片与 Intel Mac）。

## 一行命令安装 / 升级

打开 macOS **终端（Terminal）**，粘贴以下命令回车即可（无需安装 Xcode）：

```zsh
curl -fsSL https://raw.githubusercontent.com/Essaim8/LexKit-Releases/main/install.sh | zsh
```

## 使用方法

安装完成后，直接在 **访达（Finder）** 中右键操作，成品自动生成在原文件夹并高亮定位：

1. **合成身份证 PDF**：选中 2 张身份证正反面照片（顺序不限、横竖不限）→ 右键 **快速操作** → **合成身份证 PDF**
   - 自动抠除背景与手部、圆角裁齐、识别国徽面（上）/ 人像面（下）按标准 A4 居中排版；
   - 自动识别姓名命名为 `身份证-姓名.pdf`，并嵌入可复制检索的双层 OCR 文字层。
2. **转为扫描件 OCR PDF**：选中 1 张或多张图片（或整个图片文件夹）→ 右键 **快速操作** → **转为扫描件 OCR PDF**
   - 内置纯本地 **CoreML 3D 曲面展平 + 逐行精校**（Apple 神经引擎加速），自动拉平卷曲案卷与折痕、清理桌布与边角残影；
   - 局部自适应压黑提白，完整保留红色公章、红指印、手写笔迹与嵌入证件照（命令行另支持 `--mode bw` 省墨黑白模式）；
   - 流式合成标准 A4 双层可检索 OCR 扫描件 PDF（约 216 DPI，支持 `Cmd+F` 检索与复制，百页卷宗恒定低内存，体积适配网上立案）。

> 若右键「快速操作」里暂未显示，可在「系统设置 → 通用 → 登录项与扩展 → 访达」中勾选启用，或按住 `Option + 右键` 点击程序坞「访达」选择「重新开启」。

## 卸载

```zsh
curl -fsSL https://raw.githubusercontent.com/Essaim8/LexKit-Releases/main/uninstall.sh | zsh
```
