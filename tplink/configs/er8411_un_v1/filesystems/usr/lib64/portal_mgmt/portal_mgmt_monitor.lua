local json            = require "luci.json"
local DBG  	      = require ('luci.tools.debug')

local CFG_FILE_PATH   = "/etc/config/controller.conf"
local TMP_CS_FILE_PATH   = "/tmp/portal_mgmt_cshost"
--get cs host rewrite to tmp file
function portal_get_cshost()

	local fd = io.open(CFG_FILE_PATH, "r")
	if not fd then 
		DBG("portal_get_cshost: fd err")
		return 
	end
	
	local cfgFile = fd:read("*all")
	fd:close()
	
	local cfgJson = json.decode(cfgFile)

	if cfgJson.csHost == nil then
		DBG("portal_get_cshost: csHost == nil")
		return 
	end
	DBG("csHost:" .. cfgJson.csHost)
	local cshostfd = io.open (TMP_CS_FILE_PATH, "w+")
	if not cshostfd then 
		DBG("portal_get_cshost: cshostfd err")
		return 
	end
	cshostfd:write(cfgJson.csHost)
	cshostfd:close()
	
end

portal_get_cshost()

