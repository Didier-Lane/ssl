.DEFAULT_GOAL := __default__

.DEFAULT: .env
	$(MAKE) $(.DEFAULT_GOAL)

.PHONY: __default__
__default__:
	$(MAKE) $(DEFAULTS) help
