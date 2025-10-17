#!/bin/sh

. /lib/functions.sh

#delinfs=

openvpn_client_delete_rule() {
	local section=${1}
	config_get valx ${section} wan

	for element in $interfaces; do  
		[ "${element}" = "${valx}" ] && {
			/lib/openvpn/openvpn-instance.sh delclient ${section}
			uci delete openvpn.${section}
		}
	done
}

openvpn_server_delete_rule() {
	local section=${1}
	config_get valx ${section} wan

	for element in $interfaces; do  
		[ "${element}" = "${valx}" ] && {
			/lib/openvpn/openvpn-instance.sh delserver ${section}
			uci delete openvpn.${section}
		}
	done
}


case ${ACTION} in
	DELETE)
		[ -n "${interfaces}" ] && {   
		    interfaces=${interfaces//,/ } 
			
			config_load openvpn
			config_foreach openvpn_client_delete_rule client
			config_foreach openvpn_server_delete_rule server
			uci commit openvpn
			
#			/etc/init.d/zone restart
#			[ -n "${delifs}" ] && env -i ACTION=DELETE interfaces=${delifs} /sbin/hotplug-call vpnhook 
		}
	;;
	ADD)
	;;
	*)
	;;
esac