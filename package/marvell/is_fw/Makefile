#
# Copyright (C) 2006-2013 OpenWrt.org
#
# This is free software, licensed under the GNU General Public License v2.
# See /LICENSE for more information.
#

include $(TOPDIR)/rules.mk

PKG_NAME:=is_fw
PKG_VERSION:=10.3.6.0
PKG_RELEASE:=1

PKG_BUILD_DIR:=$(BUILD_DIR)/$(BUILD_VARIANT)/$(PKG_NAME)
PKG_SOURCE:=is_fw-$(PKG_VERSION).tar.bz2
PKG_SOURCE_URL:=http://marvell.com/
PKG_MD5SUM:=F57F19587DE8D69A858DA513B5CB943F

include $(INCLUDE_DIR)/package.mk

define Package/$(PKG_NAME)
  SECTION:=libs
  CATEGORY:=Libraries
  TITLE:=Marvell Crypto Firmware
  URL:=http://marvell.com/
endef

define Package/$(PKG_NAME)/description
  Marvell User-Space SDK (MUSDK) is a light-weight user-space
  I/O driver for Marvell's Embedded Networking SoC's. The
  MUSDK library provides a simple and direct access to
  Marvell's SoC blocks to networking applications and
  networking infrastructure.
endef

define Build/Compile
	true
endef

define Package/$(PKG_NAME)/install
	$(INSTALL_DIR) $(1)/lib/firmware/inside-secure/eip197b/
	$(CP) $(PKG_BUILD_DIR)/inside-secure/eip197b/* $(1)/lib/firmware/inside-secure/eip197b/
endef

$(eval $(call BuildPackage,$(PKG_NAME)))