# depends: host jq check github
YQ_REPOSITORY	:= mikefarah/yq
YQ_VERSION		:= v4.55.1
YQ_DIGEST		:= sha256:6e92be74575f4a03255b0aff9f7fcba37071a26c955387d4f62ca21ed4e190e9
YQ_ASSET		:= yq_$(OS)_$(ARCH)
YQ_BIN			:= $(BIN_DIR)/yq

CHECK_TARGETS 	+= yq/check

define yq_current_version
yq --version | grep -Eo 'v([0-9\.]+)$$'
endef

.PHONY: yq
yq: $(BIN_DIR)
	if [[ ! -f "$(YQ_BIN)" ]] \
		|| [[ "$$( $(yq_current_version) )" != "$(YQ_VERSION)" ]]; then
		$(call github_release_install,$(YQ_REPOSITORY),$(YQ_VERSION),$(YQ_ASSET),$(YQ_DIGEST),$(YQ_BIN))
	fi

.PHONY: yq/check
yq/check: jq
	$(call github_check_release_version,$(YQ_REPOSITORY),$(YQ_VERSION),$(YQ_ASSET))
