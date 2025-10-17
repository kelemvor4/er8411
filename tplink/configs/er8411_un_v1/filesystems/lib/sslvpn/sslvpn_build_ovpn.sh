#!/bin/sh
# Copyright(c) 2011-2022 Shenzhen TP-LINK Technologies Co.Ltd.
# file     build-ovpn-crt
# brief    build OpenVPN certificate for server/client
# author   Xie zhiyong
# version  1.0.0
# date     16Feb 


SECTIONNAME="sslvpn_server_config"


. /lib/functions.sh
. /lib/functions/network.sh
. /lib/zone/zone_api.sh
include /lib/network

. /etc/easy-rsa/vars
OPENVPN_DIR="/etc/sslvpn/keys"


. /lib/functions.sh

append_param()
{
	local cfg=$1
	local val=$2
	echo $val >> $cfg
}
: << !
client
dev tun
proto udp
remote 10.10.10.10 1194
resolv-retry infinite
nobind
persist-key
persist-tun
cipher AES-256-CBC
comp-lzo
verb 3
mute 20
auth-user-pass 
reneg-sec 0
!

client_config()
{

	local clnt_conf="$OPENVPN_DIR"/sslvpn_client.ovpn
	local dev="tun"
	local proto="udp"
	local port="1194"
	local cipher="AES-256-CBC"
	local persist_key=
	#local persist_tun=
	local auth_user_pass=""
	local wan=
	local wanif=
	local wanip=
	
	rm -rf $clnt_conf

	

	: > $clnt_conf
	append_param "$clnt_conf" "client"
	#if [[ ${dev} == tun* ]];then
	#	append_param "$clnt_conf" "dev tun"
	#else
	#	append_param "$clnt_conf" "dev tap"
	#fi
	append_param "$clnt_conf" "dev tun"
	append_param "$clnt_conf" "proto udp"
    config_load ssl_vpn_config
    #echo "000"
	config_get port "$SECTIONNAME" port
    #echo "111"
    config_get wan "$SECTIONNAME" service_if 

    #echo "222"
    #local effect_iface=$(zone_get_effect_main_wan_ifaces ${wan})
	#network_get_ipaddr wanip ${effect_iface}
	#echo "222"
	#if [ -n "$wanip" ]; then
		#append_param "$clnt_conf" "remote $wanip $port"
	#fi
	append_param "$clnt_conf" "remote $1 $port"
	append_param "$clnt_conf" "resolv-retry infinite"
	append_param "$clnt_conf" "nobind"
    append_param "$clnt_conf" "persist-key"
    append_param "$clnt_conf" "persist-tun"
    append_param "$clnt_conf" "cipher $cipher"
    append_param "$clnt_conf" "comp-lzo no"
	#append_param "$clnt_conf" "no-replay"
    append_param "$clnt_conf" "verb 3"
    append_param "$clnt_conf" "mute 20"
    append_param "$clnt_conf" "auth-user-pass"
	append_param "$clnt_conf" "reneg-sec 0"
	append_param "$clnt_conf" "explicit-exit-notify"
	
    echo "<ca>" >> $clnt_conf
	cat $OPENVPN_DIR/ca.crt >> $clnt_conf
	echo "</ca>" >> $clnt_conf
	
}

client_config $1

