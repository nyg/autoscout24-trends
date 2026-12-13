.PHONY: check-env install build install-service uninstall-service crawl status logs

APP := autoscout24-trends
FRONTEND := $(APP)-frontend
CRAWLER := $(APP)-crawler
UNITS := $(FRONTEND).service $(CRAWLER).service $(CRAWLER).timer
CONFIG_HOME := $(or $(XDG_CONFIG_HOME),$(HOME)/.config)
DATA_HOME := $(or $(XDG_DATA_HOME),$(HOME)/.local/share)
STATE_HOME := $(or $(XDG_STATE_HOME),$(HOME)/.local/state)
UNIT_DIR := $(CONFIG_HOME)/systemd/user
ENV_FILE := $(CONFIG_HOME)/$(APP)/env
# A % in a unit file starts a systemd specifier.
UNIT_PATH := $(subst %,%%,$(PATH))

check-env:
	@test -f $(ENV_FILE) || { echo "Create $(ENV_FILE) first, from crawler/.env.example"; exit 1; }

install:
	cd crawler && uv sync --no-managed-python
	cd frontend && pnpm install --frozen-lockfile

build: install
	cd frontend && pnpm build

install-service: check-env build
	mkdir -p $(UNIT_DIR)
	for unit in $(UNITS); do \
		sed -e 's|@CHECKOUT@|$(CURDIR)|g' -e 's|@PATH@|$(UNIT_PATH)|g' \
			-e 's|@CONFIG_HOME@|$(CONFIG_HOME)|g' -e 's|@DATA_HOME@|$(DATA_HOME)|g' -e 's|@STATE_HOME@|$(STATE_HOME)|g' \
			deploy/$$unit > $(UNIT_DIR)/$$unit || exit 1; \
	done
	systemctl --user daemon-reload
	systemctl --user enable $(FRONTEND).service $(CRAWLER).timer
	systemctl --user restart $(FRONTEND).service
# Restarting the timer makes systemd 252 (Debian 12) start a crawl at once. daemon-reload already applies changes to it.
	systemctl --user start $(CRAWLER).timer
	loginctl enable-linger

uninstall-service:
	systemctl --user disable --now $(FRONTEND).service $(CRAWLER).timer
	systemctl --user stop $(CRAWLER).service
	rm -f $(addprefix $(UNIT_DIR)/,$(UNITS))
	systemctl --user daemon-reload

crawl:
	systemctl --user start --no-block $(CRAWLER).service

status:
	-systemctl --user status $(FRONTEND).service $(CRAWLER).service $(CRAWLER).timer

logs:
	journalctl --user -u $(FRONTEND) -u $(CRAWLER) -f
