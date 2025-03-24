from flask import Flask
from prometheus_client import Counter, generate_latest, CONTENT_TYPE_LATEST
import random

app = Flask(__name__)
REQUEST_COUNT = Counter("http_requests_total", "Total HTTP Requests", ["app"])

@app.route("/")
def index():
    REQUEST_COUNT.labels(app="demo").inc()
    return "Hello from app!"

@app.route("/metrics")
def metrics():
    return generate_latest(), 200, {'Content-Type': CONTENT_TYPE_LATEST}

if __name__ == "__main__":
    app.run(host="0.0.0.0", port=8080)

