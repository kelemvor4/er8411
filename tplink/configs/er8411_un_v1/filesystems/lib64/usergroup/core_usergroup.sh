#!/bin/sh /etc/rc.common
# Copyright(c) 2011-2015 Shenzhen TP-LINK Technologies Co.Ltd.
# file     ipgroup core.sh
# brief    
# author   Chen chen
# version  1.0.0
# date     11June15
# histry   arg 1.0.0, 08June15, Chen chen, Create the file.

. /lib/zone/zone_api.sh
. /lib/functions/network.sh

usergroup_load()
{
	{
		flock -w 30 165
		lua /usr/lib/lua/usergroup/usergroup_cfg_init.lua
		lua /usr/lib/lua/usergroup/usergroup_reload.lua $1
	} 165<>/tmp/usergroup_lock
}


