#!/usr/bin/env bash
# The checks the CI runs, also runnable locally (needs Docker). Exits non-zero on the first failure.
#
#   ci/check.sh
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."

step() { printf '\n\033[1;32m==> %s\033[0m\n' "$*"; }

step "Dockerfile: hadolint (errors)"
docker run --rm -i hadolint/hadolint:v2.17.0 hadolint --failure-threshold error - < Dockerfile
echo "ok"

# the PHP of the image this Dockerfile builds on
image=$(awk 'toupper($1) == "FROM" { print $2; exit }' Dockerfile)

step "conf.d: every file parses, and every directive is one $image knows"
docker run --rm -v "$PWD/conf.d:/conf.d:ro" "$image" php -r '
$failed = false;
foreach (glob("/conf.d/*.ini") as $file) {
    $settings = @parse_ini_file($file, false, INI_SCANNER_RAW);
    if ($settings === false) {
        fwrite(STDERR, basename($file).": does not parse: ".(error_get_last()["message"] ?? "")."\n");
        $failed = true;
        continue;
    }
    foreach (array_keys($settings) as $directive) {
        if (ini_get($directive) === false) {
            fwrite(STDERR, basename($file).": unknown directive {$directive}\n");
            $failed = true;
        }
    }
}
exit($failed ? 1 : 0);'
echo "ok"

# Dockerfile best practices, without building (images are built only on release)
step "Dockerfile: trivy config"
ci/trivy-config.sh
