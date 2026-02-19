#!/bin/bash
set -euo pipefail

PROFILE_DURATION="${PROFILE_DURATION:-30}"
PROFILE_EVENT="${PROFILE_EVENT:-cpu}"
PROFILE_INTERVAL="${PROFILE_INTERVAL:-300}"
PROFILE_MAX_FILES="${PROFILE_MAX_FILES:-10}"

ASPROF="/opt/async-profiler/bin/asprof"
OUTPUT_DIR="/output"

mkdir -p "$OUTPUT_DIR"

rotate_files() {
    local count
    count=$(find "$OUTPUT_DIR" -maxdepth 1 -name 'flamegraph-*.html' | wc -l)
    if [ "$count" -ge "$PROFILE_MAX_FILES" ]; then
        local to_delete=$((count - PROFILE_MAX_FILES + 1))
        find "$OUTPUT_DIR" -maxdepth 1 -name 'flamegraph-*.html' -printf '%T+ %p\n' \
            | sort | head -n "$to_delete" | awk '{print $2}' | xargs rm -f
        echo "Rotated: removed $to_delete oldest file(s), keeping last $PROFILE_MAX_FILES"
    fi
}

echo "=== Async-profiler scheduled job ==="
echo "Event: ${PROFILE_EVENT}"
echo "Duration: ${PROFILE_DURATION}s"
echo "Interval: ${PROFILE_INTERVAL}s"
echo "Max files: ${PROFILE_MAX_FILES}"
echo "===================================="

while true; do
    JAVA_PID=$(pgrep -f 'java.*\.jar' | head -n 1 || true)

    if [ -z "$JAVA_PID" ]; then
        echo "[profiler] No running Java application found. Retrying in ${PROFILE_INTERVAL}s..."
        sleep "$PROFILE_INTERVAL"
        continue
    fi

    TIMESTAMP=$(date +%Y%m%d-%H%M%S)
    FILENAME="flamegraph-${TIMESTAMP}.html"

    echo "[profiler] Profiling PID $JAVA_PID for ${PROFILE_DURATION}s (event: ${PROFILE_EVENT})..."
    $ASPROF -e "$PROFILE_EVENT" -d "$PROFILE_DURATION" -f "${OUTPUT_DIR}/${FILENAME}" "$JAVA_PID" || {
        echo "[profiler] Profiling failed. Retrying in ${PROFILE_INTERVAL}s..."
        sleep "$PROFILE_INTERVAL"
        continue
    }

    echo "[profiler] Saved ${OUTPUT_DIR}/${FILENAME}"
    rotate_files

    echo "[profiler] Next run in ${PROFILE_INTERVAL}s..."
    sleep "$PROFILE_INTERVAL"
done
