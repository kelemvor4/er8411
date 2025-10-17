get_southbridge_temperature(){
	local temp=$(devmem 0xf2400078)
	local temp_hex="0x${temp:8:2}"
	local temp_dec=$(printf %d $temp_hex)
	local temp_dec=$(($temp_dec-127))
	echo $temp_dec > /tmp/temperature_southbridge
}
get_southbridge_temperature
