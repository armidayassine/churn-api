# ---------- Étape 1 « builder » : installe les dépendances dans un venv ----------
FROM python:3.12-slim AS builder
ENV PIP_NO_CACHE_DIR=1 PIP_DISABLE_PIP_VERSION_CHECK=1
RUN python -m venv /opt/venv
ENV PATH="/opt/venv/bin:$PATH"
# requirements.txt copié AVANT le code : cette couche reste en cache tant qu'il ne change pas
COPY requirements.txt .
RUN pip install -r requirements.txt

# ---------- Étape 2 « exécution » : image minimale, sans outils de construction ----------
FROM python:3.12-slim
RUN useradd --create-home --uid 10001 appli
COPY --from=builder /opt/venv /opt/venv
ENV PATH="/opt/venv/bin:$PATH" PYTHONUNBUFFERED=1
WORKDIR /app
COPY src/ src/
COPY modele/ modele/
ARG VERSION_APP=dev
ENV VERSION_APP=${VERSION_APP}
USER appli

EXPOSE 8000
# Sonde de santé sans curl (absent de l'image slim) : on utilise Python
HEALTHCHECK --interval=10s --timeout=3s --start-period=10s --retries=3 \
    CMD python -c "import urllib.request,sys; sys.exit(0 if urllib.request.urlopen('http://localhost:8000/sante', timeout=2).status == 200 else 1)"

CMD ["uvicorn", "src.api:app", "--host", "0.0.0.0", "--port", "8000"]
