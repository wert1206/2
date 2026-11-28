#!/usr/bin/env bash
# xui-run.sh — 用 codeload 取仓库归档，再执行仓库里的 onekey.sh 一键装好并启动
#
# 为什么要绕这一道：codeload 的归档不经过 raw 的 5 分钟 CDN 缓存，拿到的一定是所指定 ref 的最新内容。
#
# 用法：
#   curl ${CURL_IPV} -fsSL https://codeload.github.com/wert1206/2/tar.gz/refs/heads/main | tar -xz -C /tmp && bash /tmp/2-main/xui-run.sh --run
#   或者先把本文件存下来：bash xui-run.sh
#
#   bash xui-run.sh                          # 用 refs/heads/main，装最新版，随机账号密码端口
#   bash xui-run.sh --ref 0.3.4.5            # 用某个 tag 的归档
#   bash xui-run.sh --ref 6bde17b            # 用某个提交的归档
#   bash xui-run.sh -- --port 8443 --user admin --pass 你的密码
#
# 参数说明：-- 之后的参数会原样传给 onekey.sh（--port/--user/--pass/--version/--open-port 等）。
set -uo pipefail

red='\033[0;31m'; green='\033[0;32m'; yellow='\033[0;33m'; plain='\033[0m'
REPO="wert1206/2"
CODELOAD="https://codeload.github.com/${REPO}"
REF="refs/heads/main"
MIRRORS="${XUI_GH_MIRROR-https://ghproxy.net/,https://gh-proxy.com/}"
PASS_ARGS=()

log()  { echo -e "${green}[+]${plain} $*"; }
warn() { echo -e "${yellow}[!]${plain} $*"; }
die()  { echo -e "${red}[x]${plain} $*"; exit 1; }

while [[ $# -gt 0 ]]; do
    case "$1" in
        --ref) REF="$2"; shift 2 ;;
        --) shift; PASS_ARGS=("$@"); break ;;
        -h|--help) sed -n '2,18p' "$0"; exit 0 ;;
        *) die "未知参数: $1（传给 onekey.sh 的参数请放在 -- 之后）" ;;
    esac
done

# 归一键值：tag / 提交 / refs/...
if [[ "$REF" != refs/* ]]; then
    if [[ "$REF" =~ ^[0-9a-f]{7,40}$ ]]; then
        REF_PATH="$REF"                  # 提交
    else
        REF_PATH="refs/tags/$REF"        # 版本号当 tag 处理
    fi
else
    REF_PATH="$REF"
fi

# IPv4 优先：部分服务器 IPv6 路由不通，会让 github.com 也连不上（curl/wget 默认先试 IPv6）
CURL_IPV=""; WGET_IPV=""
if command -v ip >/dev/null 2>&1 && ip -4 addr show scope global 2>/dev/null | grep -q "inet "; then
    CURL_IPV="-4"; WGET_IPV="--inet4-only"
fi
mirror_url() { if [[ -n "$1" ]]; then printf '%s%s' "$1" "$2"; else printf '%s' "$2"; fi; }

[[ $EUID -eq 0 ]] || die "请用 root 运行：sudo bash $0 $*"

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

url="${CODELOAD}/tar.gz/${REF_PATH}"
log "归档地址: $url"

ok=0
for pref in "" ${MIRRORS//,/ }; do
    if curl ${CURL_IPV} -fsSL --connect-timeout 10 --max-time 180 "$(mirror_url "$pref" "$url")" -o "$tmp/repo.tar.gz" 2>/dev/null \
        && [[ -s "$tmp/repo.tar.gz" ]]; then ok=1; break; fi
done
[[ $ok -eq 1 ]] || die "下载归档失败，检查网络或 ref 是否存在: $REF_PATH"

tar -xzf "$tmp/repo.tar.gz" -C "$tmp" || die "归档解压失败"
dir=$(find "$tmp" -maxdepth 1 -mindepth 1 -type d | head -1)
[[ -d "$dir" ]] || die "归档结构异常"

script="$dir/onekey.sh"
if [[ ! -f "$script" ]]; then
    # 兼容旧快照：没有 onekey.sh 就退回官方 install.sh
    script="$dir/install.sh"
    [[ -f "$script" ]] || die "归档里既没有 onekey.sh 也没有 install.sh"
fi

log "已取出 $(basename "$script")，开始安装"
if [[ ${#PASS_ARGS[@]} -eq 0 ]] && [[ "$(basename "$script")" == "install.sh" ]]; then
    warn "onekey.sh 不存在，改用 install.sh（交互式，需要你手动输 y 和账号密码）"
    bash "$script"
else
    bash "$script" "${PASS_ARGS[@]}"
fi
