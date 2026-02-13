#!/bin/bash
set -euo pipefail

# Start the Java application in the background
java -jar /app/app.jar &
JAVA_PID=$!

echo "Waiting 2s for the application to start..."
sleep 2

# Run the profiler
/opt/async-profiler/profile.sh

# Stop the Java application
kill "$JAVA_PID" 2>/dev/null || true
wait "$JAVA_PID" 2>/dev/null || true
