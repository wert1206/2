# x-ui

简体中文 | [English](./README_EN.md)

都是复制过来的，不是本人的，我啥都不会
都是复制过来的，不是本人的，我啥都不会
They are all copied, not mine. I don't know anything
They are all copied, not mine. I don't know anything








![Release](https://img.shields.io/github/v/release/wert1206/2?label=release)
![Stars](https://img.shields.io/github/stars/wert1206/2?style=social)

基于 [FranzKafkaYu/x-ui](https://github.com/FranzKafkaYu/x-ui) `0.3.4.4` 整理的多协议 Xray 面板。相比原版，安装链路做了三处改造，专门照顾国内 / 直连 GitHub 不通的服务器：

- **自带最新 Xray 内核**：发布包 `bin/` 里就是 Xray 26.11.9 与最新 `geoip/geosite`，装完即最新，不用再去面板点下载
- **安装不容易失败**：优先 IPv4、镜像兜底、版本号不依赖 API 配额，还能用本地包离线装
- **内核可自托管**：面板“切换版本”可改成从本仓库的镜像 Release 下载，彻底不碰官方仓库

> 声明：本项目仅供个人学习与技术交流，请遵守所在地法律法规，勿用于非法用途，不建议用于生产环境。代码来源于 [FranzKafkaYu/x-ui](https://github.com/FranzKafkaYu/x-ui)（tag `0.3.4.4`），遵循原项目许可。

**装完的默认值**

| 项 | 值 | 怎么改 |
| --- | --- | --- |
| 账号 / 密码 | `admin` / `admin` | 安装时 `--user` / `--pass` 指定，或装完 `x-ui` 菜单第 4 项 |
| 面板端口 | `8888` | 安装时 `--port` 指定，或装完 `x-ui` 菜单第 6 项 |
| 面板根路径 | 安装时随机生成 | `x-ui` 菜单第 7 项查看 |

首次登录请先把密码改掉，并只在安全组里放行自己的 IP。

## 目录

- [功能](#功能)
- [快速安装](#快速安装)
- [离线安装](#离线安装)
- [升级 / 重装 / 卸载](#升级--重装--卸载)
- [连不上 GitHub 怎么办](#连不上-github-怎么办)
- [面板管理](#面板管理)
- [Xray 内核与版本切换](#xray-内核与版本切换)
- [常见问题](#常见问题)
- [自己发版](#自己发版)
- [配置要求](#配置要求)
- [致谢](#致谢)

## 功能

- 系统状态监控；单端口多用户、多协议；网页可视化操作
- 协议：vmess / vless / trojan / shadowsocks / shadowsocks 2022 / dokodemo-door / socks / http
- 传输：tcp / ws / grpc / http / kcp / quic，支持 `xtls-rprx-vision` 与 `reality`
- 流量统计与限额、到期时间、设备并发限制、一键重置
- 自定义 Xray 配置模板、HTTPS 面板（自备域名 + 证书）、acme 申请与自动续签
- Telegram bot 通知与控制

细节配置与排错见 [WIKI](https://github.com/wert1206/2/wiki)，`reality` / `vision` 上手见 [节点配置](https://github.com/wert1206/2/wiki/%E8%8A%82%E7%82%B9%E9%85%8D%E7%BD%AE)。

## 快速安装

需要 `bash` 环境与 root 权限。已装过 x-ui 的机器可以原地跑，升级时保留原有账号、端口与节点数据。

| 方式 | 适合场景 |
| --- | --- |
| 一键脚本 `onekey.sh` | 想全自动装完直接用 |
| 标准脚本 `install.sh` | 想交互确认每一步，或要英文界面 |
| 离线包 `--pkg` | 服务器连不上 GitHub |

**一键脚本（推荐）**

```bash
curl -fsSL https://raw.githubusercontent.com/wert1206/2/main/onekey.sh -o /tmp/onekey.sh && sudo bash /tmp/onekey.sh
```

全程无交互，结束后打印面板地址与登录信息。常用参数：

```bash
sudo bash /tmp/onekey.sh --port 8443 --user admin --pass 你的密码
sudo bash /tmp/onekey.sh --open-port      # 顺带放行防火墙
sudo bash /tmp/onekey.sh --status         # 查看运行状态
sudo bash /tmp/onekey.sh --restart        # 重启面板
```

**标准脚本（交互式）**

```bash
curl -fsSL https://raw.githubusercontent.com/wert1206/2/main/install.sh -o /tmp/xui-install.sh && sudo bash /tmp/xui-install.sh
curl -fsSL https://raw.githubusercontent.com/wert1206/2/main/install_en.sh -o /tmp/xui-install-en.sh && sudo bash /tmp/xui-install-en.sh
```

提问时直接回车即取默认值 `admin` / `admin` / `8888`。

**指定版本安装**（跳过“检测最新版本”，不消耗任何 API 配额）

```bash
curl -fsSL https://raw.githubusercontent.com/wert1206/2/main/install.sh -o /tmp/xui-install.sh && sudo bash /tmp/xui-install.sh 0.3.4.8
```

> 别写成 `sudo bash <(curl ...)`：`sudo` 会关掉进程替换的 fd，报 `/dev/fd/63: No such file or directory`。先落盘再执行，root 与 sudo 用户都正常。
>
> `raw.githubusercontent.com` 对 `main` 有约 5 分钟 CDN 缓存。刚推完改动却看到旧行为时，把地址里的 `main` 换成提交号。

## 离线安装

服务器连不上 GitHub 时，在能上网的机器上把安装包下下来传过去。

**要传的是编译好的 Release 包（约 31 MB，含 `x-ui` 与 `bin/xray-linux-*`）：**

- `x-ui-linux-amd64.tar.gz` — x86_64
- `x-ui-linux-arm64.tar.gz` — ARM
- 下载页：<https://github.com/wert1206/2/releases/latest>

> 不要传源码包（`2-main.tar.gz`、`Code → Download ZIP`）：里面只有 `.go` 源码，没有编译好的主程序，解压跑不起来。

```bash
scp x-ui-linux-amd64.tar.gz root@服务器IP:/root/
```

Windows 用 WinSCP / Xshell 拖进 `/root`，宝塔面板用「文件」上传。然后二选一。

**A. 用脚本装（推荐，全程不联网）**

把仓库里的 `onekey.sh` 一起传到 `/root`，然后：

```bash
cd /root
sudo bash onekey.sh --pkg /root/x-ui-linux-amd64.tar.gz
```

想要别的账号端口就加 `--port 8443 --user 你的账号 --pass 你的密码`；也可以用环境变量一次性改默认值：

```bash
export XUI_DEFAULT_USER=admin XUI_DEFAULT_PASS=你的密码 XUI_DEFAULT_PORT=8888
```

**B. 纯手工装**

```bash
cd /root
tar -xzf x-ui-linux-amd64.tar.gz
rm -rf /usr/local/x-ui          # 只删程序目录，/etc/x-ui/x-ui.db 保留
mv x-ui /usr/local/
cd /usr/local/x-ui
chmod +x x-ui bin/xray-linux-amd64 x-ui.sh
ln -sf /usr/local/x-ui/x-ui.sh /usr/bin/x-ui     # 没有这行，x-ui 命令用不了
cp x-ui.service /etc/systemd/system/
./x-ui setting -username admin -password admin -port 8888
systemctl daemon-reload
systemctl enable --now x-ui
```

三个容易踩的点：`mv x-ui /usr/local/` 在已装过的机器上会变成 `/usr/local/x-ui/x-ui` 嵌套，所以先 `rm -rf`；包里的 `x-ui.sh` 是菜单脚本，不装它 `x-ui` 命令不可用；数据在 `/etc/x-ui/x-ui.db`，删程序目录不影响节点和账号。

## 升级 / 重装 / 卸载

```bash
# 升级到最新版本（保留数据与设置）
sudo bash /tmp/onekey.sh

# 换配置重装：账号密码端口都覆盖
sudo bash /tmp/onekey.sh --user admin --pass 新密码 --port 8888

# 卸载
sudo bash /tmp/onekey.sh --uninstall
```

升级后确认版本与内核：

```bash
/usr/local/x-ui/x-ui -v
/usr/local/x-ui/bin/xray-linux-amd64 -version | head -1
```

## 连不上 GitHub 怎么办

典型现象：`curl: (35) Recv failure: Connection reset by peer`，或一直卡着不动。按顺序排查，基本都能救回来。

**1. IPv6 路由不通（最常见）**

很多 VPS 上 `github.com` 会解析出 IPv6，但机器没有 IPv6 路由，curl/wget 先试 IPv6 就卡到超时。强制 IPv4 往往立刻恢复：

```bash
curl -4 -I https://github.com
```

`onekey.sh`、`install.sh`、`xui-run.sh` 已内置这层判断，检测到全局 IPv4 就自动给 curl 加 `-4`、给 wget 加 `--inet4-only`，不用手动处理。

**2. `raw.githubusercontent.com` 被 RST（`github.com` 能通）**

raw 走另一个域名与 CDN，常被单独干掉。改用镜像或 codeload：

```bash
# 镜像取脚本
curl -fsSL https://ghproxy.net/https://raw.githubusercontent.com/wert1206/2/main/onekey.sh -o onekey.sh && sudo bash onekey.sh

# codeload 取整包归档，拿到的一定是指定 ref 的最新代码
curl -fsSL https://codeload.github.com/wert1206/2/tar.gz/refs/heads/main | tar -xz -C /tmp && sudo bash /tmp/2-main/xui-run.sh
```

`xui-run.sh` 支持指定 ref 与透传参数：

```bash
bash /tmp/2-main/xui-run.sh --ref 0.3.4.8
bash /tmp/2-main/xui-run.sh -- --port 8888
```

**3. 换加速域名**

脚本默认用 `ghproxy.net` / `gh-proxy.com`，也可以自己指定：

```bash
export XUI_GH_MIRROR="https://你的加速前缀/"
sudo bash onekey.sh
```

**4. 连 clone 都失败**

给 git 挂镜像前缀，之后 HTTPS 的 clone/pull/push 自动改写：

```bash
git config --global url."https://ghproxy.net/https://github.com/".insteadOf "https://github.com/"
```

镜像站可能失效，可换 `gh-proxy.com` 或自建反代；`insteadOf` 对 SSH 地址无效。

**5. 一点都不想联网**

回到 [离线安装](#离线安装)，用本地包装。

## 面板管理

安装完成后键入 `x-ui` 进入菜单：

```
  0. 退出脚本
  1. 安装 x-ui        2. 更新 x-ui       3. 卸载 x-ui
  4. 重置用户名密码    5. 重置面板设置    6. 设置面板端口    7. 查看当前面板设置
  8. 启动 x-ui        9. 停止 x-ui       10. 重启 x-ui
  11. 查看 x-ui 状态  12. 查看 x-ui 日志
  13. 设置开机自启     14. 取消开机自启
  15. 一键安装 bbr    16. 一键申请 SSL 证书
```

<details>
<summary>面板截图</summary>

![面板](https://user-images.githubusercontent.com/38254177/180629631-f76a05c8-ecf0-4685-bbc7-a7058747d213.png)
![节点](https://user-images.githubusercontent.com/38254177/180629662-b7a325fc-1ebb-47c9-992c-1e7c758a326b.png)

</details>

## Xray 内核与版本切换

发布包默认内置最新内核（当前 **Xray 26.11.9**，配套 `geoip.dat` / `geosite.dat`），装完即用，不依赖面板内下载。

面板“系统状态 → xray 版本 → 切换版本”会从 GitHub 拉内核，为此加了三层保障：

- 下载带 30s / 180s 超时与 HTTP 状态码校验，失败会明确报错，不再静默卡死
- `XUI_GH_MIRROR` 可给下载地址加加速前缀
- `XUI_XRAY_REPO` 可让内核改从自有仓库的镜像 Release 下载

**内核自托管（推荐给连不上 GitHub 的机器）**

仓库内置工作流 `Mirror Xray cores`，把官方产物原样镜像成 `xray-v26.11.9` 形式的 Release，资产名与官方一致：

```bash
gh workflow run mirror-xray.yml -f versions=v26.11.9,v26.10.31
```

留空则镜像最新 8 个，每月也会自动补一次。随后在服务器上给服务加环境变量：

```bash
mkdir -p /etc/systemd/system/x-ui.service.d
printf '[Service]\nEnvironment="XUI_XRAY_REPO=wert1206/2"\nEnvironment="XUI_GH_MIRROR=https://ghproxy.net/"\n' \
  > /etc/systemd/system/x-ui.service.d/mirror.conf
systemctl daemon-reload && systemctl restart x-ui
```

| 变量 | 作用 |
| --- | --- |
| `XUI_XRAY_REPO` | 内核改从 `github.com/<owner>/<repo>/releases/download/xray-<版本>` 下载 |
| `XUI_GH_MIRROR` | 给下载地址加加速前缀 |

验证：`curl -I https://github.com/wert1206/2/releases/download/xray-v26.11.9/Xray-linux-64.zip` 返回 200/302 即可。

版本列表默认读官方 API（只取一份 tag 列表，流量极小），官方 API 不可用时自动回退到本仓库的 `xray-*` 列表。老配置若在 26.x 上起不来，`tail -n 30 /var/log/x-ui/x-ui.log` 会指出不兼容字段，改配置或退回 1.4.2 即可。

## 常见问题

**面板打不开**

```bash
systemctl is-active x-ui          # 服务是否在跑
ss -ltnp | grep 8888              # 端口是否监听
journalctl -u x-ui -n 50 --no-pager
```

服务正常但外网访问不了，多半是安全组 / 防火墙没放行端口；另外别忘了路径：`http://IP:8888/你的根路径`，根路径用 `x-ui` 菜单第 7 项查看。

**菜单第 7 项报 `flag provided but not defined: -show`**

`0.3.5.0` 之前的包主程序没实现 `setting -show`，菜单读不到面板信息。升级到 `0.3.5.0+` 即可正常显示端口与根路径；临时也可直接看库：

```bash
sqlite3 /etc/x-ui/x-ui.db "select key,value from settings where key='webPort'"
```

**忘了账号密码**：`x-ui` 菜单第 4 项可重置，或直接 `x-ui setting -username admin -password admin`。

**端口被占用**：`x-ui setting -port 8443` 换一个，再 `systemctl restart x-ui`。

**xray 显示未运行**：先看 `bin/xray-linux-amd64 -version` 能不能跑，再看日志里的配置报错；节点配置有误时面板本身正常、xray 起不来。

**升级后配置丢失**：数据在 `/etc/x-ui/x-ui.db`，升级脚本不会删它。重装前先备份这个文件。

**xray 状态 error，日志 `bind: address already in use`**

切换版本后 xray 没起来，多半是节点端口被别的程序占了（80/443 最常见，nginx、apache 或旧的代理进程）。先看是谁：

```bash
ss -ltnp | grep ':80 '        # 换成你的节点端口
```

- 占端口的是 nginx 且只是默认页：`systemctl stop nginx && systemctl disable nginx`，再 `systemctl restart x-ui`
- 占端口的服务还要用：在面板里把该入站的端口改成空闲端口（如 8443），客户端同步改端口

切换内核本身不影响配置，报错只是因为重启时重新绑定端口失败。

**CentOS 7 上面板起不来，日志报 `GLIBC_2.28 not found`**

旧版本（`0.3.4.8` 及以前）在 Ubuntu 高版本镜像里编译，依赖 glibc 2.28+，CentOS 7 只有 2.17，直接拒绝运行。换 `0.3.4.9+` 的静态包即可：

```bash
curl -4 -L -o /tmp/x.tgz https://ghproxy.net/https://github.com/wert1206/2/releases/download/0.3.4.9/x-ui-linux-amd64.tar.gz
tar -xzf /tmp/x.tgz -C /tmp && cp /tmp/x-ui/x-ui /usr/local/x-ui/x-ui && chmod +x /usr/local/x-ui/x-ui
systemctl restart x-ui && systemctl is-active x-ui
```

判断依据：`/usr/local/x-ui/x-ui -v` 直接报 `version 'GLIBC_2.28' not found`，就是这个问题，跟配置无关。

**CentOS 7 装了 iptables 规则，外网还是打不开**

CentOS 7 常预置 `INPUT DROP` 的 iptables 规则，只放行了 22/80/443 等。确认并放行面板端口：

```bash
iptables -S INPUT | grep -E "dport (8888|你的端口)"
iptables -I INPUT -p tcp --dport 8888 -j ACCEPT
service iptables save 2>/dev/null || iptables-save > /etc/sysconfig/iptables
```

阿里云还要在安全组入方向放行同一端口，两层都通才访问得到。

**装完必须做的事**：改密码、限制面板端口来源 IP、按需开启 HTTPS。

## 自己发版

安装包不用手工拼，两条路：

**方式一：打 tag 自动发版（推荐）**

推 `0.x.y` 形式的 tag，Actions 自动编译（Go 1.18 + cgo，arm64 交叉编译）、打包四个 tar.gz + `SHA256SUMS` 并创建 Release，同时把当时最新的 Xray 内核打进包：

```bash
git tag 0.3.4.9
git push origin 0.3.4.9
```

只想重跑或给已有版本补资产，用 `Actions → Release → Run workflow` 手动填版本号。

**方式二：本地构建**

```bash
./build-release.sh              # 当前架构，版本取 config/version
./build-release.sh 0.3.4.9      # 指定版本号
./build-release.sh all 0.3.4.9  # amd64 + arm64（arm64 需 aarch64-linux-gnu-gcc）
```

产物在 `dist/`：

| 文件 | 用途 |
| --- | --- |
| `x-ui-linux-amd64.tar.gz` | 中文版 amd64 |
| `x-ui-linux-arm64.tar.gz` | 中文版 arm64 |
| `x-ui-linux-{arch}-english.tar.gz` | 英文版 |
| `SHA256SUMS` | 校验值，`sha256sum -c SHA256SUMS` |

包内固定为 `x-ui/`：主程序 `x-ui`、`x-ui.service`、控制脚本 `x-ui.sh`（英文版 `x-ui_en.sh`）、`bin/` 下的 `xray-linux-{arch}` 与 `geoip.dat`、`geosite.dat`。构建时用 tag 覆盖 `config/version`，面板与 `x-ui -v` 显示的版本号和 Release 一致。

## 配置要求

- 内存：最低 128MB，建议 256MB+
- 系统：CentOS 7+ / Ubuntu 16+ / Debian 8+
- 兼容性：`0.3.4.9` 起主程序改为**静态编译**，不再依赖系统 glibc，CentOS 7（glibc 2.17）可正常启动；更早的版本在 CentOS 7 上会报 `GLIBC_2.28 not found`，请升级到 `0.3.4.9+`

## 致谢

- [vaxilu/x-ui](https://github.com/vaxilu/x-ui)
- [FranzKafkaYu/x-ui](https://github.com/FranzKafkaYu/x-ui)
- [XTLS/Xray-core](https://github.com/XTLS/Xray-core)
- [telegram-bot-api](https://github.com/go-telegram-bot-api/telegram-bot-api)

<details>
<summary>上游变更记录（0.3.4.4 及以前）</summary>

- 2023.07.18：随机生成 Reality dest 与 serverNames，细化 sniffing 配置
- 2023.06.10：TLS 自动复用面板证书与域名；证书热重载；优化设备限制
- 2023.04.09：支持 Reality；新增 bot 控制指令
- 2023.03.05：用户到期时间限制；随机用户名、密码与端口
- 2023.02.09：单端口内用户流量限制与统计；VLESS utls 与分享链接导出
- 2022.12.07：设备并发限制；tls minVersion/maxVersion/cipherSuites
- 2022.11.14：`xtls-rprx-vision` 流控；定时更新 geo 与清理日志
- 2022.10.23：全英文支持；批量导出分享链接
- 2022.08.11：vmess/vless/trojan 单端口多用户；CPU 超限提醒
- 2022.07.28：acme standalone 申请证书；自动保活
- 2022.07.24：自动生成面板根路径；节点流量自动重置
- 2022.07.21：节点 IP 变化提醒；面板停止/重启 xray
- 2022.07.11：到期提醒、流量预警；bot 节点复制与分享链接
- 2022.07.03：bot 重构，指令控制免键盘输入；Trojan 底层传输配置
- 2022.06.19：Shadowsocks 2022 新 Cipher；节点搜索、一键清流量
- 2022.05.14：bot Command 控制，支持开关/删除节点
- 2022.04.25：SSH 登录提醒、面板登录提醒
- 2022.04.06～04.23：bot 提醒与通知能力建设

</details>
