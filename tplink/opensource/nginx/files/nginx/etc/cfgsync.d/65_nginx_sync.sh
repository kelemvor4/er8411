#!/bin/sh

	filelist=`ls ${1}www/luci-static/resources/authserver/`
	for file in $filelist
	do
	 ret=`diff ${1}www/luci-static/resources/authserver/${file} ${2}www/luci-static/resources/authserver/${file}`
		[ -n "${ret}" ] && {
		echo "copy ${1}www/luci-static/resources/authserver/${file}" > /dev/console
		cp -a ${1}www/luci-static/resources/authserver/${file} ${2}www/luci-static/resources/authserver/
		}
	done
	
	ret=`diff ${1}etc/nginx/nginx.conf ${2}etc/nginx/nginx.conf`
	[ -n "${ret}" ] && {
        echo "copy ${1}etc/nginx/nginx.conf" > /dev/console
		cp -a ${1}etc/nginx/nginx.conf ${2}etc/nginx/
	}




