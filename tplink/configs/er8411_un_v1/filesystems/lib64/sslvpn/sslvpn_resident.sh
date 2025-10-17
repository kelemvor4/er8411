#!/bin/sh

# 如果所有url都查询成功时，每120秒查询一次
# 否则大概30秒查询一次

#间隔时间
gap_time=30

while [ 1 ];do
    #传入on参数，让被调用者返回查询url失败的次数
    #失败次数存储在/tmp/update_domain.file
    /lib/openvpn/update_domain.sh on &
    for i in 1 2 3 4
    do
        sleep $gap_time
        if [ -f /tmp/update_domain.file ];then
            fail_count=$(cat /tmp/update_domain.file)

            # url失败次数不为0
            if [ $fail_count ] && [ $fail_count != "0" ];then
                /lib/openvpn/update_domain.sh on &
                
                #最后一次循环时，防止连续两次调用update_domain.sh
                if [ $i == 4 ];then
                    sleep $gap_time
                fi
            fi
        fi
    done
    
done
