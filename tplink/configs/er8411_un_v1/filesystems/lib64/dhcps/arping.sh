#!/bin/sh
mac=$(vnete arping -c 1 -I $1 $2 | grep "reply" | awk -F '[' '{print $2}' | awk -F ']' '{print $1}' )
if [ -z "$mac" ]; then
        echo 0
        exit
fi
for i in $mac
do
        tmp1=`echo "$i" | tr '[A-Z]' [a-z] `
        tmp2=`echo "$3" | tr '[A-Z]' [a-z] `
        array=`echo $tmp1 | tr ':' ' ' `
        flag=0
        newmac=""
        for var in $array
        do
                str=$(printf "%02x\n" "0x"$var)
                if [ $flag -eq 0 ];then
                        newmac=$str
                else
                        newmac=$newmac:$str
                fi
                let flag=flag+1
        done
        if [ "$newmac" = "$tmp2" ];then
                echo 0
                exit
        fi
done
echo 1
exit
