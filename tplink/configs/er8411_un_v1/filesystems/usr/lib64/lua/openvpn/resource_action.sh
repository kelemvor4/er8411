#!/bin/sh 
###
 # @Author: xiezhiyong
 # @Date: 2022-02-12 16:20:14
 # @LastEditors: Please set LastEditors
 # @Description: sslvpn resource acl rules action
 
### 
. /lib/functions.sh

add_resource() {                                        
    local cfg="$1"                                     
    local resource="$2"                                                                                       
    local interface   
	local src_ipgroup_name=$(uci_get ssl_vpn "$cfg"  src_ipgroup_name)
	local dst_ipgroup_name=$(uci_get ssl_vpn "$cfg"  dest_ipgroup_name)
    local resource_type=$(uci_get ssl_vpn "$cfg"  type)
	local service_name=$(uci_get ssl_vpn "$cfg" service_type)
	lua /usr/lib/lua/openvpn/resource_config.lua add_resource_acl $src_ipgroup_name $dst_ipgroup_name RETURN $service_name
	if [ "$dst_ipgroup_name" == "IPGROUP_LAN" || "$dst_ipgroup_name" == "IPGROUP_ANY" ]; then

		return 
	fi
	if [ "$resource_type" == "tunnel_ip" ];then
		local scope=$(uci_get ssl_vpn "$cfg"  scope)
		if [ "$scope" == "0.0.0.0/0" ];then
			ipset add $dst_ipgroup_name 0.0.0.0/1 2>/dev/null
			ipset add $dst_ipgroup_name 128.0.0.0/1 2>/dev/null
			
		else
			ipset add $dst_ipgroup_name $scope 2>/dev/null
		fi
	
	
	fi
   	#下面添加acl iptables
	#iptables -w -I sslvpn_resource_acl 1   -m set --match-set $src_ipgroup_name src,src -m set --match-set  $dst_ipgroup_name dst,dst -j  RETURN 2>/dev/null
                                       
}

action=$1


src_ipset=$2

#删除一条iptables
if [ "$action" == "delete" ];then
	#echo "sslvpn delete acl"
    nums=$(iptables -w -nvL sslvpn_resource_acl --line-numbers | grep "\b${src_ipset}\b" | cut -d ' ' -f 1)
    while [ -n "${nums}" ]; do
		for num in $nums;
		do
			iptables -w -D sslvpn_resource_acl  ${num}
			break; # just delete the first once.
		done
		nums=$(iptables -w -nvL sslvpn_resource_acl  --line-numbers | grep "\b${src_ipset}\b" | cut -d ' ' -f 1)
	done
fi
#添加所有资源的iptables
if [ "$action" == "add_all_resource" ];then
	iptables -F sslvpn_resource_acl 2>/dev/null
	#先添加drop资源和dns资源的规则、
	#echo "sslvpn add all resource"
	ipset create SSL_VPN_IP_POOL hash:net 2>/dev/null
	ipset create SSL_VPN_DNS_SRC hash:net 2>/dev/null
	ipset create SSL_VPN_DNS_DST hash:net 2>/dev/null
	ipset create SSL_VPN_DROP_ALL hash:net 2>/dev/null
	iptables -w -A sslvpn_resource_acl    -m set --match-set SSL_VPN_IP_POOL src,src -m set --match-set  SSL_VPN_DROP_ALL dst,dst -j  DROP 2>/dev/null
	#注意dns端口号
	iptables -w -I sslvpn_resource_acl 1  -p udp -m udp --sport 0:65535 --dport 53:53  -m set --match-set SSL_VPN_DNS_SRC src,src -m set --match-set  SSL_VPN_DNS_DST dst,dst -j  RETURN 2>/dev/null
	
	ipset add SSL_VPN_DROP_ALL 0.0.0.0/1 2>/dev/null
	ipset add SSL_VPN_DROP_ALL 128.0.0.0/1 2>/dev/null
	first_dns=$(uci get ssl_vpn_config.sslvpn_server_config.first_dns_server 2>/dev/null)
	second_dns=$(uci get ssl_vpn_config.sslvpn_server_config.second_dns_server 2>/dev/null)

	ipset add SSL_VPN_DNS_DST $first_dns 2>/dev/null
	ipset add SSL_VPN_DNS_DST $second_dns 2>/dev/null



	
	#再遍历sslvpn配置，生成资源对应acl
	config_load ssl_vpn
	config_foreach add_resource resource 
	config_foreach add_resource inner_resource 
fi

