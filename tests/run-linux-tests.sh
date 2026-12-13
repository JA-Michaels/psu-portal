#!/usr/bin/env bash
# Run from a psu-portal checkout; logs stay outside the repository by default.
set -euo pipefail
repo="$(cd "${1:-.}" && pwd)"
logs="${2:-$HOME/ada-pal-test-logs}"
mkdir -p "$logs"
logs="$(cd "$logs" && pwd)"
cd "$repo"
git rev-parse HEAD > "$logs/revision.txt"
git status --short > "$logs/status.txt"
git diff > "$logs/working-tree.diff"
export PORTAL_PORT=null
(cd tests; rm -f ./bin/test_runner; alr -n build 2>&1 | tee "$logs/null-build.log"
 PORTAL_TEST_SUITE=unit ./bin/test_runner 2>&1 | tee "$logs/null-unit.log"
 PORTAL_TEST_SUITE=integration ./bin/test_runner 2>&1 | tee "$logs/null-integration.log")
export PORTAL_PORT=x11
(cd tests; rm -f ./bin/test_runner; alr -n build 2>&1 | tee "$logs/x11-build.log"
 PORTAL_TEST_SUITE=unit ./bin/test_runner 2>&1 | tee "$logs/x11-unit.log"
 for layout in us fr; do
   PORTAL_TEST_SUITE=integration PORTAL_TEST_X11_INPUT=1 \
   PORTAL_TEST_X11_LAYOUT="$layout" PORTAL_TEST_X11_SCALE=150 \
   timeout 120s xvfb-run -a -s '-screen 0 1280x1024x24 -noreset' \
     sh -ec 'setxkbmap -layout "$PORTAL_TEST_X11_LAYOUT"; printf "Xft.dpi: 144\n" | xrdb -retain -merge; ./bin/test_runner' \
     2>&1 | tee "$logs/x11-integration-$layout.log"
 done
 PORTAL_TEST_SUITE=unsupported-format timeout 30s xvfb-run -a \
   -s '-screen 0 1280x1024x16 -noreset' ./bin/test_runner \
   2>&1 | tee "$logs/x11-unsupported-format.log")
echo "Linux test commands completed. Review AUnit results in $logs; Windows validation is separate."
