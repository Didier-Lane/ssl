# depends: docker
COMPOSE_PROJECT_NAME	?= $(shell basename $(CURDIR))

COMPOSE_FILE			?= $(shell $(resolve_compose_file))

define resolve_compose_file
find . -maxdepth 2 \
	-name 'compose*.yaml' \
	-or \( -path './compose*' -and -name '*.yaml' \) \
	| sort -d \
	| tr '\n' ':' \
	| sed 's/:$$//'
endef

# Docker container restart policy
RESTART_POLICY			?= unless-stopped

.PHONY: config
config: $(COMPOSE_CONFIG_PREREQUISITES) # 🐋 Renders the Docker Compose file
	docker compose config $(COMPOSE_CONFIG_ARGS)

.PHONY: up
up: $(COMPOSE_UP_PREREQUISITES) # 🐋 Runs The Docker container(s)
	docker compose up --detach $(COMPOSE_UP_ARGS)

.PHONY: down
down: $(COMPOSE_DOWN_PREREQUISITES) # 🐋 Stops and removes Docker container(s)
	docker compose down $(COMPOSE_DOWN_ARGS) $(ARGS)

.PHONY: destroy
destroy: # 🐋 Stops and removes The Docker container(s) and volume(s)
	$(MAKE) down ARGS=--volumes
