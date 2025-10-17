#
# Copyright (C) 2009-2010 OpenWrt.org
#
# This is free software, licensed under the GNU General Public License v2.
# See /LICENSE for more information.
#
include $(TOPDIR)/rules.mk
include $(INCLUDE_DIR)/image.mk

img_head:=TL-ER7520Gv1_en_1.0.0
partition_table:="partition.json"
build_date:=$(shell date +%Y%m%d)
#build_time:=$(shell date +%H%M%S)
build_time:=$(shell expr $(shell date +%s) - $(shell date -d $(shell date +%x) +%s))
img_version:="$(img_head)_[$(build_date)-re$(build_time)]"
soft_version:="Build.$(build_date).Rel.$(build_time)"
boot_loader_file="$(TOPDIR)/tplink/u-boot/bootloader.bin"
#product_name:=$(shell cat $(TOPDIR)/.model)

define Image/BuildKernel
	$(STAGING_DIR_HOST)/bin/lzma e $(KDIR)/vmlinux $(KDIR)/$(IMG_PREFIX)-vmlinux.lzma
	$(CP) $(LINUX_DIR)/arch/$(LINUX_KARCH)/boot/dts/$(M_DTB_DIR)/$(M_DTB_NAME).dtb $(KDIR)/$(M_DTB_NAME).dtb
	dd if=$(KDIR)/$(M_DTB_NAME).dtb of=$(KDIR)/$(IMG_PREFIX)-vmlinux.lzma.bin bs=131072 count=1 conv=sync
	dd if=$(KDIR)/$(IMG_PREFIX)-vmlinux.lzma of=$(KDIR)/$(IMG_PREFIX)-vmlinux.lzma.bin bs=131072 seek=1
	$(CP) $(KDIR)/$(IMG_PREFIX)-vmlinux.lzma.bin $(BIN_DIR)/$(IMG_PREFIX)-vmlinux.lzma.bin
endef

define Image/Build/squashfs
    $(call prepare_generic_squashfs,$(KDIR)/root.squashfs)
endef

define Image/Build/ext4/erlite
	mkdir -p $(KDIR)/sysupgrade-erlite/
	echo "BOARD=erlite" > $(KDIR)/sysupgrade-erlite/CONTROL
	$(CP) $(KDIR)/vmlinux.elf $(KDIR)/sysupgrade-erlite/kernel
	$(CP) $(KDIR)/root.ext4 $(KDIR)/sysupgrade-erlite/root
	(cd $(KDIR); $(TAR) cvf \
		$(BIN_DIR)/$(IMG_PREFIX)-erlite-sysupgrade.tar sysupgrade-erlite)
endef

define Image/Build/ext4
    $(call Image/Build/ext4/erlite)
endef

define Image/Build/cleanup
	rm -rf $(BIN_DIR)/$(IMG_PREFIX)-upgrade*.bin
	rm -rf $(BIN_DIR)/$(img_head)*up.bin
endef

define Image/Build/TPLINK
	$(call Image/Build/cleanup)
	-cp -f $(TOPDIR)/tplink/configs/$(PRODUCT)/*.json $(BIN_DIR)/
	-cd $(BIN_DIR) && rm -f *_*flash*.bin *_up.bin *_up.debug.bin && $(STAGING_DIR_HOST)/bin/dkmgt_firmware_make -b -m model.json

	cd $(BIN_DIR) ; \
	$(STAGING_DIR_HOST)/bin/dkmgt_firmware_make -b -m model.debug.json ; \
	flash_bin_name=`find . -name '*_nandflash.bin' -type f | cut -c 3-` ; \
	flash_image_prefix=`find . -name '*_nandflash.bin' -type f | sed 's/_nandflash.bin//g'` ; \
	cp -f $$$${flash_image_prefix}_nandflash.bin $$$${flash_image_prefix}_nandflash_noecc.bin ; \
	ecc_tool -b 4 -p 2048 -s 128 -i $$$${flash_image_prefix}_nandflash_noecc.bin -o $$$${flash_image_prefix}_nandflash.bin ; \
	soft_ver=`echo $$$${flash_bin_name} | grep -o -P '[0-9]\.[0-9]\.[0-9]'`; \
	soft_date=`echo $$$${flash_bin_name} | grep -o -P '[0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9]'`; \
	soft_time=`echo $$$${flash_bin_name} | grep -o -P 'rel[0-9][0-9][0-9][0-9][0-9]' | grep -o -P '[0-9][0-9][0-9][0-9][0-9]'`; \
	sub_dir="$$$${soft_ver} Build $$$${soft_date} Rel.$$$${soft_time}"; \
	mv debug__up.bin $$$${flash_image_prefix}_up.debug.bin ; \
	mkdir -p $(TOPDIR)/image/$(PRODUCT)/"$$$${sub_dir}" ; \
	cp -f $(BIN_DIR)/openwrt-cn913x-root.squashfs $(TOPDIR)/image/$(PRODUCT)/"$$$${sub_dir}" ; \
	cp -f $(BIN_DIR)/openwrt-cn913x-vmlinux.lzma.bin $(TOPDIR)/image/$(PRODUCT)/"$$$${sub_dir}" ; \
	cp -f $(BIN_DIR)/*.bin $(TOPDIR)/image/$(PRODUCT)/"$$$${sub_dir}"
endef

define Image/Build
	$(call Image/Build/$(1))
	dd if=$(KDIR)/root.$(1) of=$(BIN_DIR)/$(IMG_PREFIX)-root.$(1) bs=128k conv=sync
	$(call Image/Build/TPLINK)
endef

$(eval $(call BuildImage))
