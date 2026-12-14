#!/usr/bin/env bash
# Déploiement / retour arrière sur la VM de préproduction.
#
#   bash deploy.sh deploy  <image@sha256:digest> <commit_attendu> [port_hote]
#   bash deploy.sh rollback                          # revient à la version précédente
#   bash deploy.sh status
#
# L'image n'est jamais reconstruite sur la VM : on tire l'image validée par son digest.
set -euo pipefail

NAME="application-tp"
INTERNAL_PORT=8000
TIMEOUT=60
STATE="$HOME/app-tp"          # current = version qui tourne, previous = version d'avant
mkdir -p "$STATE"

log() { echo "[deploy] $*"; }

start_container() { # $1 = image, $2 = port hôte, $3 = 1 pour simuler un échec
  docker rm -f "$NAME" >/dev/null 2>&1 || true
  local extra=()
  [[ "${3:-0}" == "1" ]] && extra=(-e SIMULATE_HEALTH_FAILURE=1)
  docker run -d --name "$NAME" --restart unless-stopped \
    -p "$2:$INTERNAL_PORT" "${extra[@]}" "$1" >/dev/null
}

check() { # $1 = port, $2 = commit attendu (vide = pas de contrôle)
  local deadline=$((SECONDS + TIMEOUT)) v
  until curl -fsS "http://localhost:$1/health" >/dev/null 2>&1; do
    if (( SECONDS >= deadline )); then log "ÉCHEC : /health ne répond pas après ${TIMEOUT}s"; return 1; fi
    sleep 2
  done
  v=$(curl -fsS "http://localhost:$1/version")
  log "/health OK - /version = $v"
  if [[ -n "$2" && "$v" != *"$2"* ]]; then log "ÉCHEC : commit attendu $2"; return 1; fi
}

case "${1:-}" in
  deploy)
    IMAGE_REF="${2:?image@digest manquant}"; EXPECTED="${3:-}"; PORT="${4:-8080}"
    log "Récupération de $IMAGE_REF"
    docker pull "$IMAGE_REF"
    start_container "$IMAGE_REF" "$PORT" "${SIMULATE_FAILURE:-0}"
    if check "$PORT" "$EXPECTED"; then
      [[ -f "$STATE/current" ]] && cp "$STATE/current" "$STATE/previous"
      echo "$IMAGE_REF" > "$STATE/current"; echo "$PORT" > "$STATE/port"
      log "Déploiement réussi"
    else
      log "Journaux du conteneur en échec :"; docker logs --tail 50 "$NAME" || true
      if [[ -f "$STATE/current" ]]; then
        OLD=$(cat "$STATE/current")
        log "Retour automatique à $OLD"
        start_container "$OLD" "$PORT"
        check "$PORT" "" && log "Service rétabli sur la version précédente"
      fi
      exit 1   # le job reste rouge pour garder le diagnostic
    fi
    ;;
  rollback)
    [[ -f "$STATE/previous" ]] || { log "Aucune version précédente enregistrée"; exit 1; }
    PREV=$(cat "$STATE/previous"); CUR=$(cat "$STATE/current"); PORT=$(cat "$STATE/port")
    log "Rollback vers $PREV"
    docker pull "$PREV"
    start_container "$PREV" "$PORT"
    check "$PORT" ""
    echo "$PREV" > "$STATE/current"; echo "$CUR" > "$STATE/previous"
    log "Rollback réussi"
    ;;
  status)
    echo "current : $(cat "$STATE/current" 2>/dev/null || echo aucune)"
    echo "previous: $(cat "$STATE/previous" 2>/dev/null || echo aucune)"
    docker ps --filter "name=$NAME"
    ;;
  *) echo "Usage : $0 deploy <image@digest> <commit> [port] | rollback | status"; exit 2 ;;
esac
