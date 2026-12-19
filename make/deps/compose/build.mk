.PHONY: build
build: $(COMPOSE_BUILD_PREREQUISITES) # 🐋 Builds The Docker image(s)
	docker compose build $(ARGS)
