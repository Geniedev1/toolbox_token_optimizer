#!/usr/bin/env bash
# Chạy check sau khi sửa code. --fast = compile/lint nhanh; mặc định = full test.
set -uo pipefail

FAST=0
[ "${1:-}" = "--fast" ] && FAST=1

run() { echo ">> $1"; shift; "$@" || { echo "Check FAILED (exit $?)"; exit 1; }; }

echo "Running agent checks (fast=$FAST)..."

if [ -f pom.xml ]; then
  if [ "$FAST" = "1" ]; then run "mvn compile" mvn -q -DskipTests compile
  else run "mvn test" mvn test; fi
elif [ -f build.gradle ] || [ -f build.gradle.kts ]; then
  if [ "$FAST" = "1" ]; then run "gradle compileJava" ./gradlew compileJava
  else run "gradle test" ./gradlew test; fi
elif [ -f package.json ]; then
  if [ "$FAST" = "1" ]; then run "npm lint" npm run lint --if-present
  else run "npm test" npm test; fi
else
  echo "No known build/test command detected."
  echo "Configure .agent/scripts/agent-check.sh for this project."
  exit 0
fi

echo "Agent check completed."
