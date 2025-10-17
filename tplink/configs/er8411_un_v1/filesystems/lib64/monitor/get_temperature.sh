#!/bin/sh

part1=$(uci get monitor.temp_cpu.part1)
part2=$(uci get monitor.temp_cpu.part2)
accuracy=$(uci get monitor.temp_cpu.accuracy)
number_max=$(uci get monitor.temp_cpu.number_max)

get_temperature(){
    local max=0
    local temp_max=0
    local avg=0
    local result=0
    local max_board=-128

    #zone0~zone6 for 8411
    for i in $(seq 0 +1 $(($number_max-1)))
    do
        result=$(cat "$part1$i$part2")
        if [ $? -ne 0 ]; then
            echo "Unknown" > /tmp/temperature_avg
            return 1
        fi
        avg=$(($avg+$result))
        temp_max=$(($result+0))
        if [ $temp_max -gt $max ]; then
            max=$temp_max
        fi
    done

    avg=$(($avg/$(($number_max*$accuracy))))
    max=$(($max/$accuracy))

    /lib/monitor/get_switch_temperature.sh
    temp_switch=$(cat /tmp/temperature_switch)
    temp_switch=$(($temp_switch-10))
    if [ $temp_switch -gt $max ]; then
    	max=$temp_switch
    fi

    temp_board1=$(ddm board1)
    # float to int
    temp_board1=${temp_board1%.*}
    if [ $temp_board1 -gt $max_board ]; then
        max_board=$temp_board1
    fi
	
    temp_board2=$(ddm board2)
    # float to int
    temp_board2=${temp_board2%.*}
    if [ $temp_board2 -gt $max_board ]; then
        max_board=$temp_board2
    fi
	
    echo $avg > /tmp/temperature_avg
    echo $max > /tmp/temperature_max
    echo $max_board > /tmp/temperature_board

    return 0
}

get_temperature
