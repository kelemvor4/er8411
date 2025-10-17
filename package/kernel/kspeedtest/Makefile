#
# Copyright (C) 2008 OpenWrt.org
#
# This is free software, licensed under the GNU General Public License v2.
# See /LICENSE for more information.
#

include $(TOPDIR)/rules.mk
include $(INCLUDE_DIR)/kernel.mk

PKG_NAME:=kspeedtest
PKG_RELEASE:=1

include $(INCLUDE_DIR)/package.mk

define KernelPackage/kspeedtest
  SUBMENU:=Speed Test
  TITLE:=OOKLA Speed Test Kernel Module
  DEPENDS:=
  FILES:=$(PKG_BUILD_DIR)/speedtest.ko
  KCONFIG:=
endef

define KernelPackage/kspeedtest/description
 Kernel module to register a custom char device to accelerate OOKLA speed test.
endef

MAKE_OPTS:= \
	ARCH="$(LINUX_KARCH)" \
	CROSS_COMPILE="$(TARGET_CROSS)" \
	SUBDIRS="$(PKG_BUILD_DIR)" \
	EXTRA_CFLAGS="$(EXTRA_CFLAGS)" \
	$(EXTRA_KCONFIG)

define Build/Prepare
	mkdir -p $(PKG_BUILD_DIR)
	$(CP) ./src/* $(PKG_BUILD_DIR)/
endef

define Build/Compile
	$(MAKE) -C "$(LINUX_DIR)" \
		$(MAKE_OPTS) \
		modules
endef

$(eval $(call KernelPackage,kspeedtest))
