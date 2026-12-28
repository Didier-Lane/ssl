# depends: host jq check github
COSIGN_REPOSITORY				:= sigstore/cosign
COSIGN_VERSION					:= v3.1.7
COSIGN_DIGEST					:= sha256:51c91de4d1a42872db0067b48518175e8cb08f6c1d53c21bdc8cb1c552f53afe
COSIGN_BUNDLE_DIGEST			:= sha256:4780d395b5365d9ce41aab3ffea7d6047ff6d6ff965c8cf5d986076685b3ad44
COSIGN_ASSET					:= cosign-$(OS)-$(ARCH)
COSIGN_BUNDLE					:= $(COSIGN_ASSET).sigstore.json
COSIGN_CERT_IDENTITY			:= keyless@projectsigstore.iam.gserviceaccount.com
COSIGN_CERT_OIDC_ISSUER			:= https://accounts.google.com
COSIGN_BIN						:= $(BIN_DIR)/cosign

CHECK_TARGETS 					+= cosign/check

define cosign_current_version
cosign version --json | jq -r '.gitVersion'
endef

.PHONY: cosign
cosign: jq $(BIN_DIR)
	if [[ ! -f $(COSIGN_BIN) ]] \
			|| [[ "$$( $(cosign_current_version) )"  != "$(COSIGN_VERSION)" ]]; then
		$(call github_release_install,$(COSIGN_REPOSITORY),$(COSIGN_VERSION),$(COSIGN_ASSET),$(COSIGN_DIGEST),$(COSIGN_BIN))
		bundle="/tmp/$(COSIGN_BUNDLE)"
		curl -fsSLo "$${bundle}" \
			"$$( $(call github_asset_url,$(COSIGN_REPOSITORY),$(COSIGN_VERSION),$(COSIGN_BUNDLE)) )"
		$(call checksum,$(COSIGN_BUNDLE_DIGEST),$${bundle})
		cosign verify-blob "$(COSIGN_BIN)" \
			--bundle "$${bundle}" \
			--certificate-identity="$(COSIGN_CERT_IDENTITY)" \
			--certificate-oidc-issuer="$(COSIGN_CERT_OIDC_ISSUER)"
		rm -f "$${bundle}"
	fi

.PHONY: cosign/check
cosign/check: jq
	$(call github_check_release_version,$(COSIGN_REPOSITORY),$(COSIGN_VERSION),$(COSIGN_ASSET) $(COSIGN_BUNDLE))
