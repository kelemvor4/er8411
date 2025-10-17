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

LOGGER_MODULE_SSLVPN=93
LOGGER_ID_SERVER_UP=16455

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
	vserver_ip=$(uci get ssl_vpn_config.sslvpn_server_config.ifconfig)
	ippool=$(uci get ssl_vpn_config.sslvpn_server_config.server)
	ip route add $ippool via  $vserver_ip dev tun_ssl_vpn table $VPN_RULE_NUM
}

sslvpn_server_up_hook()
{
	
	echo "sslvpn_server_up $IFNAME " >  /dev/console

    wan=$(uci get ssl_vpn_config.sslvpn_server_config.service_if)
	device=$(zone_get_wan_devices $wan)
    port=$(uci get ssl_vpn_config.sslvpn_server_config.port)
	echo "$wan $device" > /dev/console
	fw add 4 f zone_wan_openvpn ACCEPT { "-i $device -p udp -m udp --dport $port" }
	
	#FORWORDING
	fw add 4 n openvpn_prerouting_rule ACCEPT { "-p udp -m udp --dport $port -m comment --comment $IFNAME" }	
    fw add 4 f openvpn_forwarding_rule ACCEPT { "-o $IFNAME -m conntrack --ctstate RELATED,ESTABLISHED" }

	fw add 4 f openvpn_forwarding_rule ACCEPT { "-i br-lan -o $IFNAME " }
	fw add 4 f openvpn_forwarding_rule ACCEPT { "-i $IFNAME -o br-lan " }
	
	#netbios设置？？此处待测
	nbptc up ${IFNAME} "ovpn"

#	export > /dev/console
#	vnete sysctl -w /proc/sys/net/ipv4/conf/all/proxy_arp=1
	ippool=$(uci get ssl_vpn_config.sslvpn_server_config.server)
	#pool_network=$(ipcalc -n $ippool | cut -d '=' -f2)
	#pool_prefix=$(ipcalc -p $ippool | cut -d '=' -f2)
	
	iptables -w -t mangle -A ${OPENVPN_FORWARD_TABLE} -i ${IFNAME}  -s ${ippool} -m comment --comment "if=${IFNAME}" -j CONNMARK --or-mark ${OPENVPN_FWMARK}
	iptables -w -t mangle -A ${OPENVPN_FORWARD_TABLE} -i br-lan  -d ${ippool} -m comment --comment "if=${IFNAME}" -j MARK --or-mark ${OPENVPN_FWMARK}
	iptables -w -t mangle -A ${OPENVPN_FORWARD_TABLE} -i br-lan  -d ${ippool} -m comment --comment "if=${IFNAME}" -j CONNMARK --or-mark ${OPENVPN_FWMARK}
	iptables -w -t mangle -A ${OPENVPN_ROUTING_TABLE} -i "${IFNAME}" -s ${ippool} -m set --match-set $(zone_allwan_group) dst -m comment --comment "if=${IFNAME}" -j CONNMARK --or-mark ${OPENVPN_FWMARK}
	iptables -w -t mangle -A ${OPENVPN_FORWARD_TABLE} -m set --match-set $(zone_allwan_group) src -m conntrack --ctdir REPLY -m connmark --mark ${OPENVPN_FWMARK}/${OPENVPN_FWMARK} -m comment --comment "if=${IFNAME}" -j MARK --or-mark ${OPENVPN_FWMARK}

	#添加网络代理功能
	iptables -w -t nat -A openvpn_postrouting_rule  -m set --match-set SSL_VPN_IP_POOL src -o br-lan -j RETURN
	iptables -w -t nat -A openvpn_postrouting_rule  -m set --match-set SSL_VPN_IP_POOL src -j MASQUERADE
	wanip=$(. /usr/lib/lua/openvpn/get_wan.sh; get_wan_ip $wan)
	logger_reg $LOGGER_MODULE_SSLVPN $LOGGER_ID_SERVER_UP $wanip
}

route_table_init
sslvpn_server_up_hook