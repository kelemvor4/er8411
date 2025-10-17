#!/bin/sh

#File       :00_start_sync
#param[1]-$1: Read-Only file-system root path like "/", Don't try to modify anything under it. Like "/etc/config/module_example" is just read-only in principle.
#param[1]-$1: Writeable file-system root path like "/tmp/userconfig/", You can check and modify the file/dir under it like "/tmp/userconfig/etc/config/module_example".

#Add your code below
#echo "$1 $2"

. /lib/functions/userconfig.sh

get_conffiles "/tmp/sync_conffiles.tmp"

#check whether the file or dir is exist in $2
for CONFFILES in `cat /tmp/sync_conffiles.tmp`
do
	user_root=$2
	user_root=${user_root%/*}
	if [ ! -e "${user_root}${CONFFILES}" ];then
		DIR=`dirname $CONFFILES`
		mkdir -p ${user_root}${DIR}
		cp -a ${CONFFILES} $user_root${CONFFILES}
	fi 
done

rm "/tmp/sync_conffiles.tmp"