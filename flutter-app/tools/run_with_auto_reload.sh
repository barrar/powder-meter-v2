#!/bin/bash

# Script to run Flutter with auto reload in one terminal
# Runs the file watcher in the background with output to the same terminal
# 
# Usage: ./run_with_auto_reload.sh [device-id]
# Example: ./run_with_auto_reload.sh 00008130-000E354424C1401C

# Parse device parameter if provided
DEVICE_ID=$1
FLUTTER_ARGS="--debug --hot"

# Generate unique PID file name
if [ -z "$DEVICE_ID" ]; then
  # No device specified, use process ID for uniqueness
  PID_FILE="/tmp/flutter-app-$$.pid"
  echo "No device specified, using PID file: $PID_FILE"
else
  # Device specified, use device ID in filename and add to flutter args
  # Replace problematic characters in device ID for filename
  SAFE_DEVICE_ID=$(echo "$DEVICE_ID" | tr ':/' '--')
  PID_FILE="/tmp/flutter-app-$SAFE_DEVICE_ID.pid"
  FLUTTER_ARGS="$FLUTTER_ARGS --device-id=$DEVICE_ID"
  echo "Running on device: $DEVICE_ID"
  echo "Using PID file: $PID_FILE"
fi

# Stop any existing Flutter process and clean up for THIS instance only
function cleanup_existing() {
  echo "Checking for existing Flutter process for this instance..."
  
  # Clean up existing PID file if it exists
  if [ -f "$PID_FILE" ]; then
    echo "Found existing PID file, stopping Flutter process..."
    if kill -0 $(cat "$PID_FILE") 2>/dev/null; then
      kill $(cat "$PID_FILE")
      echo "Stopped existing Flutter process"
    else
      echo "PID file exists but process is not running"
    fi
    rm -f "$PID_FILE"
  fi
}

# Run cleanup for this instance
cleanup_existing

echo "Starting Flutter with auto reload..."

# Setup trap to clean up when the script is terminated
# Use single quotes to delay variable expansion until trap execution
trap 'echo "Stopping Flutter and watcher..."; kill -9 "$FLUTTER_PID" "$WATCHER_PID" 2>/dev/null; rm -f "$PID_FILE"; exit' INT TERM EXIT

# Start the watcher in the background (it will wait for the Flutter PID file)
dart tools/auto_reload_watcher.dart --wait --pid-file="$PID_FILE" &
WATCHER_PID=$!

# Start Flutter in the foreground so that key inputs (e.g., 'r'/'R') are forwarded
flutter run $FLUTTER_ARGS --pid-file="$PID_FILE"
FLUTTER_EXIT_CODE=$?

# After Flutter exits, stop the watcher and clean up
kill -9 "$WATCHER_PID" 2>/dev/null
rm -f "$PID_FILE"

exit $FLUTTER_EXIT_CODE