#!/bin/bash
# Gate for every commit: format, analyze and the full test suite.
# Run only one at a time: two `flutter test` runs share build files.
cd "$(dirname "$0")/.." || exit 1
log=$(mktemp -d)
dart format lib test >/dev/null
flutter analyze >"$log/analyze" 2>&1 & a=$!
flutter test --concurrency=10 >"$log/test" 2>&1 & t=$!
wait $a; ra=$?
wait $t; rt=$?
tail -3 "$log/analyze"
if [ $ra -ne 0 ]; then grep -E "error •|warning •|info •" "$log/analyze" | head -20; fi
tail -1 "$log/test"
if [ $rt -ne 0 ]; then
  sed -n '/^Failing tests:/,$p' "$log/test" | cut -c1-240 | head -30
  grep -a -A12 -E 'EXCEPTION CAUGHT|Expected:' "$log/test" | head -60
fi
[ $ra -eq 0 ] && [ $rt -eq 0 ] && echo "CHECK OK" || { echo "CHECK FAILED"; exit 1; }
