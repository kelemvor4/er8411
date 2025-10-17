#!/bin/sh

get_rps_status(){
    local result
	local status1
	local status2
	result=$(cat /tmp/rps_monitor/state)
	if [ $? -ne 0 ];then
		echo "Unknown"
		return 1
	fi
	if [ ${result:0:1} = "1" ];then
		if [ ${result:1:1} = "1" ];then
			status1="Supplying"
		else
			status1="Backup"
		fi
	else
		status1="Blank"
	fi
	if [ ${result:3:1} = "1" ];then
		if [ ${result:4:1} = "1" ];then
			status2="Supplying"
		else
			status2="Backup"
		fi
	else
		status2="Blank"
	fi
    echo "PWR1:($status1),PWR2:($status2)"
}

get_rps_status
