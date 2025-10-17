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
VLOCALIP=$4

route_table_init()
{
	ret=`ip rule list | grep $VPN_RULE_NUM:`
	if [ -z "$ret" ]; then
		iptables -w -t mangle -F ${OPENVPN_FORWARD_TABLE}
		iptables -w -t mangle -F ${OPENVPN_ROUTING_TABLE}
		ip rule add pref $VPN_RULE_NUM fwmark ${OPENVPN_FWMARK}/${OPENVPN_FWMARK} table $VPN_RULE_NUM
	fi

	ret=`vnete ip rule list | grep $VPN_RULE_NUM:`
	if [ -z "$ret" ]; then
		vnete ip rule add pref $VPN_RULE_NUM table $VPN_RULE_NUM
	fi
}

openvpn_server_up_hook()
{
	local indexname=
    local proto=
    local port=
	local local_network=
	local ippool=
	local pool_network=
	local pool_prefix=
	#local wans=
	
	indexname=$(echo $IFNAME | tr -cd "[0-9]")
	echo "openvpn_server_up $IFNAME $indexname" >  /dev/console

	uci set openvpn.server${indexname}.vlocalip=${VLOCALIP}
	uci commit openvpn
	
	config_load 'openvpn'	
	config_get port "server$indexname" port
	config_get proto "server$indexname" proto
	config_get local_network "server$indexname" local_network
	config_get ippool "server$indexname" server
	
	#FORWORDING
	fw add 4 n openvpn_prerouting_rule ACCEPT { "-p $proto -m $proto --dport $port -m comment --comment $IFNAME" }	
    fw add 4 f openvpn_forwarding_rule ACCEPT { "-o $IFNAME -m conntrack --ctstate RELATED,ESTABLISHED" }
	for local in ${local_network} 
	do 
		fw add 4 f openvpn_forwarding_rule ACCEPT { "-i br-lan -o $IFNAME -s $local" }
		fw add 4 f openvpn_forwarding_rule ACCEPT { "-i $IFNAME -o br-lan -d $local" }
	done
	
	nbptc up ${IFNAME} "ovpn"

#	export > /dev/console
#	vnete sysctl -w /proc/sys/net/ipv4/conf/all/proxy_arp=1

	pool_network=$(ipcalc -n $ippool | cut -d '=' -f2)
	pool_prefix=$(ipcalc -p $ippool | cut -d '=' -f2)
	ippool=${pool_network}/${pool_prefix}
	for local in ${local_network} 
	do 
		iptables -w -t mangle -A ${OPENVPN_FORWARD_TABLE} -i ${IFNAME}  -s ${ippool} -m comment --comment "if=${IFNAME}" -j CONNMARK --or-mark ${OPENVPN_FWMARK}
		iptables -w -t mangle -A ${OPENVPN_FORWARD_TABLE} -i br-lan -s ${local} -d ${ippool} -m comment --comment "if=${IFNAME}" -j MARK --or-mark ${OPENVPN_FWMARK}
		iptables -w -t mangle -A ${OPENVPN_FORWARD_TABLE} -i br-lan -s ${local} -d ${ippool} -m comment --comment "if=${IFNAME}" -j CONNMARK --or-mark ${OPENVPN_FWMARK}
		iptables -w -t mangle -A ${OPENVPN_ROUTING_TABLE} -i "${IFNAME}" -s ${ippool} -m set --match-set $(zone_allwan_group) dst -m comment --comment "if=${IFNAME},vnet=${local}" -j CONNMARK --or-mark ${OPENVPN_FWMARK}
		iptables -w -t mangle -A ${OPENVPN_FORWARD_TABLE} -m set --match-set $(zone_allwan_group) src -m conntrack --ctdir REPLY -m connmark --mark ${OPENVPN_FWMARK}/${OPENVPN_FWMARK} -m comment --comment "if=${IFNAME},vnet=${local}" -j MARK --or-mark ${OPENVPN_FWMARK}
	done 
}

route_table_init
openvpn_server_up_hook
