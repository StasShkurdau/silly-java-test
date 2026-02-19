#!/bin/bash
set -euo pipefail

# Start the profiler scheduler in the background
/opt/async-profiler/profile.sh &
PROFILER_PID=$!

# Graceful shutdown: stop profiler when the Java app exits
cleanup() {
    echo "Stopping profiler scheduler..."
    kill "$PROFILER_PID" 2>/dev/null || true
    wait "$PROFILER_PID" 2>/dev/null || true
}
trap cleanup EXIT

echo "Waiting 2s before starting profiler schedule..."
sleep 2

# Run the Java application in the foreground
exec java -jar /app/app.jar
