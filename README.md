# nerdzeu/docker-php

This repo is part of the docker enviroment for nerdz (`nerdzeu/docker`).

It contains the php-fpm configuration and expose its port (9000).

It exposes the container `/var/www/html` folder as a volume.

# Usage

Use it as part of nerdzeu/docker.

If you want to pull and run the image you can do it in the classical docker way:

```sh
docker pull nerdzeu/docker-php
docker run nerdzeu/docker-php
```

If you want to build the image:

```sh
docker build -t <name> .
```

## Checks

- `ci/check.sh`, on every pull request: hadolint and `trivy config` (the Dockerfile, not built), and the conf.d check (every directive is one PHP knows).
- `ci/image-test.sh IMAGE`: the built image has the extensions nerdz.eu needs, the production settings, php-fpm with the nerdz group, and composer.
- `ci/scan.sh IMAGE`: trivy, the image's vulnerabilities; fails on a CRITICAL one that has a fix.

All need Docker and run locally too. `.trivyignore` lists the accepted findings, each with its reason.

## Release

Push a tag `vX.Y.Z`: the Release workflow builds the image (with the latest base image and Debian's
updates), runs `ci/image-test.sh` and `ci/scan.sh`, then pushes `nerdzeu/docker-php:X.Y.Z` and `latest`.
It refuses a version already on Docker Hub. Then bump the tag in nerdzeu/docker's `docker-compose.yml`.
