--[[    
**********************************************************************************
* Copyright (c) 2019-2021 TP-LINK Technologies CO.,LTD.
* All rights reserved.
*
* FILE NAME  :   update_lock_client.lua
* VERSION    :   1.0
* DESCRIPTION:   用来更新ssl_vpn_lock配置文件，当用户校验密码时/
*                或前端需要获取锁定列表时被调用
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
local usergroup_api = require("luci.controller.admin.usergroup")
local ssl_vpn_client_api = require("luci.controller.admin.sslvpn_status")
local ssl_vpn_resource_api = require("luci.controller.admin.sslvpn_resource")
local ssl_vpn_server_global_api = require("luci.controller.admin.sslvpnserver_global")  
local posix = require "nixio.fs"
local uci_r = uci.cursor()
local acl_api = require "luci.controller.admin.access_ctl"
local dbg = require "luci.tools.debug"

local uci_config = "ssl_vpn_lock"
local uci_r = uci.cursor()
--我需要遍历锁定uci文件，以此删除所有过期的配置
function update_lock_client()
    local now_time = os.time()
    --dbg("now_time"..now_time.."type"..type(now_time))
    uci_r:delete_all(uci_config, "locked_client",
        function(section)
            local locked_time = uci_r:get(uci_config, section[".name"], "lock_time")
            local expire_time = uci_r:get(uci_config, section[".name"], "expire_time")
            --dbg("lock_time"..(tonumber(locked_time) + tonumber(expire_time)))
            if tonumber(locked_time) + tonumber(expire_time) < now_time then
                --dbg("yes")
                return true
            
            else
                return false
			end
		end
    )
    uci_r:commit(uci_config)
end
update_lock_client()