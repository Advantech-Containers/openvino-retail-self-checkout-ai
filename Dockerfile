FROM harbor.edgesync.cloud/intel/openvino-retail-self-checkout-ai:2026.4-yolo26n

# Bake the startup script into the image
COPY start.sh /start.sh
RUN chmod +x /start.sh

ENTRYPOINT ["/bin/bash", "/start.sh"]
