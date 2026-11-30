# DeepSeek Harness 离线安装包（统信 UOS 20 Pro / arm64）

给 **arm64（aarch64）** 的统信 UOS 20 Pro 准备的 DeepSeek Harness 离线安装包：拷到目标机器上，不联网、不预装 Node，双击两个 deb 就能装完。

目标机器通常没有外网，也没有 root 密码，所以这里同时提供了 deb 双击安装和「装到当前用户目录」的终端脚本两条路。

## 包里有什么

| 文件 | 用途 | 大小 |
| --- | --- | --- |
| `dsh_0.2.2~rc.5_arm64.deb` | DeepSeek Harness 本体，自带 Node v24.22.3 | 约 147 MiB |
| `360安全浏览器-13.4.1140.89-arm64.deb` | 360 安全浏览器，用来打开 DSH 的 Web 界面 | 约 290 MiB |
| `一键安装-终端.sh` | 没有管理员密码时，把 DSH 装进 `~/.local` | 9 KiB |
| `使用说明.txt` | 完整安装步骤与常见问题 | 5 KiB |
| `SHA256SUMS.txt` | 上面几个文件的校验值 | 1 KiB |

装好后 DSH 约占 1.5 GB（`/opt/dsh`），360 浏览器约占 0.9 GB（`/opt/apps`）。

## 下载

两个 deb 合计约 437 MiB，超过 GitHub 单文件 100 MiB 的限制，所以不进仓库，统一放在 **Releases**：

- 打开 [Releases](../../releases) → `v0.2.2-rc.5` → 下载 `dsh-offline-uos-arm64-0.2.2-rc.5.zip`（437 MiB）
- 解压，得到一个 `dsh-offline-uos-arm64-0.2.2-rc.5/` 文件夹，里面就是上表的 5 个文件
- 校验完整性（可选）：

```bash
cd dsh-offline-uos-arm64-0.2.2-rc.5
sha256sum -c SHA256SUMS.txt
```

## 安装

顺序很重要：**先装浏览器，再装 DSH**。

1. **双击** `360安全浏览器-13.4.1140.89-arm64.deb` → 安装 → 输入管理员密码 → 等待完成。
   提示「未签名 / 来源未知」时点「继续」即可，这是 360 官方签名版。
2. **双击** `dsh_0.2.2~rc.5_arm64.deb` → 安装 → 输入管理员密码 → 等待完成。
   桌面和启动器里会出现「DeepSeek Harness」。
3. 双击桌面图标启动。装过 360 的机器，图标会先把 360 设为默认浏览器再打开界面，避免被系统自带的旧浏览器接管。

**没有管理员密码**时，DSH 可以装到用户目录（浏览器仍然需要管理员安装）：

```bash
bash 一键安装-终端.sh
```

脚本会把 Node 运行时装到 `~/.local/node-v24.22.3-linux-arm64`，DSH 装到 `~/.local/lib/node_modules/@deepseek-ai/dsh`，并生成 `dsh`、`dsh-web` 两个命令和桌面图标。

## 首次使用

打开界面后进 **设置 → 模型**，填入自己的 DeepSeek API Key 并保存。

安装包里不含任何 API Key、登录凭据和聊天记录。

## 常见问题

完整版见 [`使用说明.txt`](使用说明.txt)，这里列最容易踩的三个坑：

- **页面提示 `dsh web authentication required`**：说明打开的是不带启动令牌的地址。别手工输入 `127.0.0.1:3080`，双击桌面图标（会自动带 `?token=` 打开），或在终端执行 `dsh web` 用打印出来的那条地址。
- **双击图标还是被旧浏览器接管、页面空白**：控制中心 → 默认程序 → 浏览器，选「360安全浏览器」；或执行 `xdg-settings set default-web-browser com.360.browser-stable.desktop`。
- **插件市场装不了插件**：装插件必须联网（走 npmmirror / npm 源），离线包里不含插件。

关掉后台服务：`dsh-web --stop`（关闭浏览器标签不会结束服务）。

## 验证

```bash
dsh --version     # 应输出 0.2.2-rc.5
dsh web           # 启动并在浏览器打开界面
/opt/apps/com.360.browser-stable/files/com.360.browser --version
```

## 许可证与第三方声明

- 本仓库里**属于本项目的内容**（安装脚本、说明文档）以 [MIT 许可证](LICENSE) 发布。
- `DeepSeek Harness` 及其 deb 包的权利归 DeepSeek 所有，本仓库只做离线搬运，不修改其内容。
- `360安全浏览器` 的权利归北京奇虎科技有限公司所有。本包内附的是 360 官方签名版安装包，仅为方便无外网机器离线部署；**如权利人认为公开分发不妥，请提 Issue，会立即移除该附件**。
- 使用本包产生的任何后果由使用者自行承担。

## 为什么做这个

单位的 arm64 国产终端装 DSH 时，缺 Node、缺浏览器、也上不了外网。这个包把这些前置条件一次性解决，剩下的只要一个 API Key。
