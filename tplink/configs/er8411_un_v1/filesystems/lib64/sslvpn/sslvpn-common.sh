#!/bin/sh
###
 # @Author: liulinlin
 # @Date: 2021-02-01 10:13:47
 # @LastEditTime: 2021-10-25 11:03:47
 # @Description: script for openvpn instance
### 

. /lib/functions/network.sh
. /lib/zone/zone_api.sh
include /lib/network


section_enabled() {
	config_get_bool enable "$1" 'enable' 0
	[ $enable -gt 0 ]
}

### kill the upbond script before stop instance
stop_upbond_script()
{
	PID=`ps | grep upbond.sh | grep -v grep | awk '{print $1}'`
    if [ "$PID" != "" ];then
        kill $PID > /dev/null
        kill -9 $PID > /dev/null
    fi
}


start_instance() {
	echo "start SSL VPN instance" >>/dev/console
	local s="$1"
	local daemon_size=
	section_enabled "$s" || return 1

	[ ! -d "/var/run" ] && mkdir -p "/var/run"
	[ -f "/etc/openvpn/openvpn_$s.conf" ] && rm "/etc/openvpn/openvpn_$s.conf"
	[ ! -d "/tmp/ssl_vpn" ] && mkdir -p "/tmp/ssl_vpn"
	[ ! -d "/tmp/ssl_vpn/auth_error" ] && mkdir -p "/tmp/ssl_vpn/auth_error"
	[ -f "/tmp/ssl_vpn/daemon_size" ] && rm "/tmp/ssl_vpn/daemon_size"
	[ -f "/tmp/ssl_vpn/gateway" ] && rm "/tmp/ssl_vpn/gateway"
	[ -f "/tmp/ssl_vpn/virtual_ip" ] && rm "/tmp/ssl_vpn/virtual_ip"
	[ -f "/tmp/etc/openvpn-psw-file" ] && rm "/tmp/etc/openvpn-psw-file"

	touch /tmp/ssl_vpn/gateway
	touch /tmp/ssl_vpn/virtual_ip
	touch /tmp/etc/openvpn-psw-file
	
	lua /lib/usergroup/usergroup_api.lua clear_resource
	lua /usr/lib/lua/openvpn/convert.lua $1
#	config_load "profile"
#	config_get daemon_size "ssl_vpn" daemon_size "1"
	#daemon_size=$(uci -c /etc/profile.d/ get profile.ssl_vpn.daemon_size)
	if [ -z "$daemon_size" ]
	then
		daemon_size=1
	fi

	echo $daemon_size >> "/tmp/ssl_vpn/daemon_size"
	#这里在服务器启动时需要生成默认的资源条目，包括dns资源和drop资源
	lua /usr/lib/lua/openvpn/resource_config.lua create_start_resource
	#更新psw file
	lua /lib/usergroup/usergroup_api.lua updatepswfile  &
	for index in $( seq 1 1 $daemon_size )
	do
		local port=10000
		let 'port+=index-1'
		SERVICE_PID_FILE="/var/run/openvpn_$s-$index.pid"
		service_start /usr/sbin/openvpn --log "/tmp/ssl_vpn/openvpn_$s-$port.txt" \
										--writepid "$SERVICE_PID_FILE" \
										--config "/etc/openvpn/openvpn_$s.conf" \
										--management "127.0.0.1" "$port" \
										--up "/usr/sbin/ssl_vpn_up.sh" \
										--down "/usr/sbin/ssl_vpn_down.sh" \
										--management-log-cache "10"

	done
	# config_get wan "$1" 'service_if'
	# config_get port "$1" 'port'
	# config_get first_dns "$1" first_dns_server
	# config_get second_dns "$1" second_dns_server
	# if [ -z "$first_dns" ] && [ -z "$second_dns" ]
	# then
	# 	/lib/sslvpn_web/remake_sslvpn_gateway.sh "on" "$wan" "$port"
	# elif [ -z "$second_dns" ]
	# then
	# 	/lib/sslvpn_web/remake_sslvpn_gateway.sh "on" "$wan" "$port" "$first_dns"
	# else
	# 	/lib/sslvpn_web/remake_sslvpn_gateway.sh "on" "$wan" "$port" "$first_dns" "$second_dns"
	# fi

	#lua /usr/lib/lua/openvpn/bonding.lua "create" "SSL_VPN" &

}

stop_instance() {
	local s="$1"
	#stop_upbond_script
	[ ! -d "/tmp/ssl_vpn" ] && mkdir -p "/tmp/ssl_vpn"
	[ -f "/tmp/ssl_vpn/daemon_size" ] && rm "/tmp/ssl_vpn/daemon_size"
	[ -f "/tmp/ssl_vpn/gateway" ] && rm "/tmp/ssl_vpn/gateway"
	
	
	config_load "profile"
	config_get daemon_size "ssl_vpn" daemon_size "1"	
	for index in $( seq 1 1 $daemon_size )
	do
		SERVICE_PID_FILE="/var/run/openvpn_$s-$index.pid"
		service_stop /usr/sbin/openvpn
	done

	
}

reload_instance() {
	local s="$1"

	section_enabled "$s" || return 1
	config_load "profile"
	config_get daemon_size "ssl_vpn" daemon_size "1"	
	for index in $( seq 1 1 $daemon_size )
	do
		SERVICE_PID_FILE="/var/run/openvpn_$s-$index.pid"
		service_reload /usr/sbin/openvpn
	done
}
