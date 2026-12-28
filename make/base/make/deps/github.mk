# depends: host jq
GITHUB_API_VERSION				:= 2026-03-10

define github_repo_url
printf "https://github.com/%s" "$(1)"
endef

define github_download_url
printf "$$( $(call github_repo_url,$(1)) )/releases/download/%s" "$(2)"
endef

define github_asset_url
printf "$$( $(call github_download_url,$(1),$(2)) )/%s" "$(3)"
endef

define github_release_install
$(call release_install,$(1),$(2),$(shell $(call github_asset_url,$(1),$(2),$(3))),$(4),$(5))
endef

define github_curl_request_headers
--header "Accept: application/vnd.github+json" \
--header "X-GitHub-Api-Version: $(GITHUB_API_VERSION)"
endef

ifdef GITHUB_TOKEN

define github_curl_auth_headers
--header "Authorization: Bearer $(GITHUB_TOKEN)"
endef

endif

define github_curl
curl $(github_curl_request_headers) $(github_curl_auth_headers) -fsSL $(2) $(1)
endef

define github_latest_release_url
https://api.github.com/repos/$(1)/releases/latest
endef

define github_tags_url
https://api.github.com/repos/$(1)/tags?per_page=100
endef

define github_package_versions_url
https://api.github.com/orgs/$(1)/packages/container/$(2)/versions?per_page=100
endef

define github_latest_release
$(call github_curl,$(call github_latest_release_url,$(1)))
endef

define github_jq_tag_name
jq -r '.tag_name'
endef

define github_latest_tag
$(call github_latest_release,$(1)) | $(github_jq_tag_name)
endef

define github_grep_link_header_url
cat $(1) | { grep -Eo '^link: <(.*)>; rel="$(2)"' || true } | sed -E 's|.*<([^\<\>]+)>.*|\1|g'
endef

define github_grep_page_number
echo "$(1)" | grep -Eo '\?page=([0-9]+)' | sed -E 's/([^0-9]+)//g'
endef

define github_clear_response_headers
sed -Ei '/^[A-Za-z0-9]+/d' $(1)
endef

define github_jq_find_latest_tag
[ ! -z "$(2)" ] && pattern="$(2)" || pattern="latest"
jq -r 'first(.[] | select(.name | test("'"$${pattern}"'"))) | .name' < $(1)
endef

define github_jq_find_latest_container_tag
jq -r '.[] | select(.metadata.container.tags[] | contains("latest")) | .metadata.container.tags[0]' < $(1)
endef

define github_check_release_version
cache="$$( $(call mktemp,github) )"
$(call github_latest_release,$(1)) > "$${cache}"
latest="$$( $(github_jq_tag_name) < "$${cache}" )"
if [[ "$${latest}" == "$(2)" ]]; then
	$(call message,✅,Repository $(hl)$(1)$(rs) is up to date with latest version $(hl)$${latest}$(rs))
else
	$(call message,💡,Repository $(hl)$(1)$(rs) new version is $(hl)$${latest}$(rs))
	if [ ! -z "$(3)" ]; then
		for asset in $(3); do
			[[ ! -z "$(4)" ]] && version="$$( echo "$${latest}" | sed -E '$(4)' )" || version="$${latest}"
			[[ "$${asset}" =~ \%s ]] && asset="$$( printf "$${asset}" "$${version}" )"
			digest="$$( jq -r '.assets[] | select(.name == "'"$${asset}"'") | .digest' < "$${cache}" )"
			$(call message,📦,Asset $(hl)$${asset}$(rs) digest is $(hl)$${digest}$(rs))
		done
	fi
fi
rm "$${cache}"
endef

define github_check_tag_version
cache="$$( $(call mktemp,github) )"
url="$(call github_tags_url,$(1))"
latest=""
currentPage="1"
while [ -z "$${latest}" ]; do
	if [ "$${currentPage}" -gt 1 ]; then
		$(call message,💡 ,Trying to find repository $(hl)$(1)$(rs) latest tag from page $(hl)$${currentPage}$(rs))
	fi
	$(call github_curl,"$${url}",--show-headers) > "$${cache}"
	url="$$( $(call github_grep_link_header_url,$${cache},next) )"
	$(call github_clear_response_headers,$${cache})
	latest="$$( $(call github_jq_find_latest_tag,$${cache},$(3)) )"
	((currentPage++))
done
if [ -z "$${latest}" ]; then
	$(call message,⚠️ ,Could not find repository $(hl)$(1)$(rs) latest tag)
elif [[ "$${latest}" == "$(2)" ]]; then
	$(call message,✅,Repository $(hl)$(1)$(rs) is up to date with latest tag $(hl)$${latest}$(rs))
else
	$(call message,💡,Repository $(hl)$(1)$(rs) latest tag is $(hl)$${latest}$(rs))
fi
rm "$${cache}"
endef

ifdef GITHUB_TOKEN

define github_check_package_version
cache="$$( $(call mktemp,github) )"
url="$(call github_package_versions_url,$(1),$(2))"
latest=""
currentPage="1"
while [ -z "$${latest}" ]; do
	if [ "$${currentPage}" -gt 1 ]; then
		$(call message,💡 ,Trying to find repository $(hl)$(1)$(rs) package $(hl)$(2)$(rs) latest tag from page $(hl)$${currentPage}$(rs))
	fi
	$(call github_curl,"$${url}",--show-headers) > "$${cache}"
	url="$$( $(call github_grep_link_header_url,$${cache},next) )"
	$(call github_clear_response_headers,$${cache})
	latest="$$( $(call github_jq_find_latest_container_tag,$${cache}) )"
	((currentPage++))
done
if [ -z "$${latest}" ]; then
	$(call message,⚠️ ,Could not find repository $(hl)$(1)$(rs) package $(hl)$(2)$(rs) latest tag)
elif [[ "$${latest}" == "$(3)" ]]; then
	$(call message,✅,Repository $(hl)$(1)$(rs) package $(hl)$(2)$(rs) is up to date with latest tag $(hl)$${latest}$(rs))
else
	digest="$$( jq -r '.[] | select(.metadata.container.tags[] | contains("latest")) | .name' < "$${cache}" )"
	$(call message,💡,Repository $(hl)$(1)$(rs) package $(hl)$(2)$(rs) latest tag is $(hl)$${latest}$(rs) with digest $(hl)$${digest}$(rs))
fi
rm "$${cache}"
endef

else

define github_check_package_version
$(call message,⚠️ ,Github check package version requires the environment variable $(hl)GITHUB_TOKEN$(rs) to be defined)
endef

endif
