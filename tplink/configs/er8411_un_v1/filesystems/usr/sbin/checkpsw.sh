#!/bin/sh
###########################################################
# checkpsw.sh (C) 2004 Mathias Sundman <mathias@openvpn.se>
#
# This script will authenticate OpenVPN users against
# a plain text file. The passfile should simply contain
# one row per user with the username first followed by
# one or more space(s) or tab(s) and then the password.

PASSFILE="/var/etc/openvpn-psw-file"
LOG_FILE="/var/run/openvpn-password.log"
#LOG_FILE="/dev/null"
TIME_STAMP=`date "+%Y-%m-%d %T"`

RADIUS_CHECK="/lib/sslvpn/sslvpn_radius_query.sh "
RADIUS_CLASS=""
LOGGER_MODULE_SSLVPN=93
LOGGER_ID_USER_MAX=16459

RADIUS_VALUE_FILE="/tmp/user_radius.txt"


###########################################################
do_radius_auth()
{
  server=$1
  radius_username=$2
  radius_password=$3
  server_type=$4
  main_auth_type=$(uci get ssl_vpn_auth.radius_${server}.radius_auth_type)
  if [ "$main_auth_type" == "pap" ]
	then 
		  radius_query_cmd="Password=${radius_password} NAS-Identifier=TP-LINK_7520_NAS"
	elif [ "$main_auth_type" == "chap" ]
	then 
		  radius_query_cmd="CHAP-Password=${radius_password} Framed-Protocol=1 Service-Type=2 NAS-Identifier=TP-LINK_7520_NAS"
	fi 
    nas_ip=$(uci get ssl_vpn_auth.radius_${server}.nas_ip)
    if [  -n "$nas_ip" ]; then
      echo "nas ip $nas_ip " >> ${LOG_FILE}
      radius_query_cmd="$radius_query_cmd NAS-IP-Address=${nas_ip}"
    fi
    echo "radiusclient -f /etc/radiusclient-ng/sslvpn_${server_type}.conf User-Name=${radius_username}  ${radius_query_cmd} " >> ${LOG_FILE}
    results=`radiusclient -f /etc/radiusclient-ng/sslvpn_${server_type}.conf User-Name=${radius_username}  ${radius_query_cmd}`
	main_ret=$?
	RADIUS_CLASS=`echo "$results" | grep Class | awk -F "= " '{print $2}'`

  echo "radius class value  $RADIUS_CLASS " >> ${LOG_FILE}
  if [ ! -n "$RADIUS_CLASS" ]; then

      RADIUS_CLASS="nil*"

  fi
    #echo "main_ret $main_ret"  >> ${LOG_FILE}
    if [ $main_ret -eq 1 ] 
	  then 
      #1 TIMEOUT
      return 1
      #2 RADIUS PASS
    elif [ $main_ret -eq 0 ] 
    then
      return 0  
    else
      #RADIUS FAIL
      return 2
    fi
  
}

CORRECT_PASSWORD=`awk '!/^;/&&!/^#/&&$1=="'${username}'"{print $2;exit}' ${PASSFILE}`
auth_type=$(uci get ssl_vpn_config.sslvpn_server_config.auth_type)
if [ "${CORRECT_PASSWORD}" = "" ] && [ "$auth_type" != "radius" ]; then
  echo "${TIME_STAMP}: User does not exist: username=\"${username}\", password=\"${password}\"." >> ${LOG_FILE}
  exit 1
fi
if [ "${password}" = "${CORRECT_PASSWORD}" ] || [ "$auth_type" == "radius" ]; then
  #首先调用锁定模块更新脚本，更新被锁定帐户，清理过期锁定信息
  lua /lib/usergroup/update_lock_client.lua 
  #密码认证正确，下面需要查看用户是否在ssl_vpn_lock配置文件中被锁定，若被锁定则返回1
  #若无则继续校验
  #校验用户名锁定
  ret=$(uci get ssl_vpn_lock.${username})
  if [  -n "$ret" ]; then
    echo "${TIME_STAMP}: username locked authentication: username=\"${username}\"." >> ${LOG_FILE}
    exit 1
  fi
  #校验ip类型锁定
  #此处需要将ip串中的.换为-
  lock_ip=${untrusted_ip//./-}
  ret2=$(uci get ssl_vpn_lock.${lock_ip})
  if [  -n "$ret2" ]; then
    echo "${TIME_STAMP}: ip locked authentication: ip=\"${untrusted_ip}\"." >> ${LOG_FILE}
    exit 1
  fi
  
 
  #校验用户到期时间，并校验用户是否enable,并校验同时登陆用户数
  #当配置radius条目时，额外进行radius认证
  enable=$(uci get usergroup.${username}.enable)
  if [ "${enable}" == "off" ];then
    echo "user not enable" >> ${LOG_FILE}
    exit 1
  fi

  expire_time=$(uci get usergroup.${username}.expire_time)
  echo "expire_time$expire_time" >> ${LOG_FILE}
  exp_time=$(echo $expire_time |awk -F '/' '{printf("%s-%s-%s",$3,$1,$2)}')
  echo "exp_time$exp_time" >> ${LOG_FILE}
  exp_date=$(date -d "$exp_time" +%s)
  echo "exp_date$exp_date" >> ${LOG_FILE}
  current=`date "+%Y-%m-%d"`
  timeStamp=`date -d "$current" +%s`

  #echo $timeStamp
  if [ $exp_date -lt $timeStamp ]
  then
      echo "expire_time error $exp_date  $timeStamp " >> ${LOG_FILE}
      exit 1
  fi

  allow_user=$(uci get usergroup.${username}.allow_user)
  login_user=$(uci get usergroup.${username}.login_user)
  let login_user+=1 
  #echo "login user too much ${login_user}"
  if [ $allow_user -lt $login_user ];then
    logger_reg $LOGGER_MODULE_SSLVPN $LOGGER_ID_USER_MAX ${username}
    echo "login user too much ${login_user}  ......  ${allow_user}....${expire_time}" >> ${LOG_FILE}
    exit 1
  fi
 
  auth_type=$(uci get ssl_vpn_config.sslvpn_server_config.auth_type)
  if [ "$auth_type" == "local" ]
  then
    #认证成功！此处还需要生成ccd路由，用于推送给客户端相应资源条目
    lua /usr/lib/lua/openvpn/get_resource.lua ${username} ${RADIUS_CLASS} ${auth_type}
    echo "${TIME_STAMP}: Successful authentication: username=\"${username}\"." >> ${LOG_FILE}
    exit 0
  fi
  if [ "$auth_type" == "radius" ]
  then
    #用来标识是否向main发送过报文
    main_auth_flag="0"
    #此处额外进行radius认证
    group=$(uci get ssl_vpn_config.sslvpn_server_config.group)
    #auth_type=$(uci get ssl_vpn_config.sslvpn_server_config.group)
    main_server=$(uci get ssl_vpn_auth.group${group}.main_server)
    backup_server=$(uci get ssl_vpn_auth.group${group}.backup_server)

    main_enable=$(uci get ssl_vpn_auth.radius_${main_server}.fault)
    backup_enable=$(uci get ssl_vpn_auth.radius_${backup_server}.fault)
    echo "main_enable" >> ${LOG_FILE}
    echo $main_enable>> ${LOG_FILE}
    #重新获取秒级时间戳
    current=`date "+%Y-%m-%d %H:%M:%S"`
    timeStamp=`date -d "$current" +%s`
    echo "current:$current">> ${LOG_FILE}
    echo "timestamp:$timeStamp">> ${LOG_FILE}
    if [ "$main_enable" == "1" ]
    then
      main_fault_time=$(uci get ssl_vpn_auth.radius_${main_server}.fault_time)
      main_recovery_time=$(uci get ssl_vpn_auth.group${group}.recovery_time)
      #recover time 是以分钟为单位的，需要换成秒数
      let "main_recovery_time=main_fault_time+main_recovery_time*60"
      echo "recovertime $main_recovery_time fault_time:$main_fault_time    nowtime: $timeStamp " >> ${LOG_FILE}
      #若回复时间已经小于当前时间，回复服务器状态，重试
      if [ $main_recovery_time -lt $timeStamp ]
      then
        $main_enable="0"
        uci set ssl_vpn_auth.radius_${main_server}.fault=0
        uci commit ssl_vpn_auth
        echo "main server recover$main_recovery_time   $timeStamp " >> ${LOG_FILE}
      fi
    fi
  
    #0表示该服务器正常，1则有故障
    if [ "$main_enable" == "0" ] ||  [ ! -n "$backup_server" ] || [ "$backup_enable" == "1" ] 
    then
      main_auth_flag="1"
      do_radius_auth ${main_server} ${username} ${password} "main"
      main_ret=$?
      echo "doauthret2 $main_ret" >> ${LOG_FILE}
      #检测返回值若返回值为0，则说明radius认证通过
      if [ $main_ret -eq 0 ] 
	    then 
        echo "get_resource  ${username} ${RADIUS_CLASS} ${auth_type}" >> ${LOG_FILE}
         #认证成功！此处还需要生成ccd路由，用于推送给客户端相应资源条目
        lua /usr/lib/lua/openvpn/get_resource.lua ${username} ${RADIUS_CLASS} ${auth_type}

        uci set ssl_vpn_auth.radius_${main_server}.fault=0
        uci commit ssl_vpn_auth
        echo "${username} ${RADIUS_CLASS} ${password}" >> ${RADIUS_VALUE_FILE}
  
        echo "${TIME_STAMP}: Successful authentication: username=\"${username}\"." >> ${LOG_FILE}
        exit 0
      #2说明radius认证错误
      elif [ $main_ret -eq 2 ] 
      then
        uci set ssl_vpn_auth.radius_${main_server}.fault=0
        uci commit ssl_vpn_auth
        lua /lib/usergroup/usergroup_api.lua lock $username $untrusted_ip &
        echo "${TIME_STAMP}: Failed radius authentication: username=\"${username}\"." >> ${LOG_FILE}
        exit 1
      #其他返回值则说明服务器故障，没有收到回复的报文，需要查看备用服务器
      else
        uci set ssl_vpn_auth.radius_${main_server}.fault=1
        uci set ssl_vpn_auth.radius_${main_server}.fault_time=${timeStamp}
        uci commit ssl_vpn_auth
        echo "${TIME_STAMP}: Main radius server fault"  >> ${LOG_FILE}
      fi
    fi
  
    #到这里说明需要使用备用服务器进行认证
    #若存在备用服务器
    if [ ! -n "$backup_server" ];then
          echo "no backup server" >> ${LOG_FILE}
          exit 1
    else
      do_radius_auth ${backup_server} ${username} ${password}  "backup"
      backup_ret=$?
      #检测返回值若返回值为0，则说明radius认证通过
      if [ $backup_ret -eq 0 ] 
	    then 
        #认证成功！此处还需要生成ccd路由，用于推送给客户端相应资源条目
        lua /usr/lib/lua/openvpn/get_resource.lua ${username} ${RADIUS_CLASS} ${auth_type}
        uci set ssl_vpn_auth.radius_${backup_server}.fault=0
        uci commit ssl_vpn_auth
        echo "${TIME_STAMP}: Successful authentication: username=\"${username}\"." >> ${LOG_FILE}
        exit 0
      #2说明radius认证错误
      elif [ $backup_ret -eq 2 ] 
      then
        uci set ssl_vpn_auth.radius_${backup_server}.fault=0
        uci commit ssl_vpn_auth
        lua /lib/usergroup/usergroup_api.lua lock $username $untrusted_ip &
        echo "${TIME_STAMP}: Failed radius authentication: username=\"${username}\"." >> ${LOG_FILE}
        exit 1
      else
        uci set ssl_vpn_auth.radius_${backup_server}.fault=1
        uci set ssl_vpn_auth.radius_${backup_server}.fault_time=${timeStamp}
        uci commit ssl_vpn_auth
        echo "${TIME_STAMP}:backup radius server fault." >> ${LOG_FILE}
        if [ "$main_auth_flag" == "1" ];then
          exit 1
        else
          #备用服务器失效，仍需要向主服务器发送认证
          main_auth_flag="1"
          do_radius_auth ${main_server} ${username} ${password} "main"
          main_ret=$?
          echo "doauthret2 $main_ret" >> ${LOG_FILE}
          #检测返回值若返回值为0，则说明radius认证通过
          if [ $main_ret -eq 0 ] 
          then 
            lua /usr/lib/lua/openvpn/get_resource.lua ${username} ${RADIUS_CLASS} ${auth_type}
            uci set ssl_vpn_auth.radius_${main_server}.fault=0
            uci commit ssl_vpn_auth
            echo "${TIME_STAMP}: Successful authentication: username=\"${username}\"." >> ${LOG_FILE}
            exit 0
          #2说明radius认证错误
          elif [ $main_ret -eq 2 ] 
          then
            uci set ssl_vpn_auth.radius_${main_server}.fault=0
            uci commit ssl_vpn_auth
            echo "${TIME_STAMP}: Failed radius authentication: username=\"${username}\"." >> ${LOG_FILE}
            lua /lib/usergroup/usergroup_api.lua lock $username $untrusted_ip &
            exit 1
          #其他返回值则说明服务器故障，没有收到回复的报文，需要查看备用服务器
          else
            uci set ssl_vpn_auth.radius_${main_server}.fault=1
            uci set ssl_vpn_auth.radius_${main_server}.fault_time=${timeStamp}
            uci commit ssl_vpn_auth
            exit 1
            echo "${TIME_STAMP}: Main radius server fault"  >> ${LOG_FILE}
          fi
        fi
      fi
    
      
    fi

  fi  
  #认证成功！此处还需要生成ccd路由，用于推送给客户端相应资源条目
  lua /usr/lib/lua/openvpn/get_resource.lua ${username} ${RADIUS_CLASS} ${auth_type}
  
  echo "${TIME_STAMP}: Successful authentication: username=\"${username}\"." >> ${LOG_FILE}
  exit 0

fi


#TODO:到这里说明用户输入的密码错误，需要检查错误登录次数，决定是否锁定该用户 TODO
lua /lib/usergroup/usergroup_api.lua lock $username $untrusted_ip &
echo "${TIME_STAMP}: Incorrect password: username=\"${username}\", password=\"${password}\"." >> ${LOG_FILE}
exit 1
