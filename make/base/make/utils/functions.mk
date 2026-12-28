define path
$(subst ~,$(HOME),$(1))
endef

define download
curl -fSLo "$(2)" "$(1)"
endef

define normalize_sha3_digest
sed -E 's/\([^\)]+\)= /:/g' | tr '[[:upper:]]' '[[:lower:]]'
endef

define checksum
DIGEST="$(1)"
ALG="$${DIGEST%:*}"
HASH="$${DIGEST#*:}"
case "$${ALG}" in
	sha3-*)
		digest="$$( openssl dgst "-$${ALG}" "$(2)" | $(normalize_sha3_digest) )"
		if [[ "$${digest}" == "$${DIGEST}" ]]; then
			echo "$(2): OK"
		else
			echo "$(2): FAILED"
			echo "$${ALG}sum: WARNING: 1 computed checksum did NOT match"
			exit 1
		fi
	;;
	*)
		echo "$${HASH}" "$(2)" | "$${ALG}sum" --check -
	;;
esac
endef

define executable
chmod +x "$(1)"
endef

define extract
[ !  -z "$(2)" ] && args=("$(2)") || args=()
case "$$( file --brief --mime-type "$(1)" )" in
	*/x-bzip2|*/gzip|*/x-xz) tar -C "$(dir $(1))" -xf "$(1)" $${args[@]};;
	*/zip) unzip -d "$(dir $(1))" "$(1)" "$(2)" $${args[@]};;
esac
endef

define release_install
$(call message,📥,Installing $(hl)$(1)$(rs) version $(hl)$(2)$(rs) to $(hl)$(5)$(rs))
$(call download,$(3),$(5))
$(call checksum,$(4),$(5))
$(call extract,$(5))
$(call executable,$(5))
endef

define random_hash
tr -dc 'a-zA-Z0-9\+\-\@\,\:\;\!\%\=' </dev/urandom | head -c 24
endef

define mktemp
mktemp -t $(1).XXXXXXXXXX
endef
