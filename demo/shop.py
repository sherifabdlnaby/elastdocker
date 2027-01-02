"""A small shop that buys from itself, with a switch that breaks its payments."""

import logging
import os
import random
import threading
import time
import uuid

import requests
from flask import Flask, jsonify, redirect, render_template_string

PRODUCTS = {"keyboard": 89.0, "monitor": 249.0, "headphones": 159.0, "webcam": 69.0}
PAGE = """<!doctype html>
<html lang="en">
<meta name="viewport" content="width=device-width">
<title>Demo shop</title>
<style>
  :root { color-scheme: light dark; }
  body { font: 1rem/1.5 system-ui; max-width: 36rem; margin: 4rem auto; padding: 0 1rem; }
  button { font: inherit; padding: 0.6rem 1rem; }
</style>
<h1>Demo shop</h1>
<p>{{ "Payments are broken. Most orders fail." if broken else "Payments work. Orders arrive every second." }}</p>
<form method="post" action="/{{ 'fix' if broken else 'break' }}">
  <button>{{ "Fix payments" if broken else "Break payments" }}</button>
</form>
<p><a href="{{ kibana }}/app/apm/services?rangeFrom=now-15m&amp;rangeTo=now">Open Applications in Kibana</a></p>
"""

app = Flask(__name__)
logging.getLogger().addHandler(logging.StreamHandler())
log = logging.getLogger("shop")
log.setLevel(logging.INFO)
broken = threading.Event()


@app.get("/")
def home():
    return render_template_string(PAGE, broken=broken.is_set(), kibana=os.environ["KIBANA_URL"])


@app.post("/break")
def break_payments():
    broken.set()
    log.warning("Payments are broken on purpose")
    return redirect("/", 303)


@app.post("/fix")
def fix_payments():
    broken.clear()
    log.info("Payments are fixed")
    return redirect("/", 303)


@app.get("/products")
def products():
    time.sleep(random.uniform(0.002, 0.02))
    return jsonify(PRODUCTS)


@app.post("/checkout")
def checkout():
    product = random.choice(list(PRODUCTS))
    order = {
        "id": uuid.uuid4().hex[:8],
        "product": product,
        "total": PRODUCTS[product] * random.randint(1, 3),
        "broken": broken.is_set() and random.random() < 0.7,
    }
    log.info("Order %s for %s", order["id"], product)
    requests.post("http://demo-payments:8080/charge", json=order, timeout=5).raise_for_status()
    return jsonify(order)


def customers():
    while True:
        try:
            requests.get("http://localhost:8080/products", timeout=5)
            requests.post("http://localhost:8080/checkout", timeout=5)
        except requests.RequestException:
            pass
        time.sleep(random.uniform(0.3, 1.2))


threading.Thread(target=customers, daemon=True).start()
app.run(host="0.0.0.0", port=8080)
