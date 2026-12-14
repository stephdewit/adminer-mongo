FROM adminer:6.3.2@sha256:e015fdd6b4fbe785851f034c5fa1455faa44cfea66904580cc101a9a24b918e1

USER root

# renovate: datasource=github-releases depName=mongodb/mongo-php-driver
ARG MONGODB_EXT_VERSION=2.5.10

# PHP 8.6 no longer ships pecl: build the extension from its release tarball,
# then keep only the shared libraries it links against, like the base image.
RUN set -x \
&&	apk add --no-cache --virtual .build-deps $PHPIZE_DEPS openssl-dev \
&&	mkdir /tmp/mongodb \
&&	curl -fsSL "https://github.com/mongodb/mongo-php-driver/releases/download/$MONGODB_EXT_VERSION/mongodb-$MONGODB_EXT_VERSION.tgz" \
		| tar xz -C /tmp/mongodb --strip-components=1 \
&&	docker-php-ext-install /tmp/mongodb \
&&	rm -rf /tmp/mongodb \
&&	runDeps="$( \
		scanelf --needed --nobanner --format '%n#p' --recursive /usr/local/lib/php/extensions \
			| tr ',' '\n' \
			| sort -u \
			| awk 'system("[ -e /usr/local/lib/" $1 " ]") == 0 { next } { print "so:" $1 }' \
	)" \
&&	apk add --no-cache --virtual .mongodb-rundeps $runDeps \
&&	apk del --no-network .build-deps

# The base image has the driver's source (plugins/drivers/mongo.php), which only
# runs with a development build of Adminer: replace it with the build that
# matches the released adminer.php.
RUN	curl -fsSL "https://www.adminer.org/static/download/$ADMINER_VERSION/drivers/mongo.php" \
		-o plugins/drivers/mongo.php

# ADMINER_PLUGINS cannot load a driver: this file does, ahead of any plugin
# ADMINER_PLUGINS enables.
COPY --chown=adminer:adminer driver-mongo.php plugins-enabled/000-driver-mongo.php

USER adminer
