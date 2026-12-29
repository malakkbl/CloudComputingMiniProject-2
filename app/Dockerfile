# M351 - Mini-project #2 : container image for the Flask web service.
# Portable: the same image runs on macOS, Linux and Windows (Docker / Minikube).
FROM python:3.12-slim

# No .pyc files (root filesystem is read-only in the pod), unbuffered logs
# so `kubectl logs` shows lines immediately, no pip cache in the image.
ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    PIP_NO_CACHE_DIR=1 \
    PIP_DISABLE_PIP_VERSION_CHECK=1 \
    PORT=5000

WORKDIR /app

# Dependencies first: this layer stays cached while only app.py changes.
COPY requirements.txt .
RUN pip install -r requirements.txt

COPY app.py .

# Run as an unprivileged user. A numeric UID lets Kubernetes verify
# `runAsNonRoot: true` without having to read /etc/passwd.
RUN useradd --uid 10001 --no-create-home --shell /usr/sbin/nologin appuser
USER 10001

EXPOSE 5000

# gunicorn = production WSGI server (Flask's built-in server is for development).
# --worker-tmp-dir /dev/shm : heartbeat files in memory, works with a read-only root FS.
# --access-logfile -        : one line per request in `kubectl logs`.
CMD ["gunicorn", "--bind", "0.0.0.0:5000", "--workers", "2", \
     "--worker-tmp-dir", "/dev/shm", "--access-logfile", "-", "app:app"]
