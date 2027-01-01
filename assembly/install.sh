#!/usr/bin/env bash
# Install what the programs in this folder need. Add --yes to skip the question.
exec "$(dirname "${BASH_SOURCE[0]}")/../install.sh" "$@" assembly
