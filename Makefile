NO_DIR = --no-print-directory
MAKE := $(MAKE) $(NO_DIR)
# MAKE := $(MAKE) -j $(NO_DIR)
NAME = ft_transcendance

PROJECT := srcs
COMPOSE := docker compose -f srcs/compose.yml -p $(PROJECT)
COMPOSE_MON := $(COMPOSE) --profile monitoring
BUILT_IMAGES := api-gateway:local frontend-builder:local

USER = $(shell whoami)

all:
	@$(MAKE) $(NAME)

rebuild:
	@$(MAKE) network
	$(COMPOSE) up -d --build --force-recreate --remove-orphans
	@$(MAKE) print-url

$(NAME):
	@$(MAKE) network
	$(COMPOSE) up -d --remove-orphans
	@$(MAKE) print-url

build-all:
	@$(MAKE) $(NAME)
	@$(MAKE) build-ObjectStorage
	@$(MAKE) build-Backend-Auth-Service
	@$(MAKE) build-Backend-Messaging-Service
	@$(MAKE) build-Backend-Lesson
	@$(MAKE) build-Backend-Exam
	@$(MAKE) print-url

build_parallel: all build-ObjectStorage build-Backend-Lesson build-Backend-Auth-Service build-Backend-Messaging-Service build-Backend-Exam print-url

quick:
	$(MAKE) build_parallel -j$(shell grep -c processor /proc/cpuinfo) -l 1.75


build-ObjectStorage:
	cd ../ObjectStorage && $(MAKE) env all

build-Backend-Lesson:
	cd ../Backend-Lesson && $(MAKE) all

build-Backend-Auth-Service:
	cd ../Backend_Auth-Service && $(MAKE) env all

build-Backend-Messaging-Service:
	cd ../Backend-Messaging-Service && docker compose -f compose.yml up -d --build --force-recreate --remove-orphans

build-Backend-User-Service:
	cd ../Backend-User-Service && $(MAKE) all

build-Backend-Exam:
	cd ../exam && ${MAKE}

env:
	@chmod +x ./setup_env.sh
	@./setup_env.sh

network:
	docker network create public-network || true
	docker network create --internal api-network || true
	docker network create --internal monitoring-network || true

print-url:
	@echo "\nURL : https://$(shell hostname):4443/ \n"

up: network
	$(COMPOSE) up -d
	
down:
	$(COMPOSE) down

down-v:
	$(COMPOSE) down -v

reload-config:
	$(COMPOSE) up -d --force-recreate api-gateway
	$(COMPOSE) exec nginx nginx -s reload

monitoring:
	cd srcs/nginx/ && ./use_monitoring.sh yes

no-monitoring:
	cd srcs/nginx/ && ./use_monitoring.sh no

up-monitoring: network
	cp srcs/prometheus.template.yml srcs/prometheus.yml
	@$(MAKE) monitoring
	$(COMPOSE_MON) up -d --force-recreate --remove-orphans

down-monitoring:
	@$(MAKE) no-monitoring
	@$(MAKE) reload-config || true
	$(COMPOSE_MON) down

down-v-monitoring:
	@$(MAKE) no-monitoring
	@$(MAKE) reload-config || true
	$(COMPOSE_MON) down -v

ls: list
list:
	@docker ps --filter label=com.docker.compose.project=$(PROJECT)

status:
	@docker ps --filter label=com.docker.compose.project=$(PROJECT)

status-all:
	@docker ps -a --filter label=com.docker.compose.project=$(PROJECT)

stop:
	@$(COMPOSE) stop

stop-all: stop

clean:
	@$(COMPOSE) rm -f
	@docker image rm -f $(BUILT_IMAGES) 2>/dev/null || true

clean-all: clean

clean-all-volumes:
	@docker volume ls -q --filter label=com.docker.compose.project=$(PROJECT) | xargs -r docker volume rm || true

reset:
	@$(MAKE) stop || true
	@$(MAKE) down || true
	@$(MAKE) clean-all || true
	@$(MAKE) clean-all-volumes || true

fclean:
	@$(MAKE) down-v
	@$(MAKE) clean-all
	@$(MAKE) clean-all-volumes

re:
	@$(MAKE) fclean
	@$(MAKE) all

debug-print:
	@ls -Al -R --color=auto --ignore=.git

.PHONY : all clean clean-all clean-all-volumes fclean re debug debug-print \
         stop stop-all down down-v reset list status status-all
