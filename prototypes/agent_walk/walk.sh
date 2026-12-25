#!/bin/sh
# PROTOTYPE. Usage: ./walk.sh <flick folder> <port> <run name> [model]
# The Flick copy must be a scratch one: every run resets its database.
cd "$(dirname "$0")" && exec mix run --no-start walk.exs "$@"
