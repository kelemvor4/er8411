#!/bin/sh
. /lib/functions.sh
. /lib/functions/service.sh
. /lib/openvpn/openvpn-common.sh
. /lib/zone/zone_api.sh
. /lib/functions/network.sh
. /lib/firewall/fw.sh

VPN_RULE_NUM=25
OPENVPN_FWMARK=0x20000
OPENVPN_FORWARD_TABLE=OPENVPN_FORWARD_MARK
OPENVPN_ROUTING_TABLE=OPENVPN_ROUTING_MARK

LOGGER_MODULE_SSLVPN=93
LOGGER_ID_SERVER_DOWN=16456

IFNAME=$1
SSL_VPN_POOL=SSL_VPN_IP_POOL
sslvpn_server_down_hook()
{
	wan=$(uci get ssl_vpn_config.sslvpn_server_config.service_if)
    port=$(uci get ssl_vpn_config.sslvpn_server_config.port)
	device=$(zone_get_wan_devices $wan)
	echo "$wan $device sslvpn down" > /dev/console
	fw del 4 f zone_wan_openvpn ACCEPT { "-i $device -p udp -m  udp --dport $port" }


	nums=$(iptables -w -nvL openvpn_forwarding_rule --line-numbers | grep "\b${IFNAME}\b" | cut -d ' ' -f 1)
	while [ -n "${nums}" ]; do
		for num in $nums;
		do
			iptables -w -D openvpn_forwarding_rule ${num}
			break; # just delete the first once.
		done
		nums=$(iptables -w -nvL openvpn_forwarding_rule --line-numbers | grep "\b${IFNAME}\b" | cut -d ' ' -f 1)
	done
	
	nums=$(iptables -w -t nat -nvL openvpn_prerouting_rule --line-numbers | grep "\b${IFNAME}\b" | cut -d ' ' -f 1)
	while [ -n "${nums}" ]; do
		for num in $nums;
		do
			iptables -w -t nat -D openvpn_prerouting_rule ${num}
			break; # just delete the first once.
		done
		nums=$(iptables -w -t nat -nvL openvpn_prerouting_rule --line-numbers | grep "\b${IFNAME}\b" | cut -d ' ' -f 1)
	done
	
	nbptc down ${IFNAME} "ovpn"

	tables="${OPENVPN_FORWARD_TABLE} ${OPENVPN_ROUTING_TABLE}"
	for tbl in $tables
	do
		nums=$(iptables -w -t mangle -nL ${tbl} --line-numbers | grep "\b${IFNAME}\b" | cut -d ' ' -f 1)
		while [ -n "${nums}" ]; do
			for num in $nums;
			do
				iptables -w -t mangle -D ${tbl} ${num}
				break; # just delete the first once.
			done
			nums=$(iptables -w -t mangle -nL ${tbl} --line-numbers | grep "\b${IFNAME}\b" | cut -d ' ' -f 1)
		done
	done


	nums=$(iptables -w -t nat -nvL openvpn_postrouting_rule --line-numbers | grep "\b${SSL_VPN_POOL}\b" | cut -d ' ' -f 1)
	while [ -n "${nums}" ]; do
		for num in $nums;
		do
			iptables -w -t nat -D openvpn_postrouting_rule ${num}
			break; # just delete the first once.
		done
		nums=$(iptables -w -t nat -nvL openvpn_postrouting_rule --line-numbers | grep "\b${SSL_VPN_POOL}\b" | cut -d ' ' -f 1)
	done
	vserver_ip=$(uci get ssl_vpn_config.sslvpn_server_config.ifconfig)
	ippool=$(uci get ssl_vpn_config.sslvpn_server_config.server)
	ip route del $ippool via  $vserver_ip dev tun_ssl_vpn table $VPN_RULE_NUM
	wanip=$(. /usr/lib/lua/openvpn/get_wan.sh; get_wan_ip $wan)
	logger_reg $LOGGER_MODULE_SSLVPN $LOGGER_ID_SERVER_DOWN	$wanip
}

sslvpn_server_down_hook
#服务器关闭后,再清理虚拟ip和用户在线数等资源
lua /lib/usergroup/usergroup_api.lua clear_resource