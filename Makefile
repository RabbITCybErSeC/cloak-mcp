SHELL := /bin/bash

.PHONY: preflight docker-build docker-build-nocache docker-up docker-down docker-logs
.PHONY: container-build container-run container-stop container-logs container run

preflight:
	./scripts/preflight.sh

docker-build:
	./scripts/docker-build.sh

docker-build-nocache:
	./scripts/docker-build.sh --no-cache

docker-up:
	./scripts/docker-up.sh

docker-down:
	./scripts/docker-down.sh

docker-logs:
	./scripts/docker-logs.sh

container-build:
	./scripts/container-build.sh

container-run:
	./scripts/container-run.sh

container run: container-run

container-stop:
	./scripts/container-stop.sh

container-logs:
	./scripts/container-logs.sh
