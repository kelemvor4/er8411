#
# Copyright (C) 2011 OpenWrt.org
#
# This is free software, licensed under the GNU General Public License v2.
# See /LICENSE for more information.
#

define Profile/ER605_v2
	NAME:=ER605(UN)2.0
	PRIORITY:=1
	PACKAGES:=\
		kmod-usb-core kmod-usb3 \
		kmod-usb-ledtrig-usbport
endef

define Profile/ER605_v2/Description
	Package set for the ER605(UN)2.0.
endef
$(eval $(call Profile,ER605_v2))
