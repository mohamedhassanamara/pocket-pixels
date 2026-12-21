#!/bin/bash
# Runs the full gate, then commits everything: tool/commit.sh "feat: message"
cd "$(dirname "$0")/.." || exit 1
tool/check.sh || exit 1
git add -A && git commit -q -m "$1" -m "Co-Authored-By: Claude Opus 5.6 <noreply@anthropic.com>" && git log --oneline -1
