#!/usr/bin/env bash
# The test of a built image, before the release pushes it. Also runnable locally:
#
#   docker build -t docker-php-local . && ci/image-test.sh docker-php-local
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."
image=${1:?usage: ci/image-test.sh IMAGE}

step() { printf '\n\033[1;32m==> %s\033[0m\n' "$*"; }

# what nerdz.eu needs (composer.lock's platform and its packages), and what this
# Dockerfile installs
extensions="apcu curl dom filter gd gettext iconv json libxml mbstring openssl pcre pdo pdo_pgsql pgsql session simplexml sockets"

step "extensions, settings, php-fpm, composer ($image)"
docker run --rm -e EXTENSIONS="$extensions" "$image" sh -euc '
missing=""
for e in $EXTENSIONS; do
    php -r "exit(extension_loaded(\"$e\") ? 0 : 1);" || missing="$missing $e"
done
[ -z "$missing" ] || { echo "missing extensions:$missing"; exit 1; }
[ "$(php -r "echo ini_get(\"display_errors\");")" = "" ] || [ "$(php -r "echo ini_get(\"display_errors\");")" = "0" ] \
    || { echo "display_errors is on: conf.d/zz-nerdz.ini not applied"; exit 1; }
php-fpm -t 2>&1 | tail -n1
php-fpm -tt 2>&1 | grep -q "pm.max_children = 10$" || { echo "conf.d/zz-nerdz-fpm.conf not applied"; exit 1; }
grep -rq "^group = nerdz" /usr/local/etc/php-fpm.d || { echo "php-fpm does not run with the nerdz group"; exit 1; }
id -nG www-data | grep -qw nerdz || { echo "www-data is not in the nerdz group"; exit 1; }
composer --version
'
echo "ok"
