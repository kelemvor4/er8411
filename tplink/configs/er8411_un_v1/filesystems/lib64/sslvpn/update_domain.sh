#!/bin/sh

#1 用于ssl vpn中资源管理中tunnel_url资源，定时查询域名对应的ip地址
#2 将最新解析到的域名加入ipset之中,dns服务器在sslvpn基础设置中提供
#3 给该脚本传递参数时,查询dns失败会创建/tmp/update_domain.file
#  sslvpn_resident.sh定时查看/tmp/update_domain.file是否存在，决定启动时间
#4 如果没有设置dns服务器，不会频繁的查询

. /lib/functions.sh

#查询失败的url数量
COUNT_FIAL_URL=0

process_section()
{
    local cfg=$1
    config_get r_type "$cfg" type
    if [ $r_type ] && [ $r_type = "tunnel_url" ];then
        config_get r_url "$cfg" url
        config_get dest "$cfg" dest_ipgroup_name
        for dns in ${dns_arry};do
        {
            local iparray=$( dnsq -t 1000 -a $r_url -d ${dns} | awk '{print $0}')
            #查询域名成功
            if [ ! -z "$iparray" ];then
                # 查询到新的ip地址，清空之前查询到的ip地址
                ipset flush ${dest}
                for ip in ${iparray};do {
                    ipset add ${dest} ${ip} &
                }
                done
                return 0
            fi
            #查询失败，继续使用下一个dns服务器进行查询
        }
        # 主备dns都查询失败，才会执行这一步,失败次数加1
        COUNT_FIAL_URL=$(($COUNT_FIAL_URL+1))
        done
    fi
}

# 传递参数
arg_cmd=$1

config_load ssl_vpn_config
#获取主备dns
config_get first_dns sslvpn_server_config first_dns_server
config_get second_dns sslvpn_server_config second_dns_server
dns_arry="$first_dns $second_dns"

config_foreach process_section resource

# 我们保证了只有通过sslvpn_resident.sh调用该脚本才会传递参数
# 这里就不需要对文件上锁，因为只有一个update_domain.sh脚本会对文件进行写操作
if [ $arg_cmd ] && [ "$arg_cmd" == "on" ];then
    #url查询失败的数量
    echo "$COUNT_FIAL_URL" > /tmp/update_domain.file
fi
