# depends: host check
CILIUM_CLI_VERSION			:= v0.20.3
CILIUM_CLI_DIGEST			:= sha256:b987ad0d195310d3fc96553aa7bcd41d1e97b64713ecdfee3eb48dd27e1ec7d7
CILIUM_CLI_REPOSITORY		:= cilium/cilium-cli
CILIUM_CLI_RELEASES_STABLE	:= https://raw.githubusercontent.com/$(CILIUM_CLI_REPOSITORY)/main/stable.txt
CILIUM_CLI_RELEASES_URL		:= https://github.com/$(CILIUM_CLI_REPOSITORY)/releases
CILIUM_CLI_ASSET			:= cilium-$(OS)-$(ARCH).tar.gz
CILIUM_CLI_DOWNLOAD_URL		:= $(CILIUM_CLI_RELEASES_URL)/download/$(CILIUM_CLI_VERSION)/$(CILIUM_CLI_ASSET)

CILIUM_CLI_BIN				:= $(BIN_DIR)/cilium

CHECK_TARGETS				+= cilium/check

define cilium_cli_version
cilium version --client | head -n 1 | grep -Eo 'v([0-9\.]+)'
endef

.PHONY: cilium
cilium:
	if ! [ -f "$(CILIUM_CLI_BIN)" ] \
		|| [ "$$( $(cilium_cli_version) )" != "$(CILIUM_CLI_VERSION)" ]; then
		$(call release_install,cilium-cli,$(CILIUM_CLI_VERSION),$(CILIUM_CLI_DOWNLOAD_URL),$(CILIUM_CLI_DIGEST),$(CILIUM_CLI_BIN))
	fi

.PHONY: cilium/check
cilium/check:
	latest="$$( curl -fsSL "$(CILIUM_CLI_RELEASES_STABLE)" )"
	if [[ "$${latest}" == "$(CILIUM_CLI_VERSION)" ]]; then
		$(call message,✅,Repository $(hl)$(CILIUM_CLI_REPOSITORY)$(rs) release is up to date with version $(hl)$${latest}$(rs))
	else
		$(call message,💡,Repository $(hl)$(CILIUM_CLI_REPOSITORY)$(rs) new version is $(hl)$${latest}$(rs))
		digest="sha256:$$( curl -fsSL "$(CILIUM_CLI_RELEASES_URL)/download/$${latest}/cilium-$(OS)-$(ARCH).tar.gz.sha256sum" | sed 's/ cilium-$(OS)-$(ARCH).tar.gz//g' )"
		$(call message,📦,Asset $(hl)cilium-$(OS)-$(ARCH).tar.gz$(rs) digest is $(hl)$${digest}$(rs))
	fi
