# https://hub.docker.com/r/docker/dockerfile
DOCKERFILE_REPOSITORY	:= docker/dockerfile
DOCKERFILE_VERSION		?= 1.29.0
DOCKERFILE_DIGEST		?= sha256:5ced2b5924f16646d161345ccad27201d92ad077c3037ad9eff7b630528fbf12

# https://docs.docker.com/build/buildkit/frontend/
BUILDKIT_SYNTAX			:= $(DOCKERFILE_REPOSITORY):$(DOCKERFILE_VERSION)@$(DOCKERFILE_DIGEST)

# Ensure BuildKit is enabled for Docker Engine version earlier than 23.0
# https://docs.docker.com/build/buildkit/#getting-started
DOCKER_BUILDKIT 		:= 1

# https://docs.docker.com/build/building/variables/#buildkit_progress
BUILDKIT_PROGRESS		?= auto

# Docker container restart policy
RESTART_POLICY			?= unless-stopped

.PHONY: docker/check
docker/check:
	$(call dockerhub_check_version,$(DOCKERFILE_REPOSITORY),$(DOCKERFILE_VERSION))

.PHONY: config
config: # 🐋 Renders the Docker Compose file
	docker compose config

.PHONY: up
up: # 🐋 Runs The Docker container(s)
	docker compose up --detach

.PHONY: down
down: # 🐋 Stops and removes Docker container(s)
	docker compose down $(ARGS)

.PHONY: destroy
destroy: # 🐋 Stops and removes The Docker container(s) and volume(s)
	$(MAKE) down ARGS=--volumes
