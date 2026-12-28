# https://www.gnu.org/software/make/manual/make.html

# Do not print directory changes when using recursive make commands with the variable MAKE
GNUMAKEFLAGS = --no-print-directory

# all lines of the recipe will be given to a single invocation of the shell
# rather than each line being invoked separately
.ONESHELL:

# setting ZSH or BASH as the make recipes shell
SHELL := $(firstword $(foreach s,zsh bash,$(shell command -v $(s))))

ifeq ($(SHELL),)
$(error ZSH or BASH is required, but none were found)
endif

# flags of invoked shell in make recipes
.SHELLFLAGS = -Eeu -o pipefail

# enables make recipes verbosity
ifdef VERBOSE
.SHELLFLAGS += -x
else
.SILENT:
endif

.SHELLFLAGS += -c

# the absolute path of the make directory in git subtree context
BASE_DIRECTORY			:= $(realpath $(subst Makefile,,$(lastword $(MAKEFILE_LIST))))

ifeq (,$(BASE_DIRECTORY))
override BASE_DIRECTORY	:= .
endif

# includes working copy environment variables
-include .env

# includes user defined environment files
EXTRA_ENV_FILES 		:= $(shell find . -maxdepth 1 -type f -name '.env.*')

ifneq (,$(EXTRA_ENV_FILES))
-include $(EXTRA_ENV_FILES)
endif

# shares all environment variables accross makefiles
.EXPORT_ALL_VARIABLES:

# includes makefiles filtered out with dependencies makefiles
INCLUDED_MAKEFILES		:= $(shell find ./make -type f -name '*.mk' -not -path '*/deps/*' | sort)

# list of dependencies required by the project
DEPENDENCIES			?= $(DEPS)

define resolve_dependency_depends
{ grep -Eo '^#\s+depends:\s+(.*)$$' $(BASE_DIRECTORY)/make/deps/$(1).mk || true } | sed -E 's/^#\s+depends:\s+(.*)$$/\1/g'
endef

define resolve_dependencies
function in_array() {
	local target=$$1 item
	shift
	for item in "$$@"; do
		[[ "$${item}" == "$${target}" ]] && return 0
	done
	return 1
}
toParse=($(1))
deps=()
while [ $${#toParse[@]} -gt 0 ]; do
	dep="$${toParse[1]}"
	unset 'toParse[1]'
	toParse=($${toParse[@]})
	if ! in_array "$${dep}" "$${deps[@]}"; then
		deps+=("$${dep}")
	fi
	for d in $$( $(call resolve_dependency_depends,$${dep}) ); do
		if ! in_array "$${d}" "$${deps[@]}"; then
			toParse+=("$${d}")
		fi
	done
done
echo "$${deps[@]}" | tr ' ' '\n' | sort -du
endef

# implements dependencies
ifneq (,$(DEPENDENCIES))

# list of dependencies makefiles
DEPS_MAKEFILES 			:= $(shell find ./make -type f -name '*.mk' -path '*/deps/*' | sort)

# override dependencies before the .env file exists
ifeq (,$(wildcard .env))

# adds all dependencies
ifeq (ALL,$(DEPENDENCIES))

override DEPENDENCIES 	:= $(foreach d,$(DEPS_MAKEFILES),$(subst ./make/deps/,,$(subst .mk,,$(d))))

# manage dependencies
else

# adds the compose/build dependency if a Dockerfile has been found
ifneq (,$(findstring compose,$(DEPENDENCIES)))
ifeq (,$(findstring compose/build,$(DEPENDENCIES)))
ifneq (,$(shell find . -maxdepth 2 -type f -name 'Dockerfile*'))
override DEPENDENCIES 	+= compose/build
endif
endif
endif

# resolves inter dependencies
override DEPENDENCIES 	:= $(strip $(shell $(call resolve_dependencies,$(DEPENDENCIES))))

endif
# end of manage dependencies

endif
# end of wildcard .env

# appends selected dependencies makefiles to the include list
INCLUDED_MAKEFILES		+= $(filter $(foreach dep,$(DEPENDENCIES),%/deps/$(dep).mk),$(DEPS_MAKEFILES))

endif

# initiliaze check targets
CHECK_TARGETS			:=

# includes sub makefiles from the "make" directory
-include $(INCLUDED_MAKEFILES)
