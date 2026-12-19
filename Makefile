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

# implements dependencies
ifneq (,$(DEPENDENCIES))

# list of dependencies makefiles
DEPS_MAKEFILES 			:= $(shell find ./make -type f -name '*.mk' -path '*/deps/*')

# adds the host dependency
ifeq (,$(findstring host,$(DEPENDENCIES)))
override DEPENDENCIES 	+= host
endif

# rules applied if the compose dependency is present
ifneq (,$(findstring compose,$(DEPENDENCIES)))
# adds the compose/build dependency if a Dockerfile has been found
ifeq (,$(findstring compose/build,$(DEPENDENCIES)))
ifneq (,$(shell find . -maxdepth 2 -type f -name 'Dockerfile*'))
override DEPENDENCIES 	+= compose/build
endif
endif
# adds the docker dependency
ifeq (,$(findstring docker,$(DEPENDENCIES)))
override DEPENDENCIES 	+= docker
endif
endif

# adds the dockerhub dependency for docker or compose
ifneq (,$(firstword $(filter docker compose,$(DEPENDENCIES))))
ifeq (,$(findstring dockerhub,$(DEPENDENCIES)))
override DEPENDENCIES 	+= dockerhub
endif
endif

# adds the jq dependency for github or dockerhub
ifneq (,$(firstword $(filter dockerhub github,$(DEPENDENCIES))))
ifeq (,$(findstring jq,$(DEPENDENCIES)))
override DEPENDENCIES 	+= jq
endif
endif

# adds the github dependency for jq or yq
ifneq (,$(firstword $(filter jq yq,$(DEPENDENCIES))))
ifeq (,$(findstring github,$(DEPENDENCIES)))
override DEPENDENCIES 	+= github
endif
endif

# appends selected dependencies makefiles to the include list
INCLUDED_MAKEFILES		+= $(filter $(foreach dep,$(DEPENDENCIES),%/deps/$(dep).mk),$(DEPS_MAKEFILES))

endif

# includes sub makefiles from the "make" directory
-include $(INCLUDED_MAKEFILES)
