# Shortcuts for the numbered scripts. `make all` runs the check, then Tasks 1 -> 5.
# macOS: make is preinstalled.  WSL/Ubuntu: sudo apt install -y make
.PHONY: all check start build deploy expose loadbalance heal test clean stop destroy

all: check start build deploy loadbalance heal

check:        ; bash scripts/00-check-env.sh
start:        ; bash scripts/01-start-cluster.sh
build:        ; bash scripts/02-build-image.sh
deploy:       ; bash scripts/03-deploy.sh
expose:       ; bash scripts/04-expose.sh
loadbalance:  ; bash scripts/05-load-balance.sh $(N)
heal:         ; bash scripts/06-self-healing.sh $(POD)
clean:        ; bash scripts/99-cleanup.sh
stop:         ; bash scripts/99-cleanup.sh --stop
destroy:      ; bash scripts/99-cleanup.sh --delete

# Unit tests of the Flask app, no Kubernetes needed.
test:
	python3 -m pip install -q -r app/requirements.txt pytest
	python3 -m pytest -q tests
