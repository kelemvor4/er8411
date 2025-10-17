print_temperature(){
    while(true)
    do
        local result=0
        #zone0~zone6
        for i in $(seq 0 +1 6)
        do
            result=$(cat '/sys/class/thermal/thermal_zone'$i'/temp')
            if [ $? -ne 0 ]; then
                echo "zone$i:Unknown" > /dev/console
                return 1
            fi
            result=$(($result/1000))
            echo "zone$i:$result" > /dev/console
        done
        board=$(ddm board)
        board=${board%.*}
        echo "board:$board" > /dev/console
        switch=$(cat /tmp/temperature_switch)
        echo "switch:$switch" > /dev/console
        echo "----------------" > /dev/console
        sleep 5
    done
    return 0
}

print_temperature
