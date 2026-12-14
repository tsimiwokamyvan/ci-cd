import pytest

from app import APP_VERSION, create_app


@pytest.fixture
def client():
    app = create_app()
    app.config.update(TESTING=True)
    return app.test_client()


def test_health_repond_200(client):
    response = client.get("/health")
    assert response.status_code == 200
    assert response.get_json() == {"status": "ok"}


def test_version_indique_version_et_commit(client):
    response = client.get("/version")
    assert response.status_code == 200
    data = response.get_json()
    assert data["version"] == APP_VERSION
    assert "commit" in data


def test_tickets_renvoie_une_liste_de_tickets(client):
    response = client.get("/tickets")
    assert response.status_code == 200
    assert response.is_json
    tickets = response.get_json()
    assert isinstance(tickets, list) and len(tickets) > 0
    for ticket in tickets:
        assert {"id", "titre", "priorite", "statut"} <= ticket.keys()
        assert ticket["priorite"] in {"basse", "moyenne", "haute"}


def test_ticket_existant(client):
    response = client.get("/tickets/2")
    assert response.status_code == 200
    assert response.get_json()["titre"] == "Accès VPN refusé"


def test_ticket_inexistant_renvoie_404(client):
    assert client.get("/tickets/999").status_code == 404


def test_route_inconnue_renvoie_404(client):
    response = client.get("/route-qui-n-existe-pas")
    assert response.status_code == 404
    assert response.is_json


def test_health_peut_simuler_un_echec(client, monkeypatch):
    monkeypatch.setenv("SIMULATE_HEALTH_FAILURE", "1")
    assert client.get("/health").status_code == 503
