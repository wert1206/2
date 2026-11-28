# X-UI
简体中文|[ENGLISH](./README_EN.md)  


> 声明：该项目仅供个人学习、交流，请遵守当地法律法规,勿用于非法用途;请勿用于生产环境  
>文件来自创作者https://github.com/FranzKafkaYu/x-ui/releases/tag/0.3.4.4

支持单端口多用户、多协议的 xray 面板，究极缝合怪    
通过免费的Telegram bot方便快捷地进行监控、管理你的代理服务  
&#x26A1;`xtls-rprx-vision`与`reality`快速入手请看[这里](https://github.com/wert1206/2/wiki/%E8%8A%82%E7%82%B9%E9%85%8D%E7%BD%AE)  

# 文档目录  
- [功能介绍](#功能介绍)  
- [一键安装](#一键安装)  
- [效果预览](#效果预览)  
- [快捷方式](#快捷方式)  
- [变更记录](#变更记录)

# 功能介绍

- 系统状态监控
- 支持单端口多用户、多协议，网页可视化操作
- 支持的协议：vmess、vless、trojan、shadowsocks、shadowsocks 2022、dokodemo-door、socks、http
- 支持配置更多传输配置：http、tcp、ws、grpc、kcp、quic
- 流量统计，限制流量，限制到期时间，一键重置与设备监控
- 可自定义 xray 配置模板
- 支持 https 访问面板（自备域名 + ssl 证书）
- 支持一键SSL证书申请且自动续签
- Telegram bot通知、控制功能
- 更多高级配置项，详见面板 

:bulb:具体**使用、配置细节以及问题排查**请点击这里:point_right:[WIKI](https://github.com/wert1206/2/wiki):point_left:  
 Specific **Usages、Configurations and Debug** please refer to [WIKI](https://github.com/wert1206/2/wiki)    
# 一键安装
在安装前请确保你的系统支持`bash`环境,且系统网络正常  

&#x26A1;从原版升级也可使用该命令，数据不会丢失&#x26A1;

```
curl -fsSL https://raw.githubusercontent.com/wert1206/2/main/install.sh -o /tmp/xui-install.sh && sudo bash /tmp/xui-install.sh
```    

> 为什么不用 `bash <(curl ...)`：`sudo bash <(curl ...)` 会报 `/dev/fd/63: No such file or directory`——sudo 会关掉进程替换的文件描述符。上面的写法是先把脚本落盘再执行，root 和普通用户（sudo）都能用；已经是 root 时也可以直接 `bash /tmp/xui-install.sh`。

> 提示：`raw.githubusercontent.com` 对 `main` 这类分支地址有约 5 分钟 CDN 缓存（响应头 `cache-control: max-age=300`）。如果刚推送了改动、执行后看到的还是旧脚本的行为，把地址里的 `main` 换成对应的提交号（提交号内容不可变，不会命中旧缓存）：
```
curl -fsSL https://raw.githubusercontent.com/wert1206/2/<提交号>/install.sh -o /tmp/xui-install.sh && sudo bash /tmp/xui-install.sh
```
For English Users,please use the following command to install English supported version:  
```
curl -fsSL https://raw.githubusercontent.com/wert1206/2/main/install_en.sh -o /tmp/xui-install-en.sh && sudo bash /tmp/xui-install-en.sh
```
如需安装指定的版本,可以在上述命令中指定版本号,如指定版本为`0.3.4.4`,安装命令如下：    
```
curl -fsSL https://raw.githubusercontent.com/wert1206/2/main/install.sh -o /tmp/xui-install.sh && sudo bash /tmp/xui-install.sh 0.3.4.5   
```

> 注意：安装脚本是从本仓库的 Releases 下载安装包的，用之前先确保仓库里已经有对应版本的 release。

**网络不好装不上怎么办（国内服务器常见）**

安装脚本已经内置兜底：优先直连 GitHub，失败后自动改用 `ghproxy.net` / `gh-proxy.com` 两个镜像重试，版本号也不再依赖 `api.github.com`（改用 releases 跳转解析，不会撞 API 限流）。

- 如果连 `raw.githubusercontent.com` 本身都打不开，就用镜像地址执行：

```bash
curl -fsSL https://ghproxy.net/https://raw.githubusercontent.com/wert1206/2/main/install.sh -o /tmp/xui-install.sh && sudo bash /tmp/xui-install.sh
```

- 想换成自己的加速地址：

```bash
export XUI_GH_MIRROR="https://你的加速前缀/"
curl -fsSL https://raw.githubusercontent.com/wert1206/2/main/install.sh -o /tmp/xui-install.sh && sudo bash /tmp/xui-install.sh
```

- 镜像也失败时，手动安装：下载 Release 里的 `x-ui-linux-$(arch).tar.gz` 传到服务器，执行

```bash
mkdir -p /usr/local && tar -zxf x-ui-linux-amd64.tar.gz -C /usr/local
cd /usr/local/x-ui && chmod +x x-ui bin/xray-linux-amd64
cp x-ui.service /etc/systemd/system/ && systemctl daemon-reload && systemctl enable --now x-ui
```

- 指定版本安装（跳过“检测最新版本”这一步）：

```bash
curl -fsSL https://raw.githubusercontent.com/wert1206/2/main/install.sh -o /tmp/xui-install.sh && sudo bash /tmp/xui-install.sh 0.3.4.5
```

**完全不走 GitHub API 的方式**

脚本取版本号时优先用 `releases/latest` 的 302 跳转和 `releases.atom` 订阅源，这两条都不消耗 API 配额（每 IP 每小时 60 次那个限制不再影响安装）；`api.github.com` 只留作最后兜底。想做到干脆一个查询请求都不发，直接带版本号安装，脚本会跳过“检测最新版本”这一步：

```
curl -fsSL https://raw.githubusercontent.com/wert1206/2/main/install.sh -o /tmp/xui-install.sh && sudo bash /tmp/xui-install.sh 0.3.4.5
```

# 一键脚本（推荐）

在服务器上执行下面这条，全自动装好并启动，不需要输入任何东西，结束时屏幕上直接给出端口、账号、密码：

```bash
curl -fsSL https://raw.githubusercontent.com/wert1206/2/main/onekey.sh | sudo bash
```

可选项：

```bash
curl -fsSL https://raw.githubusercontent.com/wert1206/2/main/onekey.sh | sudo bash -s -- --port 8443 --user admin --pass 你的密码
curl -fsSL https://raw.githubusercontent.com/wert1206/2/main/onekey.sh | sudo bash -s -- --open-port   # 顺带放行防火墙
curl -fsSL https://raw.githubusercontent.com/wert1206/2/main/onekey.sh | sudo bash -s -- --status     # 看状态
```

不想用 raw（怕缓存旧内容），就用 codeload 取归档再跑，拿到的一定是指定 ref 的最新代码：

```bash
curl -fsSL https://codeload.github.com/wert1206/2/tar.gz/refs/heads/main | sudo tar -xz -C /tmp && sudo bash /tmp/2-main/xui-run.sh
```

`xui-run.sh` 也支持指定 ref 和透传参数：

```bash
bash /tmp/2-main/xui-run.sh --ref 0.3.4.5
bash /tmp/2-main/xui-run.sh -- --port 8443 --user admin --pass 你的密码
```

# 离线安装（本地上传安装包）

服务器连不上 GitHub 时，在自己电脑上把 Release 里的安装包下载下来，再传到服务器安装。

**要传的是这个文件**（Release 资产，约 23 MB，里面已经带编译好的 `x-ui` 和 `xray`）：

- `x-ui-linux-amd64.tar.gz`（普通 x86_64 服务器）
- `x-ui-linux-arm64.tar.gz`（ARM 服务器）

> 不要传 GitHub 的源码包（`2-main.tar.gz` / `Code → Download ZIP`）：源码包只有 `.go` 文件和 `bin/` 目录，没有编译好的主程序，直接解压是跑不起来的。

## 上传

```bash
scp x-ui-linux-amd64.tar.gz root@服务器IP:/root/
```

Windows 用 WinSCP / Xshell 拖进 `/root` 即可；有宝塔面板就用「文件」上传到 `/root`。

## 安装

把仓库里的 `onekey.sh` 也一起传上去（或者在当前目录执行下面这条下载），然后指定本地包安装，全程不联网：

```bash
curl -fsSL https://raw.githubusercontent.com/wert1206/2/main/onekey.sh -o onekey.sh
sudo bash onekey.sh --pkg /root/x-ui-linux-amd64.tar.gz --port 8443 --user admin --pass 你的密码
```

不带 `--port/--user/--pass` 时脚本会自动生成随机端口和随机账号密码，装完直接打印出来。

## 不用脚本、纯手工

```bash
cd /root && tar -xzf x-ui-linux-amd64.tar.gz && mv x-ui /usr/local/
cd /usr/local/x-ui && chmod +x x-ui bin/xray-linux-amd64
cp x-ui.service /etc/systemd/system/
./x-ui setting -username admin -password 你的密码
./x-ui setting -port 8443
systemctl daemon-reload && systemctl enable --now x-ui
systemctl status x-ui
```

# 服务器被墙 / 直连 GitHub 不通

典型现象：`curl: (35) Recv failure: Connection reset by peer`，或卡住不动。先按下面的顺序排除。

## 1. IPv6 路由不通（最常见，`github.com` 也跟着挂）

很多 VPS 的 `github.com` 会解析出 IPv6 地址，但机器没有可用 IPv6 路由，curl/wget 默认先试 IPv6 就一直卡到超时。强制走 IPv4 往往立刻恢复：

```bash
curl -4 -I https://github.com
```

仓库里的脚本（`onekey.sh`、`install.sh`、`x-ui-run.sh`）已经内置这个判断：检测到全局 IPv4 就自动给 curl 加 `-4`、给 wget 加 `--inet4-only`，不需要你手动处理。

## 2. `raw.githubusercontent.com` 被阻断（`github.com` 能通）

`raw.githubusercontent.com` 走的是另一个域名和 CDN，常被单独 RST。此时不要用 raw 地址拉脚本，改用镜像或 codeload：

```bash
# 镜像取脚本
curl -fsSL https://ghproxy.net/https://raw.githubusercontent.com/wert1206/2/main/onekey.sh -o onekey.sh && bash onekey.sh
```

```bash
# codeload 取整包归档（实测 codeload 在被墙环境通常可用）
curl -fsSL https://codeload.github.com/wert1206/2/tar.gz/refs/heads/main | tar -xz -C /tmp && bash /tmp/2-main/xui-run.sh
```

## 3. 完全不联网：本地上传安装包

```bash
bash onekey.sh --pkg /root/x-ui-linux-amd64.tar.gz --port 443 --user admin --pass 你的密码
```

## 4. 克隆仓库也失败

给 git 挂上镜像前缀，之后的 clone/pull/push 会自动改写地址：

```bash
git config --global url."https://ghproxy.net/https://github.com/".insteadOf "https://github.com/"
```

> 注意：一是镜像站可能失效，可换成 `https://gh-proxy.com/` 或自建反代；二是 `insteadOf` 对 SSH 地址无效，只能作用于 HTTPS。

## 5. 换镜像域名

脚本默认用 `ghproxy.net` 和 `gh-proxy.com`，也可以自己指定：

```bash
export XUI_GH_MIRROR="https://你的加速前缀/"
bash onekey.sh
```

## 6. 让面板从本仓库拉 Xray 内核（内核自托管）

面板里点“切换版本”默认是从官方 XTLS 仓库下载内核。如果你的服务器连不上 GitHub，
可以让它改从本仓库的镜像 Release 拉：

1. 先镜像内核（仓库已内置工作流，`Actions → Mirror Xray cores → Run workflow`，
   填 `v26.11.9,v26.10.31` 这样的版本号，留空则镜像最新 8 个）：

```bash
gh workflow run mirror-xray.yml -f versions=v26.11.9,v26.10.31
```

   完成后仓库里会出现 `xray-v26.11.9` 这样的 Release，内含 `Xray-linux-64.zip` 与
   `Xray-linux-arm64-v8a.zip`，资产名与官方一致。

2. 给 x-ui 服务加上环境变量，让它改从本仓库下载：

```bash
mkdir -p /etc/systemd/system/x-ui.service.d
printf '[Service]\nEnvironment="XUI_XRAY_REPO=wert1206/2"\nEnvironment="XUI_GH_MIRROR=https://ghproxy.net/"\n' \
  > /etc/systemd/system/x-ui.service.d/mirror.conf
systemctl daemon-reload && systemctl restart x-ui
```

| 变量 | 作用 |
| --- | --- |
| `XUI_XRAY_REPO` | 内核改从 `github.com/<owner>/<repo>/releases/download/xray-<版本>` 下载 |
| `XUI_GH_MIRROR` | 给下载地址加前缀，走加速域名 |

3. 想验证：`curl -I https://github.com/wert1206/2/releases/download/xray-v26.11.9/Xray-linux-64.zip` 返回 200/302 即可。

4. 版本列表默认仍读官方 API（只读一份 tag 列表，流量极小）；官方 API 不可用时，会自动回退到本仓库的 `xray-*` Release 列表。

# 自己发版

安装包不用手工拼，仓库里已经准备好自动化流程，两种方式任选：

**方式一：打 tag 自动发版（推荐）**

推一个 `0.x.y` 形式的 tag，GitHub Actions 会自动编译并创建 Release：

```bash
git tag 0.3.4.4
git push origin 0.3.4.4
```

只是想重跑一次、或给已有版本补发资产，也可以在仓库 `Actions → Release → Run workflow` 里手动填版本号触发。

**方式二：本地构建**

```bash
./build-release.sh              # 当前架构，版本取 config/version
./build-release.sh 0.3.4.4      # 指定版本号
./build-release.sh all 0.3.4.4  # amd64 + arm64（arm64 需 aarch64-linux-gnu-gcc）
```

产物在 `dist/`，把这几个文件拖进 Release 即可：

| 文件 | 用途 |
| --- | --- |
| `x-ui-linux-amd64.tar.gz` | 中文版 amd64 |
| `x-ui-linux-arm64.tar.gz` | 中文版 arm64 |
| `x-ui-linux-amd64-english.tar.gz` | 英文版 amd64 |
| `x-ui-linux-arm64-english.tar.gz` | 英文版 arm64 |
| `SHA256SUMS` | 校验值，`sha256sum -c SHA256SUMS` 可校验 |

包内固定为 `x-ui/` 目录：`x-ui` 主程序、`x-ui.service`、控制脚本 `x-ui.sh`（英文版为 `x-ui_en.sh`）、`bin/` 下的 `xray-linux-{arch}` 与 `geoip.dat`、`geosite.dat`，正是安装脚本解包后期待的结构。

构建时会用 tag 覆盖 `config/version`，所以面板和 `x-ui -v` 显示的版本号与 Release 一致。


# 效果预览  
`面板使用`:  
<details>
<summary><b>点击查看效果预览</b></summary>  
  
![image](https://user-images.githubusercontent.com/38254177/180629631-f76a05c8-ecf0-4685-bbc7-a7058747d213.png)  
![image](https://user-images.githubusercontent.com/38254177/180629662-b7a325fc-1ebb-47c9-992c-1e7c758a326b.png)


 </details>  
 
`Bot使用`:  
<details>
<summary><b>点击查看效果预览</b></summary>  
  
![image](https://user-images.githubusercontent.com/38254177/178551055-893936b7-b75f-4ee8-a773-eee7c6f43f51.png)  
 
</details>  

`流量提醒`:  
<details>
<summary><b>点击查看效果预览</b></summary> 
  
![image](https://user-images.githubusercontent.com/38254177/180039760-dc987a30-e21c-49a3-8e03-19666566a822.png)

</details>  

`SSH提醒`:  
<details>
<summary><b>点击查看效果预览</b></summary> 
  
![image](https://user-images.githubusercontent.com/38254177/180040129-2ec1a7c0-abd3-41dc-aab0-8cd22415c943.png)

</details>  

`限额提醒`:  
<details>
<summary><b>点击查看效果预览</b></summary> 
  
![image](https://user-images.githubusercontent.com/38254177/180040521-af6e9ef8-d7e5-44e8-834e-25b3b8e3e1b5.png)

</details>  

`到期提醒`:  
<details>
<summary><b>点击查看效果预览</b></summary> 
  
![image](https://user-images.githubusercontent.com/38254177/180041690-90ca4b1f-3a2d-470b-bc0c-eca9261a739a.png)

</details>  

`登录提醒`:  
<details>
<summary><b>点击查看效果预览</b></summary> 
  
![image](https://user-images.githubusercontent.com/38254177/180040913-b8bf2fe1-6fc1-43ab-a683-ae23db1866b2.png)  
![image](https://user-images.githubusercontent.com/38254177/180041179-a5f4cd52-a1ba-4aa9-abb2-b94e36722385.png)

</details>  

`用户速览`:  
<details>
<summary><b>点击查看效果预览</b></summary> 
  
![image](https://user-images.githubusercontent.com/38254177/230761101-20431dd7-5bce-489e-9139-0ceb9ab9a2dc.png)

</details>  

`用户查询`:  
<details>
<summary><b>点击查看效果预览</b></summary> 
  
![image](https://user-images.githubusercontent.com/38254177/230761252-c283c02d-82a4-46ce-a180-dfab4048180d.png)

</details>  



# 快捷方式
安装成功后，通过键入`x-ui`进入控制选项菜单，目前菜单内容：
```
  x-ui 面板管理脚本
  0. 退出脚本
————————————————
  1. 安装 x-ui
  2. 更新 x-ui
  3. 卸载 x-ui
————————————————
  4. 重置用户名密码
  5. 重置面板设置
  6. 设置面板端口
  7. 查看当前面板设置
————————————————
  8. 启动 x-ui
  9. 停止 x-ui
  10. 重启 x-ui
  11. 查看 x-ui 状态
  12. 查看 x-ui 日志
————————————————
  13. 设置 x-ui 开机自启
  14. 取消 x-ui 开机自启
————————————————
  15. 一键安装 bbr (最新内核)
  16. 一键申请SSL证书(acme申请)
 
面板状态: 已运行
是否开机自启: 是
xray 状态: 运行

请输入选择 [0-16]: 
```
# 配置要求  
## 内存  
- 128MB minimal/256MB+ recommend  
## OS  
- CentOS 7+
- Ubuntu 16+
- Debian 8+

# 变更记录   
- 2023.07.18：随机生成Reality dest与serverNames,去除微软域名;细化sniffing配置  
- 2023.06.10：开启TLS时自动复用面板证书与域名;增加证书热重载设定;优化设备限制功能  
- 2023.04.09：支持Reality;支持新的telegram bot控制指令  
- 2023.03.05：支持用户到期时间限制;随机用户名、密码与端口生成
- 2023.02.09：支持单端口内用户流量限制与统计；支持VLESS utls配置与分享链接导出  
- 2022.12.07：添加设备并发限制;细化tls配置,支持minVersion、maxVersion与cipherSuites选择    
- 2022.11.14：添加xtls-rprx-vision流控选项;定时自动更新geo与清除日志  
- 2022.10.23：实现全英文支持;增加批量导出分享链接功能；优化页面细节与Telegram通知    
- 2022.08.11：实现Vmess/Vless/Trojan单端口多用户；增加CPU使用超限提醒  
- 2022.07.28：增加acme standalone模式申请证书;增加x-ui自动保活机制;优化编译选项以适配更多系统  
- 2022.07.24：增加自动生成面板根路径，节点流量自动重置功能，设备IP接入变化通知功能
- 2022.07.21：增加节点IP接入变化提醒，Web面板增加停止/重启xray功能，优化部分翻译
- 2022.07.11：增加节点到期提醒、流量预警策略，增加Telegram bot节点复制、获取分享链接等
- 2022.07.03：重构Telegram bot功能，指令控制不再需要键盘输入;增加Trojan底层传输配置
- 2022.06.19：增加Shadowsocs2022新的Cipher，增加节点搜索、一键清除流量功能
- 2022.05.14：增加Telegram bot Command控制功能，支持关闭/开启/删除节点等
- 2022.04.25：增加SSH登录提醒、面板登录提醒
- 2022.04.23：增加更多Telegram bot提醒功能
- 2022.04.16：增加面板设置Telegram bot功能
- 2022.04.12：优化Telegram Bot通知提醒
- 2022.04.06：优化安装/更新流程，增加证书签发功能，添加Telegram bot机器人推送功能
# Telegram

[订阅频道](https://t.me/CoderfanBaby)  
[讨论群组](https://t.me/franzkafayu)

# 致谢

- [vaxilu/x-ui](https://github.com/vaxilu/x-ui)
- [XTLS/Xray-core](https://github.com/XTLS/Xray-core)
- [telegram-bot-api](https://github.com/go-telegram-bot-api/telegram-bot-api)  

# 广告赞助  

如果你觉得本项目对你有用,而且你也恰巧有这方面的需求,你也可以选择通过我的购买链接赞助我  
- [搬瓦工GIA高端线路](https://bandwagonhost.com/aff.php?aff=65703),仅推荐购买GIA套餐      
- [Cloudcone性价比主机提供商](https://app.cloudcone.com/?ref=7536)  
- [Spartan三网4837性价比主机](https://billing.spartanhost.net/aff.php?aff=1875)

  
如果你希望购买一些现成的代理服务,可选择下述代理服务
- [搬瓦工关联机场](https://justmysocks.net/members/aff.php?aff=18177)  
- [高端奶昔机场](https://nxboom.com/signupbyemail.aspx?MemberCode=2fd79885e45549049c66698f1eea154620230921234746)

VPS推送可关注电报[频道](https://t.me/VpsReStockAlert)  

## Stargazers over time

[![Stars](https://img.shields.io/github/stars/wert1206/2?style=social)](https://github.com/wert1206/2/stargazers)
