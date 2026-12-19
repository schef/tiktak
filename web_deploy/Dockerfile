FROM python:3.13-slim-bookworm
RUN apt-get update && apt-get install -y --no-install-recommends git ca-certificates libfontconfig1 \
    && rm -rf /var/lib/apt/lists/*
COPY runtime/ /opt/godot/
COPY templates/ /opt/templates/4.8.stable/
COPY godot /usr/local/bin/godot
RUN chmod +x /usr/local/bin/godot /opt/godot/godot /opt/godot/lib/ld-linux-x86-64.so.2 \
    && godot --headless --version
WORKDIR /app
COPY app.py dashboard.html service-worker.js /app/
ENV HOME=/data PYTHONUNBUFFERED=1
EXPOSE 8000
HEALTHCHECK --interval=30s --timeout=5s CMD python -c "import urllib.request; urllib.request.urlopen('http://127.0.0.1:8000/health')"
CMD ["python", "app.py"]
