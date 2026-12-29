#!/usr/bin/env bash
# sing-box 中文安全增强版 · 公开仓库安装入口 · GPLv3
# 全部逻辑放入函数，下载中断时不会逐行执行安装步骤。
sb_quick_main() (
    set -euo pipefail
    umask 077
    local url='https://raw.githubusercontent.com/8956747/sing-box-secure/main/sb-secure-v1.20-cn.1.tar.gz'
    local hash='fe56faca66373f9fc81e71bdc787a432ab9ece919d43e8caa40a8aae1427426d'
    local tmp tool
    case "${1-}" in
        -h|--help) echo '用法：bash quick.sh [--verify-only | --upgrade-script | --address 地址 | -v 版本号]'; return 0 ;;
        --verify-only) ;;
        *) if [[ $(uname -s) != Linux || $EUID != 0 ]]; then echo '请在 Linux VPS 上以 root 运行。仅检查安装包可加 --verify-only。' >&2; return 1; fi ;;
    esac
    for tool in curl tar sha256sum mktemp; do
        command -v "$tool" >/dev/null || { echo "缺少 $tool，请先通过系统软件源安装。" >&2; return 1; }
    done
    tmp=$(mktemp -d /tmp/sb-secure.XXXXXXXX)
    trap 'rm -rf -- "$tmp"' EXIT
    trap 'exit 130' INT TERM HUP
    cd "$tmp"
    echo '正在下载 sing-box 中文安全增强版 v1.20-cn.1'
    curl -q -fsSL --proto '=https' --proto-redir '=https' --tlsv1.2 --connect-timeout 15 --max-time 120 --retry 2 "$url" -o bundle.tar.gz
    printf '%s  bundle.tar.gz\n' "$hash" | sha256sum -c - || { echo '安装包摘要不匹配，已停止。' >&2; return 1; }
    tar -xzf bundle.tar.gz
    cd sb-secure
    sha256sum -c SHA256SUMS >/dev/null || { echo '文件校验未通过，已停止。' >&2; return 1; }
    echo '安装包和内部文件校验通过。'
    if [[ ${1-} == --verify-only ]]; then return 0; fi
    bash ./install.sh "$@"
)
sb_quick_main "$@"
