.PHONY: build
build: # 🐋 Builds The Docker image(s)
	docker compose build $(ARGS)
