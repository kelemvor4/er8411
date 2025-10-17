#!/bin/sh
#使用dnsq查询域名的dns，并将ip加入到对应的ipset中
#参数 $1域名，$2 ipset， $3 主dns，$4 备用dns

if [ $# -lt 3 ]
then
    echo "the number of para is not enough"
    exit 1
fi

url=$1
dest_ipset=$2
dns_arry="$3 $4"

echo $url
for dns in ${dns_arry};do
    local iparray=$( dnsq -t 500 -a $url -d ${dns} | awk '{print $0}')
    #查询域名成功
    if [ ! -z "$iparray" ];then
        # 查询到新的ip地址，清空之前查询到的ip地址
        ipset flush ${dest_ipset}
        for ip in ${iparray};do {
            ipset add ${dest_ipset} ${ip} &
        }
        done
        #成功退出
        exit 0
    fi
    #查询失败，继续使用下一个dns服务器进行查询
done

exit 1