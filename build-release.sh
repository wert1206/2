#!/usr/bin/env bash
# build-release.sh — 本地构建 x-ui 发行包（与 .github/workflows/release.yml 产出一致）
#
#   ./build-release.sh                 # 构建当前架构(amd64)，版本取 config/version
#   ./build-release.sh 0.3.4.4         # 指定版本号
#   ./build-release.sh all 0.3.4.4     # amd64 + arm64 全构建（arm64 需 aarch64-linux-gnu-gcc）
#
# 产物：dist/x-ui-linux-{amd64,arm64}[-english].tar.gz + SHA256SUMS
# 上传：把 dist/ 里的文件拖到 GitHub Release 即可，安装脚本正是按这些文件名下载。
set -euo pipefail

cd "$(dirname "$0")"

TARGET="${1:-amd64}"
VERSION="${2:-$(cat config/version 2>/dev/null || echo 0.0.0)}"
if [[ "$TARGET" =~ ^0\. ]]; then
  VERSION="$TARGET"
  TARGET="amd64"
fi

mkdir -p dist
echo "版本: $VERSION"
printf '%s' "$VERSION" > config/version

build_one() {
  local arch="$1" cc="$2"
  echo "==> 编译 $arch"
  # 静态链接，兼容 CentOS 7 等老 glibc 系统
  CGO_ENABLED=1 GOOS=linux GOARCH="$arch" CC="$cc" \
    go build -trimpath -tags netgo \
    -ldflags '-linkmode external -extldflags "-static"' \
    -o "dist/x-ui-${arch}" main.go
}

package_one() {
  local arch="$1" script="$2" suffix="$3"
  rm -rf "dist/pkg" && mkdir -p "dist/pkg/x-ui/bin"
  cp "dist/x-ui-${arch}" "dist/pkg/x-ui/x-ui"
  chmod +x "dist/pkg/x-ui/x-ui"
  cp x-ui.service "dist/pkg/x-ui/"
  cp "$script" "dist/pkg/x-ui/"
  chmod +x "dist/pkg/x-ui/$script"
  if [ -d "dist/xray/${arch}" ]; then
    cp "dist/xray/${arch}/xray" "dist/pkg/x-ui/bin/xray-linux-${arch}"
    cp "dist/xray/${arch}/geoip.dat" "dist/xray/${arch}/geosite.dat" "dist/pkg/x-ui/bin/"
  else
    cp "bin/xray-linux-${arch}" "dist/pkg/x-ui/bin/"
    cp bin/geoip.dat bin/geosite.dat "dist/pkg/x-ui/bin/"
  fi
  tar -czf "dist/x-ui-linux-${arch}${suffix}.tar.gz" -C "dist/pkg" x-ui
  echo "    产出 x-ui-linux-${arch}${suffix}.tar.gz"
}

command -v go >/dev/null || { echo "缺少 go，请先安装 Go 1.18+"; exit 1; }

build_one amd64 gcc
[[ "$TARGET" = "all" || "$TARGET" = "arm64" ]] && build_one arm64 aarch64-linux-gnu-gcc

package_one amd64 x-ui.sh ""
package_one amd64 x-ui_en.sh "-english"
if [[ -f "dist/x-ui-arm64" ]]; then
  package_one arm64 x-ui.sh ""
  package_one arm64 x-ui_en.sh "-english"
fi

rm -rf "dist/pkg"
(cd dist && sha256sum x-ui-linux-*.tar.gz > SHA256SUMS)
echo "==> 完成，产物在 dist/："
cat dist/SHA256SUMS
