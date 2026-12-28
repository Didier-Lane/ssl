ifndef OS
OS					!= uname -s | tr "[:upper:]" "[:lower:]"
endif

ifndef ARCH
ARCH				!= uname -m
endif

ifndef NPROC
NPROC				!= nproc
endif

ifeq (x86_64,$(ARCH))
override	ARCH	= amd64
endif

BIN_DIR				?= ~/.local/bin

ifneq (,$(findstring ~,$(BIN_DIR)))
override BIN_DIR	:= $(call path,$(BIN_DIR))
endif

define host_os_capitalized
echo "$(OS)" | sed "s/./\U&/"
endef

define host_architecture_bits
echo "$(ARCH)" | grep -o "64" || echo "32"
endef

$(BIN_DIR):
	mkdir -p "$(BIN_DIR)"
