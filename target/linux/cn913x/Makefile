#
# Copyright (C) 2013 OpenWrt.org
#
# This is free software, licensed under the GNU General Public License v2.
# See /LICENSE for more information.
#
include $(TOPDIR)/rules.mk

ARCH:=aarch64
BOARD:=cn913x
M_DTB_DIR:=marvell
M_DTB_NAME:=cn9131-db-B
M_IMAGE_NAME:=Image dtbs
KERNELNAME:=$(M_IMAGE_NAME)
BOARDNAME:=Cavium Networks Octeon TX2
FEATURES:=squashfs jffs2 ext4 pci usb
MAINTAINER:=John Crispin <blogic@openwrt.org>

LINUX_VERSION:=4.14.76
KERNEL_PATCHVER=4.14.76

include $(INCLUDE_DIR)/target.mk


define Target/Description
	Build firmware images for Cavium Networks OcteonTX2-based boards.
endef

DEFAULT_PACKAGES += \
	swconfig conntrack-tools flock busybox_custom\
	strace tcpdump-mini
	

$(eval $(call BuildTarget))
