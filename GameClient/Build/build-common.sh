#!/usr/bin/env bash

build_client_release() {
    local service_url="${GAME_SERVICE_URL:-}"
    local lan_ip
    if [[ -z "$service_url" ]]; then
        if ! command -v node >/dev/null 2>&1; then
            printf '未找到 Node.js，跳过局域网地址检测。\n' >&2
        elif lan_ip="$(node "$build_dir/get-lan-ip.js")" && [[ -n "$lan_ip" ]]; then
            service_url="http://$lan_ip:9000/"
        fi
    fi

    if [[ -n "$service_url" ]]; then
        printf 'GameService 默认地址 %s\n' "$service_url"
        set -- "$@" "--dart-define=GAME_SERVICE_URL=$service_url"
    else
        printf 'GameService 使用客户端的平台默认地址。\n' >&2
    fi
    FLUTTER_STORAGE_BASE_URL="${FLUTTER_STORAGE_BASE_URL:-https://storage.flutter-io.cn}" \
        flutter build "$@"
}
