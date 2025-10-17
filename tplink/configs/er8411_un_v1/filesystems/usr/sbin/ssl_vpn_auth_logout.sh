#!/bin/sh
. /lib/functions.sh
. /lib/firewall/fw.sh
. /lib/firewall/core_tpfirewall.sh
. /lib/zone/zone_api.sh

REMOTEIP=$1
LOCALDEVNET=$2
VPN_RULE_NUM=25

LOGGER_MODULE_SSLVPN=93
LOGGER_ID_CLIENT_LOGOUT=16453

del_proxy_arp_route()
{
    #ip route del $REMOTEIP via $LOCALDEVNET table $VPN_RULE_NUM
    vnete ip route del $REMOTEIP via 169.254.11.21 table $VPN_RULE_NUM
    #server_if=$(uci get ssl_vpn_config.sslvpn_server_config.ifconfig)
    #ip route del $REMOTEIP via $server_if  table $VPN_RULE_NUM
   
}

TIME_STAMP=`date "+%Y-%m-%d %T"`

###########################################################




auth_type=$(uci get ssl_vpn_config.sslvpn_server_config.auth_type)
if [ "$auth_type" == "radius" ];then
    login_user=$(uci get ssl_vpn_radius_user.${username}.login_user)
    login_user=$(($login_user-1))
    if [ "$login_user" == "0" ]; then
        group=$(uci get ssl_vpn_config.sslvpn_server_config.group)
        #auth_type=$(uci get ssl_vpn_config.sslvpn_server_config.group)
        
        main_server=$(uci get ssl_vpn_auth.group${group}.main_server)
        main_enable=$(uci get ssl_vpn_auth.radius_${main_server}.fault)
        if [ "$main_enable" == "0" ];then
            account_config="sslvpn_main"
        else
            account_config="sslvpn_backup"
        fi
        uci delete ssl_vpn_radius_user.${username}
        uci commit ssl_vpn_radius_user
        accounting=$(uci get ssl_vpn_auth.radius_${main_server}.accounting)
        if [ "$accounting" != "false" ];then
            ip_change=${ifconfig_pool_remote_ip//./-}
            radius_password=$(uci get ssl_vpn_radius_user.${ip_change}.password)
            /lib/sslvpn/sslvpn_radius_account.sh stop $username $radius_password ${account_config}

        fi
    else
        
        if [ "$login_user" == "0" ]; then
            uci delete ssl_vpn_radius_user.${username}
        else
            uci set ssl_vpn_radius_user.${username}.login_user=$login_user
        fi
        uci commit ssl_vpn_radius_user
  
    fi
    
    
else
    login_user=$(uci get usergroup.${username}.login_user)
    login_user=$(($login_user-1))
    uci set usergroup.${username}.login_user=$login_user
    uci commit usergroup
fi

lua /lib/usergroup/usergroup_api.lua delete $username $ifconfig_pool_remote_ip &


logger_reg $LOGGER_MODULE_SSLVPN $LOGGER_ID_CLIENT_LOGOUT $username $trusted_ip $REMOTEIP


del_proxy_arp_route
exit 0
