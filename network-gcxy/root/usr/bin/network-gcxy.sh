#!/bin/sh

export PATH="/usr/sbin:/usr/bin:/sbin:/bin"
. /lib/functions/network.sh

LOG_FILE=/var/log/network_gcxy.log
STATUS_FILE=/tmp/net_gcxy_status
ACTION_FILE=/tmp/net_gcxy_action
OP_LOCK=/var/lock/network-gcxy.lock
LOG_LOCK=/var/lock/network-gcxy-log.lock
MIN_INTERVAL=120
MAX_INTERVAL=240

mkdir -p /var/log /var/lock
umask 077

log() (
	flock -x 8 || exit 1
	printf '[%s] %s\n' "$(date '+%Y-%m-%d %H:%M:%S')" "$*" >> "$LOG_FILE"
	tail -n 100 "$LOG_FILE" > "$LOG_FILE.tmp" && mv "$LOG_FILE.tmp" "$LOG_FILE"
) 8>"$LOG_LOCK"

set_status() {
	printf '%s\n' "$1" > "$STATUS_FILE"
	printf '%s\n' "$2" > "$ACTION_FILE"
}

valid_phone() {
	case "$1" in
		''|*[!0-9]*) return 1 ;;
	esac
	[ "${#1}" -eq 11 ]
}

check_http() {
	curl -s -o /dev/null -w '%{http_code}' --connect-timeout 5 --max-time 8 http://www.baidu.com
}

do_auth() {
	local phone="$1" dev_name raw_mac mac userip redirect_url result

	if ! valid_phone "$phone"; then
		log "错误：请填写有效的 11 位认证手机号"
		return 1
	fi

	network_flush_cache
	network_get_physdev dev_name wan || network_get_device dev_name wan
	network_get_ipaddr userip wan
	if [ -z "$dev_name" ] || [ -z "$userip" ]; then
		log "错误：未获取到 WAN 接口或 IPv4 地址"
		return 1
	fi

	raw_mac=$(cat "/sys/class/net/$dev_name/address" 2>/dev/null)
	if [ -z "$raw_mac" ]; then
		log "错误：未获取到 WAN 接口 MAC 地址"
		return 1
	fi
	mac=$(printf '%s' "$raw_mac" | tr '[:lower:]' '[:upper:]' | tr ':' '-')
	log "获取 IP: $userip, MAC: $mac，开始认证..."
	redirect_url="http://36.189.241.20:9956/?userip=$userip&wlanacname=&nasip=117.191.7.53&usermac=$mac"

	if result=$(curl -s --connect-timeout 5 --max-time 15 --fail \
		'http://36.189.241.20:9956/web/connect' \
		-H 'Content-Type: application/x-www-form-urlencoded; charset=UTF-8' \
		-H 'User-Agent: Mozilla/5.0' \
		-H 'Referer: http://36.189.241.20:9956/web' \
		--data-urlencode "web-auth-user=g${phone}" \
		--data-urlencode 'web-auth-password=123123' \
		--data-urlencode 'remember-credentials=false' \
		--data-urlencode "redirect-url=$redirect_url"); then
		# Limit response size and keep a single log line.
		result=$(printf '%s' "$result" | head -c 512 | tr '\r\n' ' ')
		log "认证请求已提交：$result"
		return 0
	fi
	log "错误：认证请求失败"
	return 1
}

reconnect_wan() {
	log "正在重连 WAN 接口..."
	/sbin/ifdown wan || return 1
	sleep 2
	/sbin/ifup wan || return 1
	sleep 10
}

detect() {
	local code
	code=$(check_http)
	if [ "$code" = 200 ]; then
		set_status "正在监控中" "网络正常，待机中"
		log "网络连接正常 (HTTP 200)"
		return 0
	fi
	set_status "网络异常" "网络检测失败 (HTTP ${code:-000})"
	log "网络异常 (HTTP ${code:-000})"
	return 1
}

verify_auth() {
	sleep 5
	if detect; then
		set_status "网络正常" "认证成功，网络已恢复"
		log "认证后联网验证成功"
	else
		set_status "网络异常" "认证后仍无法上网"
		log "认证后联网验证失败"
		return 1
	fi
}

monitor_once() {
	local phone
	set_status "正在检测中" "正在发起网络检测"
	detect && return 0
	phone=$(uci -q get network-gcxy.main.phone)
	valid_phone "$phone" || {
		set_status "配置错误" "请填写有效认证手机号"
		return 1
	}
	set_status "异常：断网重连" "正在重连 WAN 并认证"
	reconnect_wan || log "WAN 重连失败，尝试获取当前接口信息"
	do_auth "$phone"
	verify_auth
}

run_operation() {
	case "$1" in
		monitor_once) monitor_once ;;
		force)
			set_status "正在认证" "用户发起强制认证"
			do_auth "$(uci -q get network-gcxy.main.phone)"
			verify_auth
			;;
		test)
			set_status "正在检测" "用户发起网络检测"
			detect
			;;
		reconnect)
			set_status "正在重连" "用户发起 WAN 重连"
			if reconnect_wan; then
				detect
			else
				set_status "网络异常" "WAN 重连失败"
				log "WAN 重连失败"
				return 1
			fi
			;;
	esac
}

# Every WAN-changing or detection operation shares one lock.
locked_operation() (
	flock -n 9 || return 2
	run_operation "$1"
) 9>"$OP_LOCK"

case "${1:-monitor}" in
	monitor)
		while [ "$(uci -q get network-gcxy.main.enabled)" = 1 ]; do
			locked_operation monitor_once
			operation_result=$?
			interval=$((MIN_INTERVAL + RANDOM % (MAX_INTERVAL - MIN_INTERVAL + 1)))
			[ "$operation_result" -eq 2 ] || printf '等待下次检测 (%s 秒)\n' "$interval" > "$ACTION_FILE"
			sleep "$interval"
		done
		;;
	run-locked)
		case "$2" in force|test|reconnect) run_operation "$2" ;; *) exit 1 ;; esac
		;;
	force|force_auth) locked_operation force ;;
	test|test_now) locked_operation test ;;
	reconnect) locked_operation reconnect ;;
	clear)
		(
			flock -x 8 || exit 1
			: > "$LOG_FILE"
		) 8>"$LOG_LOCK"
		;;
	*) exit 1 ;;
esac
