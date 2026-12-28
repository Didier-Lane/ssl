# depends: host kubeconfig github check
HELM_REPOSITORY		:= helm/helm
HELM_VERSION		:= v4.3.3
HELM_DIGEST			:= sha256:6cdf79e68da335e67f615c89c9ff090ff4733dbfef5ee8fd5f93ffbdd7460656
HELM_BIN			:= $(BIN_DIR)/helm
HELM_BASE_URL		:= https://get.helm.sh

CHECK_TARGETS		+= helm/check

define helm_asset
helm-$(1)-$(OS)-$(ARCH).tar.gz$(2)
endef

define helm_asset_url
$(HELM_BASE_URL)/$(call helm_asset,$(1),$(2))
endef

define helm_asset_sha256sum
curl -fsSL "$(call helm_asset_url,$(1),.sha256sum)" | cut -d' ' -f1
endef

define helm_version
helm version --short | sed 's/\+.*//'
endef

.PHONY: helm
helm:
	if ! [ -f "$(HELM_BIN)" ] \
		|| [ "$$($(helm_version))" != "$(HELM_VERSION)" ]; then
		$(call message,📥,Installing $(hl)helm$(rs) version $(hl)$(HELM_VERSION)$(rs) to $(hl)$(HELM_BIN)$(rs))
		$(call download,$(call helm_asset_url,$(HELM_VERSION)),$(HELM_BIN))
		$(call checksum,$(HELM_DIGEST),$(HELM_BIN))
		tar --strip-components=1 -C "$(dir $(HELM_BIN))" -xf "$(HELM_BIN)" "$(OS)-$(ARCH)/helm"
		$(call executable,$(HELM_BIN))
	fi

.PHONY: helm/check
helm/check:
	latest="$$( $(call github_latest_tag,$(HELM_REPOSITORY)) )"
	if [[ "$${latest}" == "$(HELM_VERSION)" ]]; then
		$(call message,✅,Repository $(hl)$(HELM_REPOSITORY)$(rs) is up to date with latest version $(hl)$${latest}$(rs))
	else
		$(call message,💡,Repository $(hl)$(HELM_REPOSITORY)$(rs) new version is $(hl)$${latest}$(rs))
		asset="$(call helm_asset,$${latest})"
		digest="sha256:$$( $(call helm_asset_sha256sum,$${latest}) )"
		$(call message,📦,Asset $(hl)$${asset}$(rs) digest is $(hl)$${digest}$(rs))
	fi
