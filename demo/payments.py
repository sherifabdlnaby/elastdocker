"""Takes payments for the shop. It fails while the shop says that it is broken."""

import logging
import random
import time

from flask import Flask, jsonify, request
from opentelemetry import metrics

app = Flask(__name__)
logging.getLogger().addHandler(logging.StreamHandler())
log = logging.getLogger("payments")
log.setLevel(logging.INFO)
revenue = metrics.get_meter("payments").create_counter("shop.revenue", unit="USD")


@app.post("/charge")
def charge():
    order = request.get_json()
    time.sleep(random.uniform(0.01, 0.06))
    if order["broken"]:
        time.sleep(random.uniform(0.3, 0.9))
        log.error("Card processor timed out for order %s", order["id"])
        raise TimeoutError("card processor did not answer")
    revenue.add(order["total"], {"product": order["product"]})
    log.info("Charged %.2f USD for order %s", order["total"], order["id"])
    return jsonify(status="paid")


app.run(host="0.0.0.0", port=8080)
