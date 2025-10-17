#!/bin/sh
#cd /etc/speed-test/
#touch /tmp/speedtest_locally
. /lib/zone/zone_api.sh

local zone_name="WAN$1"
local wan_name=$(/lib/zone/zone_api.sh && zone_get_effect_devices "$zone_name")

if [ -e /tmp/speedtest_locally ]; then
	rm /etc/config/speedtest.res
	ookla -I "$wan_name" -c /etc/config/speedtest.json -f legacy | grep -E 'latency:|download:|upload:' > /etc/config/speedtest.res
#	pid=$(ps | grep "ookla" | grep -v grep | awk '{print $1}')
#	cat /proc/$pid/status
else
	rm /etc/config/speedtest.res
	ookla -I "$wan_name" -c http://www.speedtest.net/api/embed/tplink/m5/config?threadnum=8 -f legacy | grep -E 'latency:|download:|upload:' > /etc/config/speedtest.res
fi

#cd - > /dev/null
