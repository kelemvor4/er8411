#!/bin/sh
. /lib/functions.sh
. /lib/firewall/fw.sh
. /lib/firewall/core_tpfirewall.sh
. /lib/zone/zone_api.sh

ACTUALIP=$2
REMTOEIP=$3
LOCALDEVNET=$4
DEVNAME=$5
VPN_RULE_NUM=25

add_proxy_arp_route()
{
    echo "openvpn connect script" > /dev/console
    echo [LOCAL]$LOCALDEVNET $ACTUALIP [VIRTUAL]$REMTOEIP [TUN]$DEVNAME is connected > /dev/console
    #ip route add $REMTOEIP via $LOCALDEVNET dev $DEVNAME table $VPN_RULE_NUM
    vnete ip route add $REMTOEIP via 169.254.11.21 table $VPN_RULE_NUM
}

add_proxy_arp_route
