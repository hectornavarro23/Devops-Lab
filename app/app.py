"""A tiny 'inventory' REST API used as the sample app for the CI/CD pipeline."""
import os
from flask import Flask, jsonify, request

app = Flask(__name__)
VERSION = os.environ.get("APP_VERSION", "dev")

ITEMS = {1: {"id": 1, "name": "keyboard", "qty": 10},
         2: {"id": 2, "name": "monitor", "qty": 3}}


@app.get("/health")
def health():
    return jsonify(status="ok", version=VERSION)


@app.get("/api/items")
def list_items():
    return jsonify(list(ITEMS.values()))


@app.get("/api/items/<int:item_id>")
def get_item(item_id):
    item = ITEMS.get(item_id)
    if item is None:
        return jsonify(error="not found"), 404
    return jsonify(item)


@app.post("/api/items")
def create_item():
    data = request.get_json(silent=True) or {}
    if not data.get("name"):
        return jsonify(error="name is required"), 400
    new_id = max(ITEMS, default=0) + 1
    ITEMS[new_id] = {"id": new_id, "name": data["name"], "qty": int(data.get("qty", 0))}
    return jsonify(ITEMS[new_id]), 201


if __name__ == "__main__":
    app.run(host="0.0.0.0", port=8000)
