#!/bin/bash
# Retired: tools/run-tests-fast.sh runs the same tests with the same
# directives (see its header); "--mem=valgrind" keeps the memory checks of
# this script (valgrind for every VALGRIND* case).
exec "$(dirname "$0")/run-tests-fast.sh" --mem=valgrind "$@"
