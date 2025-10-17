#!/bin/sh
###########################################################

. /lib/functions.sh
. /lib/firewall/fw.sh
. /lib/firewall/core_tpfirewall.sh
. /lib/zone/zone_api.sh

ACTUALIP=$2
REMTOEIP=$3
LOCALDEVNET=$4
DEVNAME=$5
VPN_RULE_NUM=25

LOGGER_MODULE_SSLVPN=93
LOGGER_ID_CLIENT_LOGIN=16452

LOG_FILE="/var/run/openvpn-password.log"
TIME_STAMP=`date "+%Y-%m-%d %T"`
add_proxy_arp_route()
{
    echo "sslvpn connect script" > /dev/console
    echo [LOCAL]$LOCALDEVNET $ACTUALIP [VIRTUAL]$REMTOEIP [TUN]$DEVNAME is connected > /dev/console
    #ip route add $REMTOEIP via $LOCALDEVNET dev $DEVNAME table $VPN_RULE_NUM
    vnete ip route add $REMTOEIP via 169.254.11.21 table $VPN_RULE_NUM
    #server_if=$(uci get ssl_vpn_config.sslvpn_server_config.ifconfig)
    #ip route add $REMTOEIP via $server_if dev $DEVNAME table $VPN_RULE_NUM
}



#当用户登录时，需要将用户的虚拟ip地址插入对应的ipset当中
#echo $username $ifconfig_pool_remote_ip  
lua /lib/usergroup/usergroup_api.lua add $username $ifconfig_pool_remote_ip 


auth_type=$(uci get ssl_vpn_config.sslvpn_server_config.auth_type)
if [ "$auth_type" == "radius" ];then
    login_user=$(uci get ssl_vpn_radius_user.${username}.login_user)

    if [ ! -n "$login_user" ]; then

        group=$(uci get ssl_vpn_config.sslvpn_server_config.group)
        #auth_type=$(uci get ssl_vpn_config.sslvpn_server_config.group)
        
        main_server=$(uci get ssl_vpn_auth.group${group}.main_server)
        main_enable=$(uci get ssl_vpn_auth.radius_${main_server}.fault)
        if [ "$main_enable" == "0" ];then
            account_config="sslvpn_main"
        else
            account_config="sslvpn_backup"
        fi
        uci set ssl_vpn_radius_user.${username}="radius_user"
        uci set ssl_vpn_radius_user.${username}.login_user="1"
        uci commit ssl_vpn_radius_user

        accounting=$(uci get ssl_vpn_auth.radius_${main_server}.accounting)
        if [ "$accounting" != "false" ];then
            ip_change=${ifconfig_pool_remote_ip//./-}
            radius_password=$(uci get ssl_vpn_radius_user.${ip_change}.password)           
            /lib/sslvpn/sslvpn_radius_account.sh start $username $radius_password ${account_config}
        fi
        
    else
    #TODO :QIDONGSHI QINGCHU
        login_user=$(($login_user+1))
        uci set ssl_vpn_radius_user.${username}.login_user=$login_user
        uci commit ssl_vpn_radius_user
    fi

    
else
    login_user=$(uci get usergroup.${username}.login_user)
    login_user=$(($login_user+1))
    uci set usergroup.${username}.login_user=$login_user
    uci commit usergroup
fi


#echo $login_user >> ${LOG_FILE}
logger_reg $LOGGER_MODULE_SSLVPN $LOGGER_ID_CLIENT_LOGIN $username $trusted_ip $REMTOEIP

add_proxy_arp_route
lock_ip=${trusted_ip//./-}
#echo "lock_ip:${lock_ip}" > /dev/console
uci delete ssl_vpn_wrong_login.${username}
uci delete ssl_vpn_wrong_login.${lock_ip}
uci commit ssl_vpn_wrong_login
exit 0
###########################################################

