#!/bin/bash
set -euo pipefail

PROFILE_DURATION="${PROFILE_DURATION:-30}"
PROFILE_OUTPUT="${PROFILE_OUTPUT:-flamegraph.html}"
PROFILE_EVENT="${PROFILE_EVENT:-cpu}"

ASPROF="/opt/async-profiler/bin/asprof"

# Find the Java application PID automatically
JAVA_PID=$(pgrep -f 'java.*\.jar' | head -n 1)

if [ -z "$JAVA_PID" ]; then
    echo "ERROR: No running Java application found."
    exit 1
fi

echo "Found Java process with PID: $JAVA_PID"
echo "Event type: ${PROFILE_EVENT}"
echo "Profiling for ${PROFILE_DURATION}s..."
echo "Output file: /output/${PROFILE_OUTPUT}"

mkdir -p /output
$ASPROF -e "$PROFILE_EVENT" -d "$PROFILE_DURATION" -f "/output/${PROFILE_OUTPUT}" "$JAVA_PID"

echo "Profiling complete. Flamegraph saved to /output/${PROFILE_OUTPUT}"
