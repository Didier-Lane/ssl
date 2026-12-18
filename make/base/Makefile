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

# appends the host dependency to the list if not present
ifeq (,$(findstring host,$(DEPENDENCIES)))
override DEPENDENCIES 	+= host
endif

# appends the dockerhub dependency to the list for compose if not present
ifneq (,$(findstring compose,$(DEPENDENCIES)))
ifeq (,$(findstring dockerhub,$(DEPENDENCIES)))
override DEPENDENCIES 	+= dockerhub
endif
# appends the compose/build.mk makefile if a Dockerfile has been found
ifneq (,$(shell find . -maxdepth 2 -type f -name 'Dockerfile*'))
override DEPENDENCIES 	+= compose/build
endif
endif

# appends the jq dependency to the list for github or dockerhub if not present
ifneq (,$(firstword $(filter dockerhub github,$(DEPENDENCIES))))
ifeq (,$(findstring jq,$(DEPENDENCIES)))
override DEPENDENCIES 	+= jq
endif
endif

# appends the github dependency to the list for jq or yq if not present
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
