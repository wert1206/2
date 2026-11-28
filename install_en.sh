#!/bin/bash

red='\033[0;31m'
green='\033[0;32m'
yellow='\033[0;33m'
plain='\033[0m'

# ---- GitHub 下载兜底：直连失败自动切镜像 ----
# 自定义镜像前缀：export XUI_GH_MIRROR="https://your-proxy/"（留空则只用官方地址）
XUI_GH_MIRRORS="${XUI_GH_MIRROR-https://ghproxy.net/,https://gh-proxy.com/}"

# IPv4 优先：部分服务器 IPv6 路由不通，会让 github.com 也连不上（curl/wget 默认先试 IPv6）
CURL_IPV=""; WGET_IPV=""
if command -v ip >/dev/null 2>&1 && ip -4 addr show scope global 2>/dev/null | grep -q "inet "; then
    CURL_IPV="-4"; WGET_IPV="--inet4-only"
fi
gh_mirror_url() { # $1=前缀(可为空) $2=原始地址
    if [ -n "$1" ]; then printf '%s%s' "$1" "$2"; else printf '%s' "$2"; fi
}

gh_download() { # $1=原始地址 $2=保存路径；逐个前缀尝试
    local url="$1" out="$2" pref
    for pref in "" ${XUI_GH_MIRRORS//,/ }; do
        if wget -q ${WGET_IPV} --no-check-certificate -T 30 -t 1 -O "$out" "$(gh_mirror_url "$pref" "$url")" && [ -s "$out" ]; then
            return 0
        fi
    done
    rm -f "$out"
    return 1
}

gh_latest_tag() { # 取最新版本号，失败输出空；优先走不消耗 API 的通道
    local v=""
    # 1) releases/latest 的 302 跳转：不消耗 API 配额
    v=$(curl ${CURL_IPV} -Lsk --max-time 20 -o /dev/null -w '%{url_effective}' "https://github.com/wert1206/2/releases/latest" 2>/dev/null | sed -n 's|.*/releases/tag/||p')
    # 2) releases.atom 订阅源：不消耗 API 配额，直连失败时逐个镜像重试
    if [ -z "$v" ]; then
        local pref
        for pref in "" ${XUI_GH_MIRRORS//,/ }; do
            v=$(curl ${CURL_IPV} -Lsk --max-time 25 "$(gh_mirror_url "$pref" "https://github.com/wert1206/2/releases.atom")" 2>/dev/null \
                | grep -o '<title>[^<]*</title>' | sed -n '2{s|<title>||;s|</title>||;p}')
            if [ -n "$v" ] && [ "$v" != "Release notes from 2" ]; then break; fi
            v=""
        done
    fi
    if [ -z "$v" ]; then
        v=$(curl ${CURL_IPV} -Lsk --max-time 20 "https://api.github.com/repos/wert1206/2/releases/latest" 2>/dev/null | grep '"tag_name":' | sed -E 's/.*"([^"]+)".*/\1/')
    fi
    if [ -z "$v" ]; then
        v=$(curl ${CURL_IPV} -Lsk --max-time 20 "https://gh-proxy.com/https://api.github.com/repos/wert1206/2/releases/latest" 2>/dev/null | grep '"tag_name":' | sed -E 's/.*"([^"]+)".*/\1/')
    fi
    printf '%s' "$v"
}


cur_dir=$(pwd)

# check root
[[ $EUID -ne 0 ]] && echo -e "${red}Fatal error:${plain}please run this script with root privilege\n" && exit 1

# check os
if [[ -f /etc/redhat-release ]]; then
    release="centos"
elif cat /etc/issue | grep -Eqi "debian"; then
    release="debian"
elif cat /etc/issue | grep -Eqi "ubuntu"; then
    release="ubuntu"
elif cat /etc/issue | grep -Eqi "centos|red hat|redhat"; then
    release="centos"
elif cat /proc/version | grep -Eqi "debian"; then
    release="debian"
elif cat /proc/version | grep -Eqi "ubuntu"; then
    release="ubuntu"
elif cat /proc/version | grep -Eqi "centos|red hat|redhat"; then
    release="centos"
else
    echo -e "${red}check system os failed,please contact with author!${plain}\n" && exit 1
fi

arch=$(arch)

if [[ $arch == "x86_64" || $arch == "x64" || $arch == "amd64" ]]; then
    arch="amd64"
elif [[ $arch == "aarch64" || $arch == "arm64" ]]; then
    arch="arm64"
else
    arch="amd64"
    echo -e "${red}fail to check system arch,will use default arch here: ${arch}${plain}"
fi

echo "架构: ${arch}"

if [ $(getconf WORD_BIT) != '32' ] && [ $(getconf LONG_BIT) != '64' ]; then
    echo "x-ui dosen't support 32bit(x86) system,please use 64 bit operating system(x86_64) instead,if there is something wrong,plz let me know"
    exit -1
fi

os_version=""

# os version
if [[ -f /etc/os-release ]]; then
    os_version=$(awk -F'[= ."]' '/VERSION_ID/{print $3}' /etc/os-release)
fi
if [[ -z "$os_version" && -f /etc/lsb-release ]]; then
    os_version=$(awk -F'[= ."]+' '/DISTRIB_RELEASE/{print $2}' /etc/lsb-release)
fi

if [[ x"${release}" == x"centos" ]]; then
    if [[ ${os_version} -le 6 ]]; then
        echo -e "${red}please use CentOS 7 or higher version${plain}\n" && exit 1
    fi
elif [[ x"${release}" == x"ubuntu" ]]; then
    if [[ ${os_version} -lt 16 ]]; then
        echo -e "${red}please use Ubuntu 16 or higher version${plain}\n" && exit 1
    fi
elif [[ x"${release}" == x"debian" ]]; then
    if [[ ${os_version} -lt 8 ]]; then
        echo -e "${red}please use Debian 8 or higher version${plain}\n" && exit 1
    fi
fi

install_base() {
    if [[ x"${release}" == x"centos" ]]; then
        yum install wget curl tar -y
    else
        apt install wget curl tar -y
    fi
}

#This function will be called when user installed x-ui out of sercurity
config_after_install() {
    echo -e "${yellow}Install/update finished need to modify panel settings out of security${plain}"
    read -p "are you continue,if you type n will skip this at this time[y/n]": config_confirm
    if [[ x"${config_confirm}" == x"y" || x"${config_confirm}" == x"Y" ]]; then
        read -p "please set up your username (enter for admin):" config_account
        config_account=${config_account:-admin}
        echo -e "${yellow}your username will be:${config_account}${plain}"
        read -p "please set up your password (enter for admin):" config_password
        config_password=${config_password:-admin}
        echo -e "${yellow}your password will be:${config_password}${plain}"
        read -p "please set up the panel port (enter for 8888):" config_port
        config_port=${config_port:-8888}
        echo -e "${yellow}your panel port is:${config_port}${plain}"
        echo -e "${yellow}initializing,wait some time here...${plain}"
        /usr/local/x-ui/x-ui setting -username ${config_account} -password ${config_password}
        echo -e "${yellow}account name and password set down!${plain}"
        /usr/local/x-ui/x-ui setting -port ${config_port}
        echo -e "${yellow}panel port set down!${plain}"
    else
        echo -e "${red}cancel...${plain}"
        if [[ ! -f "/etc/x-ui/x-ui.db" ]]; then
            local usernameTemp="${XUI_DEFAULT_USER:-admin}"
            local passwordTemp="${XUI_DEFAULT_PASS:-admin}"
            local portTemp="${XUI_DEFAULT_PORT:-8888}"
            /usr/local/x-ui/x-ui setting -username ${usernameTemp} -password ${passwordTemp}
            /usr/local/x-ui/x-ui setting -port ${portTemp}
            echo -e "this is a fresh installation,default login admin/admin on port 8888 (change it after login):"
            echo -e "###############################################"
            echo -e "${green}user name:${usernameTemp}${plain}"
            echo -e "${green}user password:${passwordTemp}${plain}"
            echo -e "${red}web port:${portTemp}${plain}"
            echo -e "###############################################"
            echo -e "${red}if you forgot your login info,you can type x-ui and then type 7 to check after installation${plain}"
        else
            echo -e "${red} this is your upgrade,will keep old settings,if you forgot your login info,you can type x-ui and then type 7 to check${plain}"
        fi
    fi
}

install_x-ui() {
    systemctl stop x-ui
    cd /usr/local/

    if [ $# == 0 ]; then
        last_version=$(gh_latest_tag)
        if [[ ! -n "$last_version" ]]; then
            echo -e "${red}fetch latest x-ui version failed(network blocked or API rate limited),please re-run with a version number, e.g.${plain}"
            echo -e "${yellow}bash <(curl -Ls https://raw.githubusercontent.com/wert1206/2/main/install_en.sh) 0.3.4.5${plain}"
            exit 1
        fi
        echo -e "get x-ui latest version succeed:${last_version},begin to install..."
        if ! gh_download "https://github.com/wert1206/2/releases/download/${last_version}/x-ui-linux-${arch}-english.tar.gz" "/usr/local/x-ui-linux-${arch}-english.tar.gz"; then
            echo -e "${red}download x-ui failed(tried direct and mirrors),please check your network{plain}"
            exit 1
        fi
    else
        last_version=$1
        echo -e "begin to install x-ui v$1 ..."
        if ! gh_download "https://github.com/wert1206/2/releases/download/${last_version}/x-ui-linux-${arch}-english.tar.gz" "/usr/local/x-ui-linux-${arch}-english.tar.gz"; then
            echo -e "${red}download x-ui v$1 failed,please check the version exists and network works${plain}"
            exit 1
        fi
    fi

    if [[ -e /usr/local/x-ui/ ]]; then
        rm /usr/local/x-ui/ -rf
    fi

    tar zxvf x-ui-linux-${arch}-english.tar.gz
    rm x-ui-linux-${arch}-english.tar.gz -f
    cd x-ui
    chmod +x x-ui bin/xray-linux-${arch}
    cp -f x-ui.service /etc/systemd/system/
    if ! gh_download "https://raw.githubusercontent.com/wert1206/2/main/x-ui_en.sh" /usr/bin/x-ui; then
        echo -e "${yellow}warning: download x-ui control script failed, please retry later${plain}"
    fi
    chmod +x /usr/local/x-ui/x-ui_en.sh
    chmod +x /usr/bin/x-ui
    config_after_install
    systemctl daemon-reload
    systemctl enable x-ui
    systemctl start x-ui
    echo -e "${green}x-ui v${last_version}${plain} install finished,it is working now..."
    echo -e ""
    echo -e "x-ui control menu usages: "
    echo -e "----------------------------------------------"
    echo -e "x-ui              - Enter     control menu"
    echo -e "x-ui start        - Start     x-ui "
    echo -e "x-ui stop         - Stop      x-ui "
    echo -e "x-ui restart      - Restart   x-ui "
    echo -e "x-ui status       - Show      x-ui status"
    echo -e "x-ui enable       - Enable    x-ui on system startup"
    echo -e "x-ui disable      - Disable   x-ui on system startup"
    echo -e "x-ui log          - Check     x-ui logs"
    echo -e "x-ui update       - Update    x-ui "
    echo -e "x-ui install      - Install   x-ui "
    echo -e "x-ui uninstall    - Uninstall x-ui "
    echo -e "x-ui geo          - Update    geo  data"
    echo -e "----------------------------------------------"
}

echo -e "${green}excuting...${plain}"
install_base
install_x-ui $1
