#!/usr/bin/env bash
# 中文安全增强版，2026-12-30，源自 233boy/sing-box v1.20，GPLv3。
is_sh_ver=v1.20-cn.1
umask 077
export PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
[[ $EUID == 0 ]] || { echo '请以 root 身份运行。' >&2; exit 1; }
exec 9>/run/sb-secure.lock || exit 1
flock -n 9 || { echo '已有管理操作正在运行。' >&2; exit 1; }
cd /etc/sing-box || exit 1
unset CDPATH ip host port uuid password is_change is_gen is_new_install is_dont_auto_exit
source /etc/sing-box/sh/src/init.sh || exit 1
if [[ $1 == --initial-hy2 ]]; then
    [[ ! -e $is_config_json && ! $(ls -A "$is_conf_dir") ]] || err '已有配置，取消初始化。'
    is_new_install=1
    add hy2
    wait
    [[ -s $is_config_json && -s $is_json_file ]] || exit 1
else
    if (( $# == 0 )); then set -- main; fi
    main "$@"
    result=$?
    wait
    exit "$result"
fi
