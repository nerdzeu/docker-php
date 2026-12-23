FROM php:8.6.0-fpm
LABEL maintainer="Paolo Galeone <nessuno@nerdz.eu>"

# upgrade: the security updates Debian published after the base image was built
# hadolint ignore=DL3008
RUN apt-get update && apt-get upgrade -y && apt-get install -y --no-install-recommends \
        libfreetype6-dev \
        libjpeg62-turbo-dev \
        libpng-dev \
        libcurl4-openssl-dev \
        libonig-dev \
        libpq-dev \
        libtool \
        git \
        unzip \
    && rm -rf /var/lib/apt/lists/*

RUN docker-php-ext-configure gd --with-freetype --with-jpeg \
    && docker-php-ext-install -j$(nproc) \
    gd \
    curl \
    sockets \
    gettext \
    mbstring \
    pgsql \
    pdo_pgsql

# pecl is gone from the PHP 8.6 images: PIE installs extensions instead.
# apcu has no release that builds on PHP 8.6 yet (5.1.28 fails on the new
# php_verror() signature), so take a pinned commit of its development branch;
# move to a release once one supports 8.6.
COPY --from=ghcr.io/php/pie:bin /pie /usr/bin/pie
RUN pie install apcu/apcu:dev-master#5f76aa6322da038885e4eeb2b59f9708a4266206

# Composer, to install the site's dependencies with this PHP:
#   docker compose run --rm --no-deps -w /srv/http/nerdz.eu php composer install --no-dev
COPY --from=composer:2 /usr/bin/composer /usr/bin/composer

# Create a group with a well-known id to work correctly with volumes
# and add the correct user to the group.
# Change the php-fpm process group to be this shared group
RUN groupadd -g 7777 nerdz && \
        gpasswd -a www-data nerdz
RUN grep -rlZ "group = www-data" /usr/local/etc/php-fpm.d | \
        xargs -0 -l sed -i -e 's/group = www-data/group = nerdz/g'

# Production error handling: log errors (to docker logs), never display them
COPY conf.d/zz-nerdz.ini /usr/local/etc/php/conf.d/zz-nerdz.ini

# The size of the php-fpm pool
COPY conf.d/zz-nerdz-fpm.conf /usr/local/etc/php-fpm.d/zz-nerdz.conf
