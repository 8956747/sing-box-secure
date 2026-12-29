#!/usr/bin/env bash
# 基于 233boy/sing-box v1.20，中文安全增强版，2026-12-30。GPLv3。
set -eo pipefail
umask 077
export PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
unset CDPATH
here=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)
mode=fresh; version=; address=
die() { echo "$*" >&2; exit 1; }
while (( $# )); do
    case $1 in
        --upgrade-script) mode=upgrade ;;
        --address) address=${2:?缺少地址}; shift ;;
        -v|--core-version) version=${2:?缺少版本号}; shift ;;
        -h|--help) echo '新装：bash install.sh [--address IP或域名] [-v 1.14.12]  |  更新本地脚本：bash install.sh --upgrade-script'; exit ;;
        *) die "未知选项 $1" ;;
    esac
    shift
done
[[ $EUID == 0 && $(uname -s) == Linux ]] || die '请在 Linux 服务器上以 root 运行。'
case $(uname -m) in
    x86_64|amd64) is_arch=amd64 ;;
    aarch64|arm64) is_arch=arm64 ;;
    *) die '支持 x86_64 和 arm64。' ;;
esac
is_core=sing-box
is_core_name=sing-box
is_core_dir=/etc/sing-box
is_core_bin=$is_core_dir/bin/sing-box
is_conf_dir=$is_core_dir/conf
is_config_json=$is_core_dir/config.json
is_sh_dir=$is_core_dir/sh
is_log_dir=/var/log/sing-box
is_sh_bin=/usr/local/bin/sing-box
is_systemd=
if [[ -d /run/systemd/system ]]; then is_systemd=1
elif ! command -v rc-service >/dev/null; then die '需要 systemd 或 OpenRC。'; fi
[[ -s $here/SHA256SUMS && -f $here/src/core.sh ]] || die '请完整解压安装包。'
for p in "$is_core_dir" "$is_log_dir" "$is_config_json" "$is_core_dir/backups" "$is_core_dir/address" "$is_core_dir/bin/tls.key"; do [[ ! -L $p ]] || die "拒绝符号链接 $p"; done
if [[ $mode == fresh ]]; then
    for p in "$is_core_dir" "$is_sh_bin" /usr/local/bin/sb /etc/init.d/sing-box /usr/bin/sing-box /etc/systemd/system/sing-box.service /lib/systemd/system/sing-box.service /usr/lib/systemd/system/sing-box.service; do
        [[ ! -e $p && ! -L $p ]] || die "已有 $p，未覆盖。原版 v1.20 请阅读迁移说明。"
    done
else
    [[ -z $version && -f $is_sh_dir/src/core.sh && -x $is_core_bin && -f $is_config_json && -d $is_conf_dir && ! -L $is_sh_dir && ! -L $is_conf_dir && ! -L $is_core_dir/bin ]] || die '仅支持原版 v1.20 或本增强版的标准目录。'
    grep -Eq '^is_sh_ver=v1\.20($|-cn)' "$is_sh_dir/sing-box.sh" || die '版本不匹配，请手动核对。'
    [[ $here != "$is_core_dir"/* ]] || die '请从 /etc/sing-box 以外的解压目录运行。'
    for p in /usr/local/bin/sb "$is_sh_bin"; do
        [[ -L $p && $(readlink -f "$p") == "$is_sh_dir/sing-box.sh" ]] || die "$p 不属于标准安装，已停止。"
    done
    echo '保留原有核心、服务和日志设置，仅更换管理脚本并收紧权限。'
    read -r -p '已经备份并确认继续？[y/N] ' yn
    [[ $yn == [yY] ]] || exit 0
fi
if [[ -z $address && $mode == upgrade && -s $is_core_dir/address ]]; then address=$(<"$is_core_dir/address"); fi
if [[ -z $address ]]; then read -r -p '服务器公网 IP 或域名（仅保存到本机，IPv6 无需方括号）> ' address; fi
[[ $address =~ ^[a-zA-Z0-9][a-zA-Z0-9.-]*$ || ( $address == *:*:* && $address =~ ^[a-fA-F0-9:]+$ ) ]] || die '地址格式不符。'
missing=0
for p in curl jq sha256sum openssl qrencode tar gzip flock install ip ss awk grep sed shuf base64 pgrep; do
    command -v "$p" >/dev/null || missing=1
done
if (( missing )); then
    echo '将从系统软件源安装依赖。'
    deps=(curl ca-certificates jq openssl qrencode tar gzip coreutils util-linux procps)
    if command -v apt-get >/dev/null; then
        apt-get update; apt-get install -y "${deps[@]}" iproute2
    elif command -v apk >/dev/null; then
        apk add "${deps[@]}" iproute2 gcompat util-linux-misc
    elif command -v dnf >/dev/null; then
        dnf install -y curl ca-certificates jq openssl qrencode tar gzip coreutils util-linux procps-ng iproute
    elif command -v yum >/dev/null; then
        yum install -y curl ca-certificates jq openssl qrencode tar gzip coreutils util-linux procps-ng iproute
    elif command -v zypper >/dev/null; then
        zypper --non-interactive install "${deps[@]}" iproute2
    else die '请按说明先安装依赖。'; fi
fi
for p in curl jq sha256sum openssl qrencode tar gzip flock install ss shuf base64 pgrep; do
    command -v "$p" >/dev/null || die "缺少依赖 $p"
done
(cd "$here"; sha256sum -c SHA256SUMS >/dev/null) || die '安装文件不完整或已改动。'
exec 9>/run/sb-secure.lock
flock -n 9 || die '有其他管理操作正在进行。'
source "$here/src/download.sh"
source "$here/src/systemd.sh"
if [[ $mode == fresh ]]; then
    # 网络或校验失败时不占用正式安装路径。
    prepared=$(mktemp -d /etc/.sb-prepare.XXXXXXXX)
    trap 'rm -rf -- "$prepared"' EXIT
    fetch_binary core "$prepared" "$version"
    mkdir -m 700 "$is_core_dir"
else
    chmod 700 "$is_core_dir"
fi
mkdir -p /usr/local/bin
staging=$(mktemp -d "$is_core_dir/.scripts.XXXXXXXX")
trap 'rm -rf -- "$staging"; if [[ $mode == fresh ]]; then rm -rf -- "$prepared"; fi' EXIT
mkdir "$staging/src"
for f in sing-box.sh install.sh README.md LICENSE SHA256SUMS src/{init,core,help,systemd,dns,download,import,log,caddy,bbr}.sh; do
    install -m 600 "$here/$f" "$staging/$f"
done
chmod 700 "$staging/sing-box.sh"
if [[ $mode == upgrade ]]; then
    mkdir -p "$is_core_dir/backups"
    saved=$(mktemp -d "$is_core_dir/backups/scripts-XXXXXXXX")
    cp -a "$is_config_json" "$is_conf_dir" "$is_core_dir/bin" "$saved/"
    mv "$is_sh_dir" "$saved/sh"
    if ! mv "$staging" "$is_sh_dir"; then mv "$saved/sh" "$is_sh_dir"; die '更新失败，已恢复旧脚本。'; fi
    printf '%s\n' "$address" >"$is_core_dir/.address.new"
    mv -f "$is_core_dir/.address.new" "$is_core_dir/address"
    chmod 700 "$is_conf_dir" "$is_core_dir/bin"
    find "$is_conf_dir" -type f -exec chmod 600 {} +
    chmod 600 "$is_config_json"
    if [[ -f $is_core_dir/bin/tls.key ]]; then chmod 600 "$is_core_dir/bin/tls.key"; fi
    echo "脚本更新完成，备份位于 $saved 。可执行 sb v 查看版本。"
    exit 0
fi
install -d -m 700 "$is_core_dir/bin" "$is_conf_dir" "$is_log_dir"
install -m 700 "$prepared/sing-box" "$is_core_bin"
if [[ -f $prepared/libcronet.so ]]; then install -m 600 "$prepared/libcronet.so" "$is_core_dir/bin/libcronet.so"; fi
mv "$staging" "$is_sh_dir"
printf '%s\n' "$address" >"$is_core_dir/address"
ln -s "$is_sh_dir/sing-box.sh" "$is_sh_bin"
ln -s "$is_sh_dir/sing-box.sh" /usr/local/bin/sb
install_service sing-box
# 释放安装锁，管理脚本会自行获取同一把锁。
flock -u 9
"$is_sh_bin" --initial-hy2
healthy sing-box || die '服务未正常运行，请用 sb check -c /etc/sing-box/config.json -C /etc/sing-box/conf 检查配置。'
echo '安装完成。运行 sb 进入菜单，sb qr 在本机生成二维码。'
