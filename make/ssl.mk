SSL_DIR 			?= ~/.ssl
TLS_ALGORITHMS		?= $(shell openssl list -tls-signature-algorithms -tls1_3 | tr ':' '\s' | grep -E 'ecdsa_secp|mldsa')
ALGORITHM			:= $(or $(ALG),$(A),ecdsa_secp384r1_sha384)

ifeq ($(filter $(ALGORITHM),$(TLS_ALGORITHMS)),)
$(error Invalid ALGORITHM '$(ALGORITHM)' must be one of '$(TLS_ALGORITHMS)')
endif

REQ_DAYS 			?= $(or $(DAYS),$(D),3650)
COUNTRY 			?= $(or $(CT),$(C),FR)
STATE 				?= $(or $(ST),$(S),Paris)
LOCALITY 			?= $(or $(LO),$(L),Paris)
ORGANIZATION 		?= $(or $(OG),$(O),Local)
ORGANIZATION_UNIT 	?= $(or $(OU),$(U),IT)

KEY_USAGE			:= digitalSignature nonRepudiation keyEncipherment dataEncipherment
EXTENDED_KEY_USAGE	:= serverAuth

SUBJECT_ALT_NAMES	:= $(or $(ALT_NAMES),$(SAN))

# https://web.mit.edu/kerberos/krb5-1.12/doc/admin/pkinit.html
ifdef PKINIT
ifndef REALM
$(error REALM variable must be defined for PKINIT)
endif
KEY_USAGE			+= keyAgreement
ifeq (kdc,$(PKINIT))
EXTENDED_KEY_USAGE	+= 1.3.6.1.5.2.3.5
SUBJECT_ALT_NAMES	+= otherName:1.3.6.1.5.2.2;SEQUENCE:kdc_princ_name
endif
ifeq (client,$(PKINIT))
ifndef CLIENT
$(error CLIENT variable must be defined for PKINIT=client)
endif
EXTENDED_KEY_USAGE	+= 1.3.6.1.5.2.3.4
SUBJECT_ALT_NAMES	+= otherName:1.3.6.1.5.2.2;SEQUENCE:princ_name
endif
endif

define gen_cert
if [ "$(ALGORITHM)" = "ecdsa_secp*" ]; then
	HASH="$$( echo "$(ALGORITHM)" | grep -Eo 'sha[0-9]+')"
	CURVE="$$( echo "$(ALGORITHM)" | grep -Eo 'secp[0-9]+r1')"
fi
CERTIFICATE="$(1)"
DIRECTORY="$(2)"
COMMON_NAME="$(or $(COMMON_NAME),$(CNAME),$(CN),$(3))"
KEY="$(subst .crt,.key,$(1))"
CONFIG="$(subst .crt,.cnf,$(1))"
REQUEST="$(subst .crt,.csr,$(1))"
SERIAL="$(subst .crt,.srl,$(1))"
KEY_AND_CERT="$(subst .crt,-key-and-crt.pem,$(1))"
FULLCHAIN="$(subst .crt,.fullchain.crt,$(1))"
IS_CA="$(4)"
ALT_NAMES=($(foreach n,$(SUBJECT_ALT_NAMES),'$(n)'))
CA_CERT="$(5)"
CA_KEY="$$( echo "$${CA_CERT}" | sed 's/.crt/.key/' )"
CA_SERIAL="$$( echo "$${CA_CERT}" | sed 's/.crt/.srl/' )"

title="Certificate"

if [[ "$${IS_CA}" == "true" ]]; then
	COMMON_NAME="$(or $(CA_COMMON_NAME),$(CA_NAME),$(CA_CN),$${COMMON_NAME} CA)"
	title="Certification Authority"
fi

echo "$(bold)$(underline)$${title}$(rs)"
echo "Common Name: 				$(hl)$${COMMON_NAME}$(rs)"
echo "Signature Algorithm: 			$(hl)$(ALGORITHM)$(rs)"
echo "Directory: 				$(hl)$${DIRECTORY}$(rs)"
echo "Configuration:				$(hl)$${CONFIG}$(rs)"
echo "Private Key:				$(hl)$${KEY}$(rs)"
echo "Signing Request:			$(hl)$${REQUEST}$(rs)"
echo "Certificate:				$(hl)$${CERTIFICATE}$(rs)"
echo "Private Key and Certificate:		$(hl)$${KEY_AND_CERT}$(rs)"
if [[ "$${IS_CA}" == "true" ]]; then
	echo "Serial:					$(hl)$${SERIAL}$(rs)"
else
	echo "Fullchain Certificate:			$(hl)$${FULLCHAIN}$(rs)"
	if [[ ! -z "$${ALT_NAMES}" ]]; then
		echo "Subject Alt Names:			$(hl)$${ALT_NAMES}$(rs)"
	fi
	echo "Certification Authority Certificate:	$(hl)$${CA_CERT}$(rs)"
	echo "Certification Authority Private Key:	$(hl)$${CA_KEY}$(rs)"
	echo "Certification Authority Serial:		$(hl)$${CA_SERIAL}$(rs)"
fi

[[ ! -z "$(or $(DRY),$(DRY_RUN))" ]] && exit 0

if [ ! -d "$${DIRECTORY}" ]; then
	$(call message,📂,Creating Directory $(hl)$${DIRECTORY}$(rs))
	mkdir -p "$${DIRECTORY}"
fi

if [ ! -f "$${CONFIG}" ]; then
	$(call message,📄,Creating Configuration File $(hl)$${CONFIG}$(rs))
	cat <<-EOF > "$${CONFIG}"
	[ req ]
	default_bits       = 4096
	prompt             = no
	default_md         = $${HASH:-256}
	req_extensions     = v3_req
	distinguished_name = dn
	[ dn ]
	countryName  = $(COUNTRY)
	stateOrProvinceName = $(STATE)
	localityName  = $(LOCALITY)
	organizationName  = $(ORGANIZATION)
	organizationalUnitName = $(ORGANIZATION_UNIT)
	commonName = $${COMMON_NAME}
	[ v3_req ]
	subjectKeyIdentifier = hash
	EOF

	if [[ "$${IS_CA}" == "true" ]]; then
		cat <<EOF >> "$${CONFIG}"
		basicConstraints = critical, CA:TRUE
		keyUsage = critical, digitalSignature, cRLSign, keyCertSign
		EOF
	else
		keyUsage="$$( echo "$(foreach u,$(KEY_USAGE),$(u),)" | sed 's/,$$//')"
		extendedKeyUsage="$$( echo "$(foreach e,$(EXTENDED_KEY_USAGE),$(e),)" | sed 's/,$$//')"
		cat <<EOF >> "$${CONFIG}"
		basicConstraints = critical, CA:FALSE
		keyUsage = $${keyUsage}
		extendedKeyUsage = $${extendedKeyUsage}
		EOF
		if [ "$${#ALT_NAMES[@]}" -gt 0 ]; then
			DNS_NAMES=(); IP_ADDRS=(); EMAILS=(); URIS=()
			RIDS=(); DIRS=(); OTHERS=()
			for name in $${ALT_NAMES[@]}; do
				case "$${name}" in
					DNS:*)
						DNS_NAMES+=("$${name/DNS:/}")
					;;
					IP:*)
						IP_ADDRS+=("$${name/IP:/}")
					;;
					email:*)
						EMAILS+=("$${name/email:/}")
					;;
					URI:*)
						URIS+=("$${name/URI:/}")
					;;
					RID:*)
						RIDS+=("$${name/RID:/}")
					;;
					dirName:*)
						DIRS+=("$${name/dirName:/}")
					;;
					otherName:*)
						OTHERS+=("$${name/otherName:/}")
					;;
					*)
						if [[ "$$name" =~ '^[0-9\.\:]+$$' ]]; then
							IP_ADDRS+=("$$name")
						else
							DNS_NAMES+=("$$name")
						fi
					;;
				esac
			done
			cat << EOF >> "$${CONFIG}"
			subjectAltName = @alt_names
			[ alt_names ]
			EOF
			if [ "$${#DNS_NAMES[@]}" -gt 0 ]; then
				for i in {1..$${#DNS_NAMES[@]}}; do
					echo "DNS.$$i = $${DNS_NAMES[$$i]}" >> "$${CONFIG}"
				done
			fi
			if [ "$${#IP_ADDRS[@]}" -gt 0 ]; then
				for i in {1..$${#IP_ADDRS[@]}}; do
					echo "IP.$$i = $${IP_ADDRS[$$i]}" >> "$${CONFIG}"
				done
			fi
			if [ "$${#EMAILS[@]}" -gt 0 ]; then
				for i in {1..$${#EMAILS[@]}}; do
					echo "email.$$i = $${EMAILS[$$i]}" >> "$${CONFIG}"
				done
			fi
			if [ "$${#URIS[@]}" -gt 0 ]; then
				for i in {1..$${#URIS[@]}}; do
					echo "URI.$$i = $${URIS[$$i]}" >> "$${CONFIG}"
				done
			fi
			if [ "$${#RIDS[@]}" -gt 0 ]; then
				for i in {1..$${#RIDS[@]}}; do
					echo "RID.$$i = $${RIDS[$$i]}" >> "$${CONFIG}"
				done
			fi
			if [ "$${#DIRS[@]}" -gt 0 ]; then
				for i in {1..$${#DIRS[@]}}; do
					echo "dirName.$$i = $${DIRS[$$i]}" >> "$${CONFIG}"
				done
			fi
			if [ "$${#OTHERS[@]}" -gt 0 ]; then
				for i in {1..$${#OTHERS[@]}}; do
					echo "otherName.$$i = $${OTHERS[$$i]}" >> "$${CONFIG}"
				done
			fi
		fi
		if [ ! -z "$(PKINIT)" ]; then
			case "$(PKINIT)" in
				kdc)
					cat <<EOF >> "$${CONFIG}"
					[kdc_princ_name]
					realm=EXP:0,GeneralString:$(REALM)
					principal_name=EXP:1,SEQUENCE:kdc_principal_seq

					[kdc_principal_seq]
					name_type=EXP:0,INTEGER:1
					name_string=EXP:1,SEQUENCE:kdc_principals

					[kdc_principals]
					princ1=GeneralString:krbtgt
					princ2=GeneralString:$(REALM)
					EOF
				;;
				client)
					cat <<EOF >> "$${CONFIG}"
					[princ_name]
					realm=EXP:0,GeneralString:$(REALM)
					principal_name=EXP:1,SEQUENCE:principal_seq

					[principal_seq]
					name_type=EXP:0,INTEGER:1
					name_string=EXP:1,SEQUENCE:principals

					[principals]
					princ1=GeneralString:$(CLIENT)
					EOF
				;;
			esac
		fi
	fi
fi

if [ ! -f "$${KEY}" ]; then
	$(call message,📜,Creating Private Key $(hl)$${KEY}$(rs))
	case $(ALGORITHM) in
		ecdsa_secp*)
			openssl ecparam -genkey -name "$${CURVE}" -out "$${KEY}"
		;;
		*)
			openssl genpkey -algorithm $(ALGORITHM) -out "$${KEY}"
		;;
	esac

fi

if [ ! -f "$${REQUEST}" ]; then
	$(call message,📜,Creating Signing Request $(hl)$${REQUEST}$(rs))
	[ -z "$${HASH:-}" ] && args=() || args=("-$${HASH:-}")
	openssl req -new \
		"$${args[@]}" \
		-key "$${KEY}" \
		-config "$${CONFIG}" \
		-out "$${REQUEST}"
fi

if [ ! -f "$${CERTIFICATE}" ]; then
	$(call message,📜,Creating Certificate $(hl)$${CERTIFICATE}$(rs))
	if [[ "$${IS_CA}" == "true" ]]; then
		params=(-signkey "$${KEY}")
	else
		params=(-CA "$${CA_CERT}" -CAkey "$${CA_KEY}" -CAserial "$${CA_SERIAL}")
	fi
	[ -z "$${HASH:-}" ] && args=() || args=("-$${HASH:-}")
	openssl x509 -req \
		"$${args[@]}" \
		-days "$(REQ_DAYS)" \
		-in "$${REQUEST}" \
		-extensions v3_req \
		-extfile "$${CONFIG}" \
		$${params[@]} \
		-out "$${CERTIFICATE}"
fi

if [[ "$${IS_CA}" == "true" ]] && [[ ! -f "$${SERIAL}" ]]; then
	$(call message,📜,Creating Serial $(hl)$${SERIAL}$(rs))
	echo "01" > "$${SERIAL}"
fi

if [[ "$${IS_CA}" == "false" ]] && [[ ! -f "$${FULLCHAIN}" ]]; then
	$(call message,📜,Creating Fullchain Certificate $(hl)$${FULLCHAIN}$(rs))
	cat "$${CERTIFICATE}" "$${CA_CERT}" > "$${FULLCHAIN}"
fi

if [ ! -f "$${KEY_AND_CERT}" ]; then
	$(call message,📜,Creating Private Key and Certificate file $(hl)$${KEY_AND_CERT}$(rs))
	cat "$${KEY}" "$${CERTIFICATE}" > "$${KEY_AND_CERT}"
fi

if [[ "$${IS_CA}" == "false" ]]; then
	$(call message,🔍,Verifying CA $(hl)$${CA_CERT}$(rs) and certificate $(hl)$${CERTIFICATE}$(rs))
	openssl verify -verbose -CAfile "$${CA_CERT}" "$${CERTIFICATE}"
fi

$(call message,📜,Displaying Certificate $(hl)$${CERTIFICATE}$(rs))
openssl x509 -noout -text -in "$${CERTIFICATE}"
endef

.PHONY: algorithms
algorithms: # 📜 Displays available TLS signature algorithms
	echo "$(TLS_ALGORITHMS)" | tr ' ' '\n'

$(SSL_DIR)/%.CA.crt: # 📜 Generates a self-signed certification authority certificate
	$(call gen_cert,$@,$(@D),$(*F),true)

$(SSL_DIR)/%.crt: # 📜 Generates a self-signed certificate
	CA="$(call path,$(or $(CERT_AUTHORITY),$(AUTHORITY),$(CA),$(subst $(@F),$(*F).CA.crt,$@)))"
	$(MAKE) "$${CA}"
	$(call gen_cert,$@,$(@D),$(*F),false,$${CA})
