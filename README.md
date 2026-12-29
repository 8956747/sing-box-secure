# sing-box 中文安全增强版 v1.20-cn.1

本地维护的第三方分支，修改于 2026-12-30。基于 [233boy/sing-box v1.20](https://github.com/233boy/sing-box/tree/6082f1bf70ed4550a5fbd5c9fe147ba5228189d5)，保留原版 GPLv3 授权和 LICENSE。非 SagerNet 官方发行版。源码就是包内的 Shell 脚本，未捆绑核心、个人配置或密钥。

## 一键安装

在 Linux VPS 上用 root 执行。需要 Bash、curl、tar、gzip、sha256sum 和系统 CA 证书。安装时按提示填写公网 IP 或域名。默认新建一个 Hysteria2 节点，安装结束后运行 `sb` 打开中文菜单。

```bash
bash <(curl -qfsSL https://raw.githubusercontent.com/8956747/sing-box-secure/main/quick.sh)
```

**已有原版 v1.20** 请先做快照，阅读下方迁移说明。用下面的命令仅更新管理脚本，保留核心、配置和现有日志设置。

```bash
bash <(curl -qfsSL https://raw.githubusercontent.com/8956747/sing-box-secure/main/quick.sh) --upgrade-script
```

**仅验证下载** 可用普通账号执行。检查完成后自动清理临时目录，不调用安装器。

```bash
bash <(curl -qfsSL https://raw.githubusercontent.com/8956747/sing-box-secure/main/quick.sh) --verify-only
```

安装入口固定校验 v1.20-cn.1 压缩包的 SHA-256，随后核对内部清单。此入口本身来自 main 分支，运行前请先审阅 [quick.sh](quick.sh)。如需固定版本，可下载 [源码安装包](sb-secure-v1.20-cn.1.tar.gz) 和 [校验文件](sb-secure-v1.20-cn.1.tar.gz.sha256) 后按下方步骤操作。仓库首页增加了一键安装说明，压缩包中保留发布时的原始说明和校验清单。

[下载离线二维码网页](https://raw.githubusercontent.com/8956747/sing-box-secure/main/offline-qr.html) · [安装脚本](install.sh) · [管理脚本](src/core.sh) · [更新与回滚](src/download.sh)

## 安装前

- 面向 Linux x86_64 / arm64，需 Bash 4.4+、root 和 systemd 或 OpenRC。建议先在可恢复的 Debian / Ubuntu 测试机试装。其他发行版的依赖包名及软件源可能不同。
- 安装会通过系统软件源补齐 curl、CA 证书、jq、qrencode、OpenSSL、tar、gzip、coreutils、flock、ss 和 pgrep 等工具。会创建服务、启用开机启动并监听端口。服务沿用原版的 root 身份。尚未在真实 Linux VPS 验收。
- 使用可信的 root 专属目录解压，避免其他用户修改安装文件。将压缩包和同名 .sha256 文件放在同一目录。优先通过另一个可信渠道核对摘要。随包清单用于检测内容变化，不能代替签名。
- 默认创建一个随机 UDP 端口的 Hysteria2 节点，关闭 sing-box 访问日志。按需放行实际端口，脚本不会改防火墙。不要公开分享安装输出。

## 新装

在 VPS 上以 root 执行，安装时填写对外可达的 IP 或域名，不带协议或端口。IPv6 无需中括号。脚本不会向外部服务查询公网 IP。

~~~bash
sha256sum -c sb-secure-v1.20-cn.1.tar.gz.sha256
tar -xzf sb-secure-v1.20-cn.1.tar.gz
cd sb-secure
bash install.sh
~~~

若校验失败，请停止操作。安装器发现旧安装时会退出。可用 bash install.sh -v 1.14.12 指定版本。默认访问 [官方稳定版](https://github.com/SagerNet/sing-box/releases/latest)，缺少可信 HTTPS 连接或 GitHub 资产摘要时停止，不会自动跳过校验。

安装完成后用 sb v 查看版本，用 sb status 检查状态，用 sb info 查看节点。若初始化中断，请先检查 /etc/sing-box 和服务状态，不要直接删除现有目录。

## 已装原版 v1.20 或升级本分支

先做 VPS 快照，确认有恢复渠道和足够磁盘空间。仅支持标准目录、标准符号链接和原版格式。不会接管包管理器安装的 sing-box。解压到 /etc/sing-box 以外的新目录，在其中执行下列命令。**不要先卸载。**

~~~bash
bash install.sh --upgrade-script
sb v
sb check -c /etc/sing-box/config.json -C /etc/sing-box/conf
~~~

确认后，脚本会把旧脚本、核心目录、全局配置和节点配置备份至 /etc/sing-box/backups/scripts-*，收紧目录权限并更换管理脚本。保留原核心、服务、已有 Caddy、日志设置和节点。既有服务文件、旧客户端已经导入的跳过证书验证选项不会自动变更。迁移后可执行 sb log none 关闭访问日志，会重启服务，已有日志保留。旧版写入的 shell 别名会继续指向相同路径。

若要撤回管理脚本更新，停用管理操作，先保留当前 sh 目录，再把所选备份中的 sh 目录复制回 /etc/sing-box/sh。若要完全恢复原有权限和系统状态，请使用安装前快照。

## 常用命令

| 命令 | 用途 |
|---|---|
| sb | 中文交互菜单 |
| sb help | 查看完整命令 |
| sb v / sb status | 检查版本或运行状态 |
| sb add / sb change / sb info | 添加、修改、查看节点 |
| sb del | 删除节点。命令行直接删除，操作前请备份 |
| sb address 203.0.113.1 | 修改本机保存的分享地址。请换成实际地址 |
| sb url / sb qr | 显示分享链接或终端二维码 |
| sb log none / sb log info | 关闭或开启访问日志，会重启服务 |
| sb log del | 删除现有日志文件，无法撤销 |
| sb up core | 手动更新官方稳定版核心 |
| sb up core 1.14.12 | 指定核心版本，须有官方 SHA-256 摘要 |
| sb up caddy | 更新本分支标记为自管的 Caddy |
| sb up sh | 仅显示本地管理脚本升级方法 |
| sb uninstall | 输入 DELETE 确认后移除服务、配置、密钥和目录内备份。日志与 Caddy 保留 |

表格中的斜线分隔不同命令。终端菜单保留原有 21 个选项，包括 Hysteria2、TUIC、AnyTLS、VLESS Reality、VMess、Trojan、Shadowsocks 和 SOCKS 等协议及传输组合。部分协议需要域名、反向代理或客户端支持。原版配置的自定义密码、路径若含不支持的字符，查看或修改时会被拒绝。建议使用自动生成的凭据。不要在命令行参数中填写真实密码，以免进入历史记录。

## 二维码和证书

- 终端使用本机 qrencode。也可用电脑浏览器直接打开 offline-qr.html，粘贴 sb url 的单条链接后生成或下载 PNG。内置 qrcode-generator 2.0.4，MIT 许可见 HTML。页面不依赖 CDN，不使用浏览器存储，不读取网址参数。不要把页面托管到服务器。
- 二维码、PNG、链接和剪贴板都可能包含凭据。用后清空并妥善保管。不要在共享终端展示。
- 自签证书的分享链接不会要求跳过验证。部分客户端不能仅靠扫码建立连接。请通过可信渠道核对 sb info 显示的指纹，并按客户端说明配置证书固定或信任服务器公有证书 /etc/sing-box/bin/tls.cer。不要发送 tls.key。不同客户端可能要求不同的固定格式，证书指纹与公钥摘要不能混用。也可选择有受信任证书的域名方案。
- 自动 TLS 会向证书机构提交域名，可能进入公开证书透明度日志。请先确认 DNS 和端口。Caddy 仅在选用相应方案时安装。已有外部 Caddy 时请使用手动配置，避免冲突。

## 更新、隐私与恢复

脚本没有远程自更新、在线二维码、广告或作者遥测。联网仍包括系统软件源、GitHub、所选 DNS、证书签发和协议正常运行所需的连接。查看版本和生成二维码无需向作者联网。核心及 Caddy 均使用 HTTPS，并将下载文件与 [GitHub 发布资产摘要](https://docs.github.com/en/rest/releases/assets) 比对。资产和摘要来自同一平台，不能防止上游账号或发行流程失陷。

核心更新会先用新程序检查当前配置，通过后询问是否更换。确认后备份旧版 bin、config.json 和 conf 至 /etc/sing-box/backups/sing-box-*。原来正在运行的服务会重启并连续检查 3 次状态，重启或短时检查失败时尝试恢复旧程序和配套库。原来停止的服务保持停止。服务状态不代表端到端可用，更新后请实际连接。断电、强制终止或较晚才出现的故障需要人工处理。手动恢复前保存现状，停止服务并恢复同一快照的 bin 目录，检查配置后再启动。备份含有密钥，请定期核对磁盘空间并安全保管。

新装配置目录仅 root 可访问。日志开关仅针对 sing-box，无法控制云平台、服务管理器或其他软件的日志。导入 Xray/V2Ray 改为复制，需先停用原服务以免端口冲突。请只导入自己信任的本机文件。

## 验证范围

在 Windows 上使用 Bash 和官方 Windows 版 sing-box 1.14.12 检查了 21 种节点模板、配置合并、分享链接回读和基础增删改。对 Linux amd64 官方压缩包做了摘要及内容核对。安装路径、权限命令、服务控制等使用隔离目录及替身模拟，验证了错误摘要、配置失败、取消、正常更新与重启失败回滚。离线 HTML 在断网浏览器中验证了 4 张 PNG 的解码结果。尚未验证真实 Linux 服务、ARM64、证书签发、原机迁移和各客户端实际连通性。
