# depends: host jq check github cosign
TRIVY_REPOSITORY			:= aquasecurity/trivy
TRIVY_VERSION				:= v0.77.0
TRIVY_DIGEST				:= sha256:c9504e6ff8184b91e8e7266c84ad8538f76347f1e5488e07cb083855883cd9a6
TRIVY_BUNDLE_DIGEST			:= sha256:20d4321d198f3973916ec59be549d0b7459c134cb2286c8d059e85914c30b59e
TRIVY_CERT_IDENTITY			:= https://github.com/aquasecurity/trivy/.github/workflows/reusable-release.yaml@refs/tags/$(TRIVY_VERSION)
TRIVY_CERT_OIDC_ISSUER		:= https://token.actions.githubusercontent.com
TRIVY_BIN					:= $(BIN_DIR)/trivy
TRIVY_ASSET_PATTERN			:= trivy_%s_%s-%sbit.tar.gz%s
TRIVY_VERSION_SUBSTITUTION	:= s/^v//g

CHECK_TARGETS 				+= trivy/check

define trivy_short_version
echo "$(TRIVY_VERSION)" | sed '$(TRIVY_VERSION_SUBSTITUTION)'
endef

define trivy_asset
printf "$(TRIVY_ASSET_PATTERN)" \
	"$$( [ ! -z "$(1)" ] && echo "$(1)" ||  { $(call trivy_short_version) } )" \
	"$$( $(call host_os_capitalized) )" \
	"$$( $(call host_architecture_bits) )" \
	"$(2)"
endef

define trivy_current_version
trivy --version | grep -Eo '([0-9\.]+)$$'
endef

.PHONY: trivy
trivy: cosign
	if [[ ! -f "$(TRIVY_BIN)" ]] \
		|| [[ "$$( $(call trivy_current_version) )" != "$$( $(call trivy_short_version) )" ]]; then
		assetFilename="$$( $(call trivy_asset) )"
		assetURL="$$( $(call github_asset_url,$(TRIVY_REPOSITORY),$(TRIVY_VERSION),$${assetFilename}) )"
		$(call message,📥,Installing $(hl)$(TRIVY_REPOSITORY)$(rs) version $(hl)$(TRIVY_VERSION)$(rs) to $(hl)$(TRIVY_BIN)$(rs))
		$(call download,$${assetURL},$(BIN_DIR)/$${assetFilename})
		$(call checksum,$(TRIVY_DIGEST),$(BIN_DIR)/$${assetFilename})
		bundle="$$( $(call trivy_asset,,.sigstore.json) )"
		curl -fsSLo "$(BIN_DIR)/$${bundle}" \
			"$$( $(call github_asset_url,$(TRIVY_REPOSITORY),$(TRIVY_VERSION),$${bundle}) )"
		$(call checksum,$(TRIVY_BUNDLE_DIGEST),$(BIN_DIR)/$${bundle})
		cosign verify-blob "$(BIN_DIR)/$${assetFilename}" \
			--bundle "$(BIN_DIR)/$${bundle}" \
			--certificate-identity="$(TRIVY_CERT_IDENTITY)" \
			--certificate-oidc-issuer="$(TRIVY_CERT_OIDC_ISSUER)"
		rm -f "$(BIN_DIR)/$${bundle}"
		$(call extract,$(BIN_DIR)/$${assetFilename},$(subst $(BIN_DIR)/,,$(TRIVY_BIN)))
		$(call executable,$(TRIVY_BIN))
		rm -f "$(BIN_DIR)/$${assetFilename}"
	fi

.PHONY: trivy/check
trivy/check: jq
	$(call github_check_release_version,$(TRIVY_REPOSITORY),$(TRIVY_VERSION),$(shell $(call trivy_asset,%s)) $(shell $(call trivy_asset,%s,.sigstore.json)),$(TRIVY_VERSION_SUBSTITUTION))
