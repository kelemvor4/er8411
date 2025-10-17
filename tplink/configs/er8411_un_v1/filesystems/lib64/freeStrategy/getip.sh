#!/bin/sh
. /lib/net_share.sh

getip()
{
	for i in $(global_wan_effect_number_list);do
		ip=$(dnsq "WAN${i}" $1 | grep -o '\([\.0-9]*\)')
		if [ "$ip" != "0.0.0.0" ];then
			echo "$ip"
		fi
	done
}
