# 🐾 PurrPG · 安卓本地 PG 安装助手

在安卓手机的 Termux 里安装 [AIStudio2API v0.3.16](https://github.com/Mag1cFall/AIStudio2API/releases/tag/v0.3.16)，供同一台手机上的 SillyTavern 使用。

**新装测试版** · 适用 ARM64 Termux。尚未完成安卓真机端到端验证。酒馆需单独安装。

[第一次安装的详细步骤](docs/安卓本地PG安装与酒馆连接教程.txt) · [交给 DeepSeek 逐步指导](docs/给DeepSeek的PG安装指导.txt)

## 从下载到第一条回复

1. 下载 [pg-install.sh](pg-install.sh) 原文件，保存到手机内部存储的 Download 文件夹。检查文件名和脚本内容。已有旧版 PG 时先保留原安装。
2. 打开 [Termux](https://f-droid.org/packages/com.termux/)，首次使用输入下面的命令并允许文件访问。

```bash
termux-setup-storage
```

3. 运行安装脚本，等到出现“安装完成”。

```bash
bash ~/storage/downloads/pg-install.sh
```

4. 输入 `pg`，保持窗口运行。浏览器打开 [本机面板](http://127.0.0.1:2048)，设置管理密码，按提示登录自己的账号，启动生成服务。
5. 另开 Termux 会话，输入 `pg key`。将输出的密钥填入酒馆的「聊天补全 → 自定义 OpenAI 兼容接口」，地址填 `http://127.0.0.1:2048/v1`。拉取模型并发送一条消息。

下次使用只要输入 `pg` 并确认生成服务已启动。在运行 PG 的窗口按 Ctrl+C 停止。

## 安装脚本会改动什么

- 安装 Termux 依赖和独立的 Debian 12 容器 `manon-pg12`。需能访问 GitHub、软件源、容器镜像服务和 Google。
- 从上游直接下载 v0.3.16 ARM64 包，使用预先核对并固定的 GitHub 官方发行包 SHA256 校验，无需在手机上请求 GitHub Release API。校验失败会停止。
- 在 `~/pg-test` 中保存程序和本机配置，创建 `$PREFIX/bin/pg`。检测到其他安装占用时停止。请勿为重试删除原目录。
- 默认仅监听本机。第三方网页转接存在账号风险，请了解相关服务条款。不要上传密钥、登录链接、配置目录或未打码的截图。

## 测试范围

在装有 Bash、jq 和 GNU 工具的 Linux 环境运行 `bash tests/smoke.sh`。测试使用临时目录和模拟下载，覆盖旧目录保护、校验失败、重试和密钥保留。实际网络下载、容器运行及账号登录仍需实机验证。
