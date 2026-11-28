#!/usr/bin/env bash
# onekey.sh — x-ui 一键安装并启动（全自动、无交互）
#
# 用法：
#   bash onekey.sh                                   # 装最新版，默认 admin/admin，端口 8888
#   bash onekey.sh --port 8443 --user admin --pass 你的密码
#   bash onekey.sh --version 0.3.4.5                 # 指定版本
#   bash onekey.sh --open-port                       # 顺带放行防火墙端口
#   bash onekey.sh --pkg ./x-ui-linux-amd64.tar.gz   # 用本地上传的安装包，全程不联网
#   bash onekey.sh --status / --restart / --uninstall
#
# 环境变量：
#   XUI_GH_MIRROR   自定义加速前缀，例如 https://your-proxy/
#   XUI_PREFIX      安装目录，默认 /usr/local/x-ui
#   XUI_NO_SYSTEMD  设为 1 时不注册 systemd（仅解包，便于测试）
set -uo pipefail

red='\033[0;31m'; green='\033[0;32m'; yellow='\033[0;33m'; plain='\033[0m'
REPO="wert1206/2"
PREFIX="${XUI_PREFIX:-/usr/local/x-ui}"
MIRRORS="${XUI_GH_MIRROR-https://ghproxy.net/,https://gh-proxy.com/}"

VERSION=""; PORT=""; USERNAME=""; PASSWORD=""; OPEN_PORT=0; ACTION="install"; PKG=""
while [[ $# -gt 0 ]]; do
    case "$1" in
        --port)       PORT="$2"; shift 2 ;;
        --user)       USERNAME="$2"; shift 2 ;;
        --pass)       PASSWORD="$2"; shift 2 ;;
        --version|-v) VERSION="$2"; shift 2 ;;
        --pkg)        PKG="$2"; shift 2 ;;
        --prefix)     PREFIX="$2"; shift 2 ;;
        --open-port)  OPEN_PORT=1; shift ;;
        --status)     ACTION="status"; shift ;;
        --restart)    ACTION="restart"; shift ;;
        --uninstall)  ACTION="uninstall"; shift ;;
        -h|--help)    sed -n '2,16p' "$0"; exit 0 ;;
        [0-9]*.[0-9]*) VERSION="$1"; shift ;;
        *) echo -e "${red}未知参数: $1${plain}"; exit 1 ;;
    esac
done

log()  { echo -e "${green}[+]${plain} $*"; }
warn() { echo -e "${yellow}[!]${plain} $*"; }
die()  { echo -e "${red}[x]${plain} $*"; exit 1; }

need_root() { [[ $EUID -eq 0 ]] || die "请用 root 运行：sudo bash $0 ${*:-}"; }

pkg_install() {
    if command -v apt-get >/dev/null 2>&1; then
        apt-get update -qq >/dev/null 2>&1 || true
        apt-get install -y -qq "$@" >/dev/null 2>&1 || true
    elif command -v dnf >/dev/null 2>&1; then
        dnf install -y -q "$@" >/dev/null 2>&1 || true
    elif command -v yum >/dev/null 2>&1; then
        yum install -y -q "$@" >/dev/null 2>&1 || true
    fi
}

detect_arch() {
    local a; a=$(uname -m)
    case "$a" in
        x86_64|amd64|x64) echo amd64 ;;
        aarch64|arm64)    echo arm64 ;;
        s390x)            echo amd64 ;;
        *) die "不支持的架构: $a" ;;
    esac
}

# IPv4 优先：部分服务器 IPv6 路由不通，会让 github.com 也连不上（curl/wget 默认先试 IPv6）
CURL_IPV=""; WGET_IPV=""
if command -v ip >/dev/null 2>&1 && ip -4 addr show scope global 2>/dev/null | grep -q "inet "; then
    CURL_IPV="-4"; WGET_IPV="--inet4-only"
fi
mirror_url() { if [[ -n "$1" ]]; then printf '%s%s' "$1" "$2"; else printf '%s' "$2"; fi; }

# 逐个地址尝试下载（官方 + 镜像）
dl() {
    local url="$1" out="$2" pref
    for pref in "" ${MIRRORS//,/ }; do
        if command -v curl >/dev/null 2>&1; then
            curl ${CURL_IPV} -fsSL --connect-timeout 10 --max-time 180 "$(mirror_url "$pref" "$url")" -o "$out" 2>/dev/null && [[ -s "$out" ]] && return 0
        else
            wget -q ${WGET_IPV} --no-check-certificate -T 60 -t 1 -O "$out" "$(mirror_url "$pref" "$url")" 2>/dev/null && [[ -s "$out" ]] && return 0
        fi
    done
    rm -f "$out"; return 1
}

# 取最新版本号：302 跳转 → releases.atom → API 兜底（前两条不消耗 API 配额）
latest_version() {
    local v="" pref
    v=$(curl ${CURL_IPV} -Lsk --max-time 15 -o /dev/null -w '%{url_effective}' "https://github.com/${REPO}/releases/latest" 2>/dev/null | sed -n 's|.*/releases/tag/||p')
    [[ -n "$v" ]] && { printf '%s' "$v"; return; }
    for pref in "" ${MIRRORS//,/ }; do
        v=$(curl ${CURL_IPV} -Lsk --max-time 20 "$(mirror_url "$pref" "https://github.com/${REPO}/releases.atom")" 2>/dev/null \
            | grep -o '<title>[^<]*</title>' | sed -n '2{s|<title>||;s|</title>||;p}')
        [[ -n "$v" ]] && { printf '%s' "$v"; return; }
    done
    curl ${CURL_IPV} -Lsk --max-time 15 "https://api.github.com/repos/${REPO}/releases/latest" 2>/dev/null \
        | grep '"tag_name":' | sed -E 's/.*"([^"]+)".*/\1/'
}

have_systemd() { [[ -d /run/systemd/system ]]; }

open_firewall() { # $1=端口
    local p="$1"
    if command -v ufw >/dev/null 2>&1 && ufw status 2>/dev/null | grep -qi active; then
        ufw allow "$p"/tcp >/dev/null 2>&1 && log "ufw 已放行 $p/tcp"
    fi
    if command -v firewall-cmd >/dev/null 2>&1 && firewall-cmd --state >/dev/null 2>&1; then
        firewall-cmd --permanent --add-port="$p"/tcp >/dev/null 2>&1 && firewall-cmd --reload >/dev/null 2>&1 && log "firewalld 已放行 $p/tcp"
    fi
}

rand_str() { head -c 12 /dev/urandom | base64 | tr -d '=+/' | cut -c1-"$1"; }

show_info() {
    echo -e "${yellow}管理命令：${plain} x-ui   （菜单里选项 7 可重新查看登录信息）"
    echo -e "${yellow}服务状态：${plain} systemctl status x-ui   （或 bash onekey.sh --status）"
    echo -e "${yellow}日志：${plain} journalctl -u x-ui -f   或 x-ui log"
}

do_status() {
    need_root
    if have_systemd; then systemctl status x-ui --no-pager || true; else warn "当前环境没有 systemd"; fi
    [[ -x "$PREFIX/x-ui" ]] && "$PREFIX/x-ui" -v
}

do_restart() {
    need_root
    have_systemd || die "当前环境没有 systemd"
    systemctl restart x-ui && systemctl status x-ui --no-pager | head -5
}

do_uninstall() {
    need_root
    have_systemd && { systemctl stop x-ui 2>/dev/null; systemctl disable x-ui 2>/dev/null; }
    rm -f /etc/systemd/system/x-ui.service /usr/bin/x-ui
    rm -rf "$PREFIX"
    echo -e "${yellow}已移除程序和开机自启；配置库在 /etc/x-ui，如确认无用可执行：rm -rf /etc/x-ui${plain}"
}

do_install() {
    need_root
    local arch; arch=$(detect_arch)
    log "架构: $arch"

    command -v curl >/dev/null 2>&1 || pkg_install curl
    command -v tar  >/dev/null 2>&1 || pkg_install tar
    command -v wget >/dev/null 2>&1 || pkg_install wget

    local tmp; tmp=$(mktemp -d)
    local pkg=""
    if [[ -n "$PKG" ]]; then
        # 本地安装包：完全不联网
        [[ -f "$PKG" ]] || die "找不到本地安装包: $PKG"
        pkg="$tmp/$(basename "$PKG")"
        cp -f "$PKG" "$pkg"
        if [[ -z "$VERSION" ]]; then
            VERSION="本地包"
            # 能读到包内程序的版本号就用真实版本
            if [[ -x "$tmp/x-ui/x-ui" ]]; then
                v=$("$tmp/x-ui/x-ui" -v 2>/dev/null | head -1 | tr -d '\r')
                [[ -n "$v" ]] && VERSION="$v"
            fi
        fi
        log "使用本地安装包: $PKG"
    else
        if [[ -z "$VERSION" ]]; then
            VERSION=$(latest_version)
            [[ -n "$VERSION" ]] || die "获取最新版本失败，请指定：bash $0 --version 0.3.4.5"
            log "最新版本: $VERSION"
        else
            log "指定版本: $VERSION"
        fi
        pkg="$tmp/x-ui-linux-${arch}.tar.gz"
        log "下载安装包..."
        dl "https://github.com/${REPO}/releases/download/${VERSION}/x-ui-linux-${arch}.tar.gz" "$pkg" \
            || die "下载失败：确认 v${VERSION} 存在（Releases 里要有 x-ui-linux-${arch}.tar.gz）且网络可用"
    fi
    tar -tzf "$pkg" >/dev/null 2>&1 || die "安装包损坏或不是 .tar.gz"
    log "安装包就绪：$(du -h "$pkg" | cut -f1)"

    have_systemd && systemctl stop x-ui >/dev/null 2>&1 || true
    mkdir -p "$(dirname "$PREFIX")"
    rm -rf "$PREFIX"
    tar -xzf "$pkg" -C "$tmp"
    mkdir -p "$(dirname "$PREFIX")"
    mv "$tmp/x-ui" "$PREFIX"
    rm -rf "$tmp"

    chmod +x "$PREFIX/x-ui" "$PREFIX/bin/xray-linux-${arch}" 2>/dev/null
    [[ -f "$PREFIX/x-ui.sh" ]] && chmod +x "$PREFIX/x-ui.sh"
    log "已解包到 $PREFIX"

    # 账号/密码/端口：命令行指定 > 全新安装默认 admin/admin + 8888 > 升级保留
    local fresh=1
    [[ -f /etc/x-ui/x-ui.db ]] && fresh=0
    local new_port="$PORT" new_user="$USERNAME" new_pass="$PASSWORD"
    if [[ -z "$new_user" && $fresh -eq 1 ]]; then new_user="${XUI_DEFAULT_USER:-admin}"; fi
    if [[ -z "$new_pass" && $fresh -eq 1 ]]; then new_pass="${XUI_DEFAULT_PASS:-admin}"; fi
    if [[ -z "$new_port" && $fresh -eq 1 ]]; then new_port="${XUI_DEFAULT_PORT:-8888}"; fi

    if [[ -n "$new_user" && -n "$new_pass" ]]; then
        "$PREFIX/x-ui" setting -username "$new_user" -password "$new_pass" >/dev/null 2>&1 \
            || warn "设置账号密码失败，稍后可用 x-ui 菜单设置"
        log "账号密码已设置"
    fi
    if [[ -n "$new_port" ]]; then
        "$PREFIX/x-ui" setting -port "$new_port" >/dev/null 2>&1 || warn "设置端口失败"
        log "面板端口设为 $new_port"
    fi

    if [[ "${XUI_NO_SYSTEMD:-0}" != "1" ]] && have_systemd; then
        if [[ -f "$PREFIX/x-ui.service" ]]; then
            sed -e "s|/usr/local/x-ui|$PREFIX|g" "$PREFIX/x-ui.service" > /etc/systemd/system/x-ui.service
        else
            cat > /etc/systemd/system/x-ui.service <<EOF
[Unit]
Description=x-ui Service
After=network.target
Wants=network.target

[Service]
Type=simple
WorkingDirectory=$PREFIX/
ExecStart=$PREFIX/x-ui

[Install]
WantedBy=multi-user.target
EOF
            cp -f /etc/systemd/system/x-ui.service "$PREFIX/x-ui.service" 2>/dev/null || true
        fi
        systemctl daemon-reload
        systemctl enable x-ui >/dev/null 2>&1
        systemctl restart x-ui
        sleep 2
        if systemctl is-active --quiet x-ui; then log "服务已启动"; else warn "服务未起来，看日志：journalctl -u x-ui -n 50 --no-pager"; fi
    else
        warn "未注册 systemd（当前环境没有 systemd 或 XUI_NO_SYSTEMD=1）；手工启动：$PREFIX/x-ui"
    fi

    # 管理脚本 x-ui：优先用包里自带的 x-ui.sh，缺失时从仓库补一份
    local mgr="$PREFIX/x-ui.sh"
    if [[ -f "$mgr" ]]; then
        cp -f "$mgr" /usr/bin/x-ui && chmod +x /usr/bin/x-ui && log "管理脚本已安装到 /usr/bin/x-ui"
    elif dl "https://raw.githubusercontent.com/${REPO}/main/x-ui.sh" /usr/bin/x-ui; then
        chmod +x /usr/bin/x-ui; log "管理脚本已下载到 /usr/bin/x-ui"
    else
        warn "管理脚本获取失败，不影响面板运行，可稍后手动补"
    fi
    if [[ -n "$new_port" ]] && [[ $OPEN_PORT -eq 1 ]]; then open_firewall "$new_port"; fi

    echo
    echo -e "${green}==============================================${plain}"
    echo -e "${green}  x-ui v${VERSION} 安装完成${plain}"
    echo -e "${green}==============================================${plain}"
    if [[ -n "$new_port" ]]; then echo -e "  面板端口：${yellow}${new_port}${plain}"; fi
    if [[ -n "$new_user" ]]; then echo -e "  登录账号：${yellow}${new_user}${plain}"; fi
    if [[ -n "$new_pass" ]]; then echo -e "  登录密码：${yellow}${new_pass}${plain}"; fi
    if [[ $fresh -eq 0 ]]; then echo -e "  （检测到已有配置库，账号端口保持原样）"; fi
    echo -e "  面板地址：${yellow}http://<服务器IP>:${new_port:-54321}${plain}"
    echo -e "${green}==============================================${plain}"
    echo "  请立即保存上面的账号密码。忘记可执行 x-ui 后按 7 查询。"
    show_info
}

case "$ACTION" in
    install)    do_install ;;
    status)     do_status ;;
    restart)    do_restart ;;
    uninstall)  do_uninstall ;;
esac
