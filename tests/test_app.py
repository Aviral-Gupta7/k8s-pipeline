import fakeredis
from fastapi.testclient import TestClient

from app import main

main.store = fakeredis.FakeRedis(decode_responses=True)
client = TestClient(main.app)


def test_health_and_ready():
    assert client.get("/health").status_code == 200
    assert client.get("/ready").status_code == 200


def test_task_lifecycle():
    created = client.post("/tasks", json={"title": "learn k8s"})
    assert created.status_code == 201
    task_id = created.json()["id"]
    assert client.get("/tasks").json()[task_id] == "learn k8s"
    assert client.delete(f"/tasks/{task_id}").status_code == 204
    assert client.delete(f"/tasks/{task_id}").status_code == 404


def test_empty_title_rejected():
    assert client.post("/tasks", json={"title": ""}).status_code == 422
