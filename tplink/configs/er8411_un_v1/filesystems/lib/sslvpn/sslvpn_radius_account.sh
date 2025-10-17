#!/bin/sh 
#用来实现radius计费，包括计费开始和计费结束
#history   arg 1.0.0, 31Dec21, Xie zhiyong, Create the file. 
USAGE(){
		echo "Uage: sslvpn_radius_account.sh <method> <User-Name> <Password> <config_name>"		
		
		echo "For example: "
		echo "	./sslvpn_radius_account.sh start admin tplink"
	}

if [ $1 == "start" ]
then
    radacct -f /etc/radiusclient-ng/$4.conf <<EOF
    User-Name=$2
    Password=$3
    Acct-Status-Type=1
EOF
fi

if [ $1 == "stop" ]
then
    radacct -f /etc/radiusclient-ng/$4.conf <<EOF
    User-Name=$2
    Password=$3
    Acct-Status-Type=2
EOF
fi