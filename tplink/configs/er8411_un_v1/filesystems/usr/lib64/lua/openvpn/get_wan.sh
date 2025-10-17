
###
 # @Author: your name
 # @Date: 2021-01-21 16:20:14
 # @LastEditTime: 2021-11-04 17:56:41
 # @LastEditors: Please set LastEditors
 # @Description: In User Settings Edit
 # @FilePath: \openvpnc:\Users\lin\AppData\Local\Temp\scp20592\usr\lib\lua\openvpn\get_wan.sh
### 

. /lib/zone/zone_api.sh
. /lib/functions


get_wan_ip (){

    zone=$(zone_get_effect_main_wan_ifaces $1)
    [ -z "${zone}" ] && exit 1

    network_flush_cache
    network_get_ipaddr ipaddr ${zone}
    [ -z "${ipaddr}" ] && exit 1

    echo "${ipaddr%\n}" 
  
}

get_wan_device (){

    local wan_dev=$(zone_get_effect_devices $1)
    echo "$wan_dev"

}

get_lan_ip (){

    zone=$(zone_get_ifaces $1)
    [ -z "${zone}" ] && exit 1

#    network_flush_cache
#    network_get_ipaddr ipaddr ${1}
    config_load "vnetwork"
    config_get ipaddr "${zone}" "ipaddr"
    [ -z "${ipaddr}" ] && exit 1

    echo "${ipaddr}"
}

get_lan_netmask (){

    zone=$(zone_get_ifaces $1)
    [ -z "${zone}" ] && exit 1

#    network_flush_cache
#    network_get_netmask ipaddr ${1}
    config_load "vnetwork"
    config_get netmask "${zone}" "netmask"
    [ -z "${netmask}" ] && exit 1

    echo "$netmask" 
}

