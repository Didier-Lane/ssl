# depends: host kubeconfig check
KUBERNETES_VERSION			:= v1.38.0
KUBERNETES_RELEASES_URL		:= https://dl.k8s.io/release
KUBERNETES_RELEASES_STABLE	:= $(KUBERNETES_RELEASES_URL)/stable.txt

KUBECTL_DOWNLOAD_URL		:= $(KUBERNETES_RELEASES_URL)/$(KUBERNETES_VERSION)/bin/$(OS)/$(ARCH)/kubectl
KUBECTL_DIGEST				:= sha256:1926169e7cc6b4db41157ea544fb523ef2bf610602d2685839e5628fea9c6cdd
KUBECTL_BIN					:= $(BIN_DIR)/kubectl

CHECK_TARGETS				+= k8s/check

define kubernetes_major_version
echo "$(KUBERNETES_VERSION)" | sed -E 's/\.[0-9]+$$//'
endef

define kubectl_client_version
kubectl version --client=true | head -n 1 | sed 's/.*: //'
endef

.PHONY: kubectl
kubectl: $(BIN_DIR) $(KUBECTL_PREREQUISITES)
	if ! [ -f "$(KUBECTL_BIN)" ] \
		|| [ "$$( $(kubectl_client_version) )" != "$(KUBERNETES_VERSION)" ]; then
		$(call message,📥,Installing $(hl)kubectl$(rs) version $(hl)$(KUBERNETES_VERSION)$(rs) to $(hl)$(KUBECTL_BIN)$(rs))
		$(call download,$(KUBECTL_DOWNLOAD_URL),$(KUBECTL_BIN))
		$(call checksum,$(KUBECTL_DIGEST),$(KUBECTL_BIN))
		$(call executable,$(KUBECTL_BIN))
	fi

.PHONY: k8s/check
k8s/check:
	latest="$$( curl -fsSL "$(KUBERNETES_RELEASES_STABLE)" )"
	if [[ "$${latest}" == "$(KUBERNETES_VERSION)" ]]; then
		$(call message,✅,$(hl)Kubernetes$(rs) release is up to date with version $(hl)$${latest}$(rs))
	else
		$(call message,💡,$(hl)Kubernetes$(rs) new version is $(hl)$${latest}$(rs))
		digest="sha256:$$( curl -fsSL "$(KUBERNETES_RELEASES_URL)/$${latest}/bin/$(OS)/$(ARCH)/kubectl.sha256" )"
		$(call message,📦,Asset $(hl)kubectl$(rs) digest is $(hl)$${digest}$(rs))
	fi
