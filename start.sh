#!/bin/bash
set -e

echo "==================================="
echo " OpenVINO Retail Self-Checkout AI"
echo " Device : ${DEVICE:-CPU}"
echo " Input  : ${INPUT:-auto}"
echo "==================================="

DEVICE="${DEVICE:-CPU}"
INPUT="${INPUT:-auto}"
FALLBACK_VIDEO="${FALLBACK_VIDEO:-automated-small.mp4}"

# Decide whether the OpenCV popup window can be shown.
# The app crashes with "Can't initialize GTK backend" if it tries to open a
# window without a usable X display, so fall back to headless (--no-gui) when
# no display is available (e.g. headless server). A real display (live demo
# with the host X11 socket mounted) keeps the GUI window enabled.
GUI_FLAG="--no-gui"
detect_display() {
  [ -n "$DISPLAY" ] || return 1

  # Local display (":0", "unix:0", "host:0.0") -> require its X11 socket.
  local dnum="${DISPLAY##*:}"; dnum="${dnum%%.*}"
  local host_part="${DISPLAY%%:*}"
  if [ -S "/tmp/.X11-unix/X${dnum}" ]; then
    return 0
  fi
  # Remote/TCP display (non-empty host part that isn't the local "unix" alias).
  if [ -n "$host_part" ] && [ "$host_part" != "unix" ]; then
    return 0
  fi
  return 1
}

if detect_display; then
  GUI_FLAG=""
  echo "X display detected ($DISPLAY) — GUI window enabled."
else
  echo "No usable X display — running headless (--no-gui)."
fi

detect_camera() {
  for dev in /dev/video*; do
    [ -e "$dev" ] || continue

    python3 - <<EOF
import cv2
cap = cv2.VideoCapture("$dev")
ok = cap.isOpened()
cap.release()
exit(0 if ok else 1)
EOF

    if [ $? -eq 0 ]; then
      echo "$dev"
      return 0
    fi
  done

  return 1
}

if [ "$INPUT" = "auto" ]; then
  echo "Detecting webcam..."

  CAMERA=$(detect_camera || true)

  if [ -n "$CAMERA" ]; then
    echo "Webcam detected: $CAMERA"
    exec python3 app.py --device "$DEVICE" --input webcam $GUI_FLAG
  else
    echo "No webcam detected. Falling back to video: $FALLBACK_VIDEO"
    exec python3 app.py --device "$DEVICE" --input video --source "$FALLBACK_VIDEO" $GUI_FLAG
  fi
else
  echo "Using manual input mode: $INPUT"
  exec python3 app.py --device "$DEVICE" --input "$INPUT" $GUI_FLAG
fi
