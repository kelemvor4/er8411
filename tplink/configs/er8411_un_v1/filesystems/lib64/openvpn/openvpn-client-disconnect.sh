#!/bin/sh
. /lib/functions.sh
. /lib/firewall/fw.sh
. /lib/firewall/core_tpfirewall.sh
. /lib/zone/zone_api.sh

REMOTEIP=$1
LOCALDEVNET=$2
VPN_RULE_NUM=25

del_proxy_arp_route()
{
    #ip route del $REMOTEIP via $LOCALDEVNET table $VPN_RULE_NUM
    vnete ip route del $REMOTEIP via 169.254.11.21 table $VPN_RULE_NUM
}

echo "openvpn disconnect script" > /dev/console
echo [VIRTUAL]$REMOTEIP [LOCAL]$LOCALDEVNET > /dev/console
del_proxy_arp_route