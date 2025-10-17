--[[    
**********************************************************************************
* Copyright (c) 2019-2021 TP-LINK Technologies CO.,LTD.
* All rights reserved.
*
* FILE NAME  :   usergroup_api.lua
* VERSION    :   1.0
* DESCRIPTION:   add client virtual ip to ipset
*
* AUTHOR     :   xiezhiyong 

**********************************************************************************
--]]
local ipg = require "luci.controller.admin.ipgroup"
local err = require("luci.tools.error")
local sys = require("luci.sys")
local uci = require("luci.model.uci")
local ctl = require "luci.model.controller"
local json = require("luci.json")
local ssl_vpn_client_api = require("luci.controller.admin.sslvpn_status")
local ssl_vpn_resource_api = require("luci.controller.admin.sslvpn_resource")
local ssl_vpn_server_global_api = require("luci.controller.admin.sslvpnserver_global") 
  
local userconfig   = require "luci.model.userconfig"
local user_secret = "/var/etc/openvpn-psw-file"
local posix = require "nixio.fs"
local uci_r = uci.cursor()
local acl_api = require "luci.controller.admin.access_ctl"
local resource_config = "ssl_vpn"
local dbg = require "luci.tools.debug"
local radius_value_file = "/tmp/user_radius.txt"
local radius_user="ssl_vpn_radius_user"

function vpn_to_internet()
    local resource_ipset ={}
    local full_mode=uci_r:get("ssl_vpn_config","sslvpn_server_config","vpn_redirect")
    if (full_mode=="on") then
        resource_ipset[#resource_ipset+1] = "SSL_VPN_ALL_SRC"
     
     end
    return resource_ipset
end
--根据用户名得到对应资源src ipset列表
function  getuser_resource(username,vip,op)

    local auth_type = uci_r:get("ssl_vpn_config","sslvpn_server_config","auth_type")
    local ret = {}
    local usergroupname
    local found=0
    local radius_val
    local password

    --uci_r:get("usergroup","user_"..username,username)
    if auth_type == "local" then
        --获得用户对应用户组
        usergroupname=uci_r:get("usergroup",username,"usergroup_id")
        if usergroupname == nil then
            dbg("usergroup name nil")
            local ret=vpn_to_internet()
            return ret,radius_val,password
        end
    else
        radius_val = true
        local radiusfile_cmd = "cat "..radius_value_file

        local file_output = io.popen(radiusfile_cmd)

        if op == "insert" then
            for line in file_output:lines() do
                radius_val,password = line:match(username.." ([a-zA-Z0-9_*]+)%s*(.*)$")
                if radius_val ~= nil then

                    uci_r:foreach("usergroup", "ssl_vpn_rule_group",
                        function(section)
                            
                            if section.radius_ext_val ~=nil then
                                
                                if tostring(section.radius_ext_val) == tostring(radius_val) then
                                    usergroupname = section["name"]
                                    found = 1
                                end
                            end
                        end
                    )
                    break
                end
        
            end
        else
            local ip_change =  string.gsub(vip,"%.","-")
            radius_val=uci_r:get(radius_user,ip_change,"radius_ext_val")
            password=uci_r:get(radius_user,ip_change,"password")
            if radius_val ~= nil then

                uci_r:foreach("usergroup", "ssl_vpn_rule_group",
                    function(section)
                        if section.radius_ext_val ~=nil then
                            if tostring(section.radius_ext_val) == tostring(radius_val) then
                                usergroupname = section["name"]
                                found = 1
                            end
                        end
                    end
                )
                
            end

        end
        
        if found == 0 then
            radius_val = "nil*"
            usergroupname=uci_r:get("ssl_vpn_config","sslvpn_server_config","user_group")
        end
        
        
    end
    --获得用户组对应资源组
  
    local groupname_front = "sslvpn_user_group"
    local resourcegroupname=uci_r:get("usergroup",groupname_front..usergroupname,"resource_group_list")
    if resourcegroupname == nil then
        dbg("resource group nil")
        local ret=vpn_to_internet()
        return ret,radius_val,password
    end
    local resource ={}
    local resource_ipset ={}

    --获得资源组对应资源
    if "string" == type(resourcegroupname ) then 
        resource[#resource+1] = uci_r:get(resource_config,resourcegroupname,"member_list")
   
        --dbg.dumptable(resource)
    elseif "table" == type(resourcegroupname ) then
        for key, value in ipairs(resourcegroupname) do      
            local member_list = uci_r:get_list(resource_config,value,"member_list")
            for k, v in ipairs(member_list) do   
                resource[#resource+1] = v
            end
            
        end 
       
    end
    if next(resource) == nil then
        dbg("resource nil")
        local ret=vpn_to_internet()
        return ret,radius_val,password
        
    end
    
 
    --资源是一个还是多个？
    if "string" == type(resource) then 
        resource_ipset[#resource_ipset+1]  = uci_r:get(resource_config,resource,"src_ipgroup_name")
    elseif "table" == type(resource) then
        for key, value in ipairs(resource) do      
            resource_ipset[#resource_ipset+1]  = uci_r:get(resource_config,value,"src_ipgroup_name")
            
        end 

        --dbg.dumptable(resource_ipset)
       
    end   
  
    --dbg.dumptable(resource_ipset)

    return resource_ipset,radius_val,password

end


local drop_ipset =  "SSL_VPN_IP_POOL"
local dns_ipset = "SSL_VPN_DNS_SRC"
--将用户虚拟ip插入对应资源列表中，包括dns资源，drop资源,用户本身资源等
function  insert_userip_to_ipset(name, ip)
    
    --先将ip插入drop组和dns组           ****FIXME:dns待做
    local insert_drop_ipset_cmd = string.format([[ipset add %s %s]], drop_ipset,ip)
    sys.fork_call(insert_drop_ipset_cmd)
    --插入对应的dns资源
    local insert_dns_ipset_cmd = string.format([[ipset add %s %s]], dns_ipset,ip)
    sys.fork_call(insert_dns_ipset_cmd)
    --再将ip插入对应的资源组
    local resource_src_ipset,radius_val,password = getuser_resource(name,ip,"insert")
    for key, value in ipairs(resource_src_ipset) do 
        local insert_resource_ipset_cmd = string.format([[ipset add %s %s]], value,ip)
        sys.fork_call(insert_resource_ipset_cmd)
    end
    local auth_type = uci_r:get("ssl_vpn_config","sslvpn_server_config","auth_type")
    if auth_type == "radius" then
        sys.fork_call("sed -i \"/"..name.." "..radius_val.."/d\" "..radius_value_file)
       
        --sys.fork_call("echo "..name.." "..ip.." "..radius_val.." >>"..radius_value_file)
        local ip_change =  string.gsub(ip,"%.","-")
        
        uci_r:section(radius_user,"vip",ip_change)
        uci_r:set(radius_user,ip_change,"vip",ip)
        uci_r:set(radius_user,ip_change,"username",name)
        uci_r:set(radius_user,ip_change,"password",password)
        uci_r:set(radius_user,ip_change,"radius_ext_val",radius_val)
        uci_r:commit(radius_user)
    end
end
function  delete_userip_from_ipset(name, ip)
    --先将ip插入drop组和dns组           ****FIXME:dns待做
    local insert_drop_ipset_cmd = string.format([[ipset del %s %s]], drop_ipset,ip)
    sys.fork_call(insert_drop_ipset_cmd)
    --删除对应dns资源
    local insert_dns_ipset_cmd = string.format([[ipset del %s %s]], dns_ipset,ip)
    sys.fork_call(insert_dns_ipset_cmd)
    --再将ip插入对应的资源组
    local resource_src_ipset,radius_val = getuser_resource(name,ip,"delete")
    for key, value in ipairs(resource_src_ipset) do 
        local insert_resource_ipset_cmd = string.format([[ipset del %s %s]], value,ip)
        sys.fork_call(insert_resource_ipset_cmd)
    end
    if radius_val then 
        local ip_change =  string.gsub(ip,"%.","-")
        uci_r:delete(radius_user,ip_change)
        uci_r:commit(radius_user)
    end
        
    
end
--用于用户错误登录时的处理
function lock_userip(name , ip)
    --
    local namelock=uci_r:get("ssl_vpn_config","sslvpn_server_config","username_lock_enable")
    
    local iplock=uci_r:get("ssl_vpn_config","sslvpn_server_config","ip_lock_enable")

    local username_expire_time=uci_r:get("ssl_vpn_config","sslvpn_server_config","username_expire_time")
    local ip_expire_time=uci_r:get("ssl_vpn_config","sslvpn_server_config","ip_expire_time")
    local username_error_time = 0
    local ip_error_time = 0
    local namelock_exist = uci_r:get("ssl_vpn_lock",name)
    local iptest = string.gsub(ip,"%.","-")
    local iplock_exist = uci_r:get("ssl_vpn_lock",iptest)
    if namelock == "on"  and namelock_exist == nil then
        username_error_time = uci_r:get("ssl_vpn_config","sslvpn_server_config","username_error_time")
        local wrong_time =uci_r:get("ssl_vpn_wrong_login",name,"wrong_time")
        if wrong_time ==nil then
            uci_r:set("ssl_vpn_wrong_login",name,"namelock")
            --dbg("wrong wrong wrong"..name)
            uci_r:set("ssl_vpn_wrong_login",name,"wrong_time","0")
            wrong_time =uci_r:get("ssl_vpn_wrong_login",name,"wrong_time")
        end
     
        wrong_time = wrong_time+1
 
        --此时锁定该用户
        if wrong_time >=tonumber(username_error_time) then
            ssl_vpn_client_api.lock_sslvpn_client("type_user",name, "---",username_expire_time ,"1")
            --删除该条目
            uci_r:delete("ssl_vpn_wrong_login",name)
            
        else
            uci_r:set("ssl_vpn_wrong_login",name,"wrong_time",wrong_time)
        end
    end
    dbg("iplock"..iplock)
    if iplock == "on"  and iplock_exist == nil then

        ip_error_time = uci_r:get("ssl_vpn_config","sslvpn_server_config","ip_error_time")

        local lock_ip_change =  string.gsub(ip,"%.","-")

        local wrong_time =uci_r:get("ssl_vpn_wrong_login",lock_ip_change,"wrong_time")
        if wrong_time ==nil then
            
            uci_r:set("ssl_vpn_wrong_login",lock_ip_change,"iplock")
            uci_r:set("ssl_vpn_wrong_login",lock_ip_change,"wrong_time","0")
            wrong_time =uci_r:get("ssl_vpn_wrong_login",lock_ip_change,"wrong_time")
        end
        wrong_time = wrong_time+1
        --此时锁定该用户
        if wrong_time >=tonumber(ip_error_time) then
            ssl_vpn_client_api.lock_sslvpn_client("type_ip","---", ip,ip_expire_time,"1")
            --删除该条目
            uci_r:delete("ssl_vpn_wrong_login",lock_ip_change)
        
        else

            uci_r:set("ssl_vpn_wrong_login",lock_ip_change,"wrong_time",wrong_time)
        end
 
    end
    uci_r:commit("ssl_vpn_wrong_login")
    

end
--此函数用来将usergroup 配置文件中的用户名和密码写入openvpn-psw-file
function update_psw()
    local user_file = io.open(user_secret ,"w+");
    uci_r:foreach("usergroup","user",
        function(section)
            user_file:write(section["username"].." "..section["password"].."\n")
            --dbg(section["username"])
        end
    )
	
	user_file:close()
end
--关闭server时调用,保证login user和virtual ip被释放
function clear_resource()
    
    uci_r:foreach("usergroup","user",
        function(section)
            uci_r:set("usergroup",section[".name"],"login_user","0")
        end
    )
    uci_r:commit("usergroup")
    local pool_name = uci_r:get("ssl_vpn_config","sslvpn_server_config","ippool")
    local show_vip_cmd = "ippool-control -i -n "..pool_name
    sys.fork_call(show_vip_cmd)
    local vip_list = "cat /tmp/ippoold.txt"
	local status_output = io.popen(vip_list)
    
    
    local free_vip_list={}
    for line in status_output:lines() do
        -- CLIENT_LIST,client,124.0.0.2:63572,10.8.0.6,7701,7893,Sat Dec 13 10:22:27 2014,1418494947,UNDEF
        
        local v_ip = line:match(".* (%d+%.%d+%.+%d+%.+%d+),.*openvpn")
       
        if v_ip ~= nil then
            local free_vip_cmd = "/usr/sbin/sslvpn_ippool free "..pool_name.." "..v_ip
            sys.fork_call(free_vip_cmd)
        end

    end
	uci_r:delete_all(radius_user,"radius_user",
        function (section)
			return true
        end
    )
    uci_r:delete_all(radius_user,"vip",
        function (section)
            return true
        end
    )
    uci_r:commit(radius_user)
    userconfig.cfg_modify()
	
	
end


--getuser_resource("addd")
local arg_method = arg[1] 
local username = arg[2] 
local virtual_ip =arg[3]
if arg_method == "add" then 
    insert_userip_to_ipset(username,virtual_ip)
end
if arg_method == "delete" then 
    delete_userip_from_ipset(username,virtual_ip)
end
if arg_method == "lock" then 
    lock_userip(username,virtual_ip)
end
if arg_method == "updatepswfile" then 
    update_psw()
end
if arg_method == "clear_resource" then 
    clear_resource()
end

