import pytest
from app import app


@pytest.fixture
def client():
    app.config["TESTING"] = True
    with app.test_client() as c:
        yield c


def test_health(client):
    r = client.get("/health")
    assert r.status_code == 200
    assert r.get_json()["status"] == "ok"


def test_list_items(client):
    r = client.get("/api/items")
    assert r.status_code == 200
    assert len(r.get_json()) >= 2


def test_get_missing_item(client):
    assert client.get("/api/items/999").status_code == 404


def test_create_item(client):
    r = client.post("/api/items", json={"name": "mouse", "qty": 5})
    assert r.status_code == 201
    assert r.get_json()["name"] == "mouse"


def test_create_item_requires_name(client):
    assert client.post("/api/items", json={}).status_code == 400
