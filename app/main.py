import os

import redis
from fastapi import FastAPI, HTTPException
from pydantic import BaseModel, Field

app = FastAPI(title="Task API")
store = redis.Redis(host=os.getenv("REDIS_HOST", "localhost"), port=6379, decode_responses=True, socket_timeout=2)


class Task(BaseModel):
    title: str = Field(min_length=1, max_length=200)


@app.get("/health")
def health():
    return {"status": "ok"}


@app.get("/ready")
def ready():
    try:
        store.ping()
    except redis.RedisError:
        raise HTTPException(503, "redis unavailable")
    return {"status": "ready"}


@app.get("/tasks")
def list_tasks():
    return store.hgetall("tasks")


@app.post("/tasks", status_code=201)
def create_task(task: Task):
    task_id = str(store.incr("task_id"))
    store.hset("tasks", task_id, task.title)
    return {"id": task_id, "title": task.title}


@app.delete("/tasks/{task_id}", status_code=204)
def delete_task(task_id: str):
    if not store.hdel("tasks", task_id):
        raise HTTPException(404, "task not found")
