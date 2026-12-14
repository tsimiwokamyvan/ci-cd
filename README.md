# TP CI/CD : API de tickets NovaServices

Stack : Python 3.12, Flask, pytest, Docker, GitHub Actions, GHCR, VM Ubuntu.

## Fichiers
| Fichier | Rôle |
|---|---|
| `app.py` | API : `/health`, `/version`, `/tickets`, `/tickets/<id>` |
| `tests/test_app.py` | 7 tests pytest |
| `requirements.txt` | Dépendances avec versions fixées |
| `Dockerfile` | Image de l'application (port interne 8000) |
| `.github/workflows/ci-cd.yml` | Pipeline : test → build → publish (main) → deploy (main) |
| `deploy.sh` | Déploiement, retour arrière automatique et rollback manuel sur la VM |

## Fiche de choix (étape 1)
| Champ | Valeur |
|---|---|
| Application et besoin métier | API de tickets NovaServices : consulter les tickets informatiques. Modification : ajout de `/version` + tests |
| Source du projet | URL de votre dépôt GitHub |
| Exécution | `python app.py` (local), `gunicorn app:app` (conteneur), port interne 8000 |
| Validation | `/health` → 200 ; `/tickets` → liste JSON de tickets ; URL inconnue → 404 |
| Identification | `/version` → `{"version": "1.0.0", "commit": "<sha Git>"}` |

## Paramètres GitHub à créer (étape 11)
Settings → Environments → `preprod` :
- Secrets : `DEPLOY_SSH_KEY` (clé privée), `DEPLOY_KNOWN_HOSTS` (ligne `ssh-keyscan` vérifiée par le formateur)
- Variables : `DEPLOY_HOST`, `DEPLOY_USER`, `DEPLOY_SSH_PORT` (22), `APP_PORT` (8080)

## Commandes utiles sur la VM
```bash
bash ~/deploy.sh status     # versions current / previous
bash ~/deploy.sh rollback   # revenir à la version précédente
docker logs application-tp
```
