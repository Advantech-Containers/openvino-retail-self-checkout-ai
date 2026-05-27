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
    exec python3 app.py --device "$DEVICE" --input webcam
  else
    echo "No webcam detected. Falling back to video: $FALLBACK_VIDEO"
    exec python3 app.py --device "$DEVICE" --input video --source "$FALLBACK_VIDEO"
  fi
else
  echo "Using manual input mode: $INPUT"
  exec python3 app.py --device "$DEVICE" --input "$INPUT"
fi
