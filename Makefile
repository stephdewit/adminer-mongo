namespace = stephdewit
image = adminer-mongo
VERSION ?= $(shell sed -n 's/^FROM adminer:\([0-9][0-9.]*\)[@ ].*/\1/p' Dockerfile)

.PHONY: build test push check-version

build: check-version
	docker build . \
		-t $(namespace)/$(image):$(VERSION) \
		-t $(namespace)/$(image):latest

test: build
	scripts/smoke-test.sh $(namespace)/$(image):$(VERSION)

push: check-version
	docker push $(namespace)/$(image):$(VERSION)
	docker push $(namespace)/$(image):latest

check-version:
ifndef VERSION
	$(error VERSION is undefined)
endif
