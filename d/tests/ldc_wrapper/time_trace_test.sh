#!/bin/bash
# Tests that ldc_wrapper.sh gets the --ftime-trace profile through stdout: ldc2 writes a profile file with one
# write(), which fails above 2 GiB, while its stdout path has no limit. The stub compiler fails like that.
#
# Usage: time_trace_test.sh <path to ldc_wrapper.sh>

set -u -o pipefail

wrapper=$(realpath "$1")
cd "${TEST_TMPDIR:-$(mktemp -d)}"

# Writes the profile to stdout for --ftime-trace-file=-, and fails for a file path, as ldc2 does for a big one.
cat > fake_ldc2 <<'STUB'
#!/bin/bash
for arg; do
    case "$arg" in
        --ftime-trace-file=-) printf '%s\n' '{' '"traceEvents": [' '{"name": "CTFE func: f"}' ']' '}' ;;
        --ftime-trace-file=*) echo "Error writing --ftime-trace profile: could not open '   '" >&2; exit 1 ;;
    esac
done
echo "compiler output"
STUB
chmod +x fake_ldc2

failures=0
mkdir -p out

if ! LDC2_REAL="$PWD/fake_ldc2" bash "$wrapper" --ftime-trace --ftime-trace-file=out/lib.time-trace -of=out/lib.a \
        > log 2>&1; then
    echo "FAIL the wrapper failed with a profile requested:"; cat log
    failures=$((failures + 1))
elif ! grep -qx '{"name": "CTFE func: f"}' out/lib.time-trace; then
    echo "FAIL the profile file does not hold the profile:"; cat out/lib.time-trace
    failures=$((failures + 1))
fi

# Without a profile, the compiler's stdout still reaches the action's stdout. The wrapper's tee runs
# asynchronously and can write after the wrapper exits; $(...) waits for it to close the pipe.
if ! out=$(LDC2_REAL="$PWD/fake_ldc2" bash "$wrapper" -of=out/lib.a 2>&1) || ! grep -qx "compiler output" <<< "$out"; then
    echo "FAIL compiler stdout is lost without a profile:"; echo "$out"
    failures=$((failures + 1))
fi

exit $((failures > 0))
