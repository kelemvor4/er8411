get_switch_temperature(){
    swconfig dev switch0 phy_reg set 8 0x16-0x6
    swconfig dev switch0 phy_reg set 8 0x1a-0x20
    swconfig dev switch0 phy_reg set 8 0x1b-0x8d00
    swconfig dev switch0 phy_reg set 8 0x1a-0x00
    local rtn=$(swconfig dev switch0 phy_reg get 8 0x1c)
    swconfig dev switch0 phy_reg set 8 0x16-0x0
    local temp_hex=${rtn:28:2}
    local temp_dec="0x$temp_hex"
    local temp=$(printf %d $temp_dec)
    temp=$(($temp-75))
    echo $temp > /tmp/temperature_switch
}
get_switch_temperature
