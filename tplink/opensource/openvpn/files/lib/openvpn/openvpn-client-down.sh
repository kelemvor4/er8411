#!/bin/sh
. /lib/functions.sh
. /lib/functions/service.sh
. /lib/openvpn/openvpn-common.sh
. /lib/zone/zone_api.sh
. /lib/functions/network.sh
. /lib/firewall/fw.sh

#VPN相关策略路由条目都在table id为25的路由表中，其中内核arp.c中有相关修改，若是需要修改优先级，请同时修改arp.c的相关代码
VPN_RULE_NUM=25
OPENVPN_FWMARK=0x20000
OPENVPN_FORWARD_TABLE=OPENVPN_FORWARD_MARK
OPENVPN_ROUTING_TABLE=OPENVPN_ROUTING_MARK

IFNAME=$1
if [ ! -n "$7" ] ;then
        echo "no config file name"
        CONFIGFILENAME=${IFNAME}
else
        CONFIGFILENAME=$7
fi

openvpn_client_down_hook()
{
	local indexname=
	indexname=$(echo $CONFIGFILENAME | tr -cd "[0-9]")
	echo "openvpn_client_down $IFNAME $indexname" >  /dev/console
	
	# prevent the recurrence of the same interface
	uci set openvpn.client${indexname}.dev=""
	uci set openvpn.client${indexname}.uptime=""
	uci set openvpn.client${indexname}.vlocalip=""
	uci set openvpn.client${indexname}.vremoteip=""
	uci commit openvpn
	
	nums=$(iptables -w -nvL openvpn_forwarding_rule --line-numbers | grep "\b${IFNAME}\b" | cut -d ' ' -f 1)
	while [ -n "${nums}" ]; do
		for num in $nums;
		do
			iptables -w -D openvpn_forwarding_rule ${num}
			break; # just delete the first once.
		done
		nums=$(iptables -w -nvL openvpn_forwarding_rule --line-numbers | grep "\b${IFNAME}\b" | cut -d ' ' -f 1)
	done
	
	nums=$(iptables -w -t nat -nvL openvpn_postrouting_rule --line-numbers | grep "\b${IFNAME}\b" | cut -d ' ' -f 1)
	while [ -n "${nums}" ]; do
		for num in $nums;
		do
			iptables -w -t nat -D openvpn_postrouting_rule ${num}
			break; # just delete the first once.
		done
		nums=$(iptables -w -t nat -nvL openvpn_postrouting_rule --line-numbers | grep "\b${IFNAME}\b" | cut -d ' ' -f 1)
	done
	
	nbptc down ${IFNAME} "ovpn"

	tables="${OPENVPN_FORWARD_TABLE} ${OPENVPN_ROUTING_TABLE}"
	for tbl in $tables
	do
		nums=$(iptables -w -t mangle -nL ${tbl} --line-numbers | grep "\b${dev}\b" | cut -d ' ' -f 1)
		while [ -n "${nums}" ]; do
			for num in $nums;
			do
				iptables -w -t mangle -D ${tbl} ${num}
				break; # just delete the first once.
			done
			nums=$(iptables -w -t mangle -nL ${tbl} --line-numbers | grep "\b${dev}\b" | cut -d ' ' -f 1)
		done
	done

#	ip route del $remote_network via $route_vpn_gateway dev $dev table $VPN_RULE_NUM
}

openvpn_client_down_hook