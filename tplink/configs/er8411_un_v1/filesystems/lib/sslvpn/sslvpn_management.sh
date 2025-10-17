#!/bin/sh

#该脚本负责启动dns查询脚本
#1) 负责启动和关闭常驻resident_domain.lua脚本，该脚本会定时查询一次dns
#2）负责启动once_domain.lua脚本，ipset被刷新时，会启动该脚本，如果之前once_domain.lua脚本
#   没有执行完，则kill掉之前的脚本，再重新启动一个。

resident_pid_file="/tmp/sslvpn_resident_domain.pid" #保存常驻脚本的pid
once_pid_file="/tmp/sslvpn_once_domain.pid"
kill_pid_file="/tmp/sslvpn_resident_kill.pid" #删除隧道脚本pid


sslvpn_resident_stop()
{   
#     #需要关闭的脚本的名字
#     local srcipt_name=$1
#     process=$(ps | grep $srcipt_name | grep -v $0 | grep -v grep | grep -v PPID | awk '{print $1}')
#     for i in $process;do
#         echo "kill $srcipt_name process [ $i ]" >> /dev/console
#         kill -9 $i
#     done
    kill_resident_pid
}

# kill 一直查询dns和删除过期隧道的常驻脚本
kill_resident_pid()
{
    if [ -f $resident_pid_file ];then
        res_pid=$(cat $resident_pid_file)
        for id in $res_pid;do
            kill -9 $id
        done
         rm $resident_pid_file
    fi
    if [ -f $kill_pid_file ];then
        res_pid2=$(cat $kill_pid_file)
        for id in $res_pid2;do
            kill -9 $id
        done
        rm $kill_pid_file
    fi
    
}

# kill 执行一次的查询dns脚本
kill_once_pid()
{
    if [ -f $once_pid_file ];then
        once_pid=$(cat $once_pid_file)
        for id in $once_pid;do
            kill -9 $id
        done
        rm $once_pid_file
    fi
}

sslvpn_resident_start()
{
    sslvpn_resident_stop
    lua /usr/lib/lua/openvpn/resident_domain.lua &
    lua /usr/lib/lua/openvpn/resident_check_tunnel.lua &
}

sslvpn_resident_reload()
{
    sslvpn_resident_stop
    sslvpn_resident_start
}

sslvpn_query_domain_once()
{
    kill_once_pid
    lua /usr/lib/lua/openvpn/once_domain.lua &
}

if [ $# == 0 ]
then
    echo "missing para"
    exit 1
fi

if [ $1 == "start" ]
then
    # echo "start sslvpn_resident"
    sslvpn_resident_start
elif [ $1 == "stop" ]; then
    # echo "stop sslvpn_resident"
    sslvpn_resident_stop
elif [ $1 == "reload" ]; then
    sslvpn_resident_reload
elif [ $1 == "query_dns" ]; then
    sslvpn_query_domain_once
else 
    sslvpn_resident_reload
fi

