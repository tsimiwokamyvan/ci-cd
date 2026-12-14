FROM python:3.12-slim

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1

WORKDIR /app

# Dépendances d'abord : la couche reste en cache tant que requirements.txt ne change pas
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

COPY app.py .

# Commit Git injecté par le pipeline, affiché par /version
ARG GIT_COMMIT=local
ENV GIT_COMMIT=${GIT_COMMIT}

# Utilisateur non root
RUN useradd --create-home --uid 10001 appuser
USER appuser

EXPOSE 8000

# Écoute sur 0.0.0.0 dans le conteneur
CMD ["gunicorn", "--bind", "0.0.0.0:8000", "--workers", "2", "app:app"]
