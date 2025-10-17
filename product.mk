
rm_tmp_dir:
	@rm -rf $(TOPDIR)/tmp

er8411_un_v1_config : rm_tmp_dir
	@if [ ! -d "$(TOPDIR)/staging_dir/marvell-tools-249.0" ]; then \
		echo unpacking $(TOPDIR)/dl/marvell-tools-249.0.tar.bz2 to $(TOPDIR)/staging_dir ; \
		mkdir -p $(TOPDIR)/staging_dir; \
		tar xjf $(TOPDIR)/dl/marvell-tools-249.0.tar.bz2 -C $(TOPDIR)/staging_dir; \
	fi

	@echo "prepare configs of $(subst _config,,$@) model."
	cp tplink/configs/$(subst _config,,$@)/$(subst _config,,$@).config ./.config
	cp tplink/configs/$(subst _config,,$@)/$(subst _config,,$@).kernel.config target/linux/generic/config-4.14.76
