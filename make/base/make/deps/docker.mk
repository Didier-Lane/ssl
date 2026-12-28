# depends: host jq check dockerhub
# https://hub.docker.com/r/docker/dockerfile
DOCKERFILE_REPOSITORY	:= docker/dockerfile
DOCKERFILE_VERSION		:= 1.29.0
DOCKERFILE_DIGEST		:= sha256:5ced2b5924f16646d161345ccad27201d92ad077c3037ad9eff7b630528fbf12

CHECK_TARGETS 			+= docker/check

# https://docs.docker.com/build/buildkit/frontend/
BUILDKIT_SYNTAX			:= $(DOCKERFILE_REPOSITORY):$(DOCKERFILE_VERSION)@$(DOCKERFILE_DIGEST)

# Ensure BuildKit is enabled for Docker Engine version earlier than 23.0
# https://docs.docker.com/build/buildkit/#getting-started
DOCKER_BUILDKIT 		:= 1

# https://docs.docker.com/build/building/variables/#buildkit_progress
BUILDKIT_PROGRESS		?= auto

.PHONY: docker/check
docker/check: jq $(DOCKER_CHECK_PREREQUISITES)
	$(call dockerhub_check_version,$(DOCKERFILE_REPOSITORY),$(DOCKERFILE_VERSION))
