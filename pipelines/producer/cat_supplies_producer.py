"""Cat Supplies telemetry producer.

Publishes one simulated Snowplow-style navigation event per minute to the
``cat-supplies-telemetry`` Pub/Sub topic.

Usage:
    python pipelines/producer/cat_supplies_producer.py \\
        --project-id gcp-data-warehouse-f74hxg3

The script runs until interrupted with Ctrl-C.

Prerequisites:
    pip install google-cloud-pubsub faker
    gcloud auth application-default login
"""

import argparse
import json
import random
import time
import uuid
from datetime import datetime, timezone

from faker import Faker
from google.cloud import pubsub_v1

TOPIC_NAME = "cat-supplies-telemetry"

EVENTS = [
    "page_view",
    "product_view",
    "add_to_cart",
    "remove_from_cart",
    "search",
    "checkout_start",
    "checkout_complete",
]

PRODUCTS = [
    {"product_id": "SKU-001", "product_name": "Royal Canin Adult Dry Food 4kg",   "product_category": "food",      "product_price": 42.99},
    {"product_id": "SKU-002", "product_name": "Whiskas Tuna Pouches 12-Pack",     "product_category": "food",      "product_price": 11.49},
    {"product_id": "SKU-003", "product_name": "Feather Wand Cat Toy",             "product_category": "toys",      "product_price": 7.99},
    {"product_id": "SKU-004", "product_name": "Interactive Laser Pointer",        "product_category": "toys",      "product_price": 14.99},
    {"product_id": "SKU-005", "product_name": "Furminator Deshedding Brush",      "product_category": "grooming",  "product_price": 34.99},
    {"product_id": "SKU-006", "product_name": "Cat Nail Clippers",                "product_category": "grooming",  "product_price": 9.49},
    {"product_id": "SKU-007", "product_name": "Fresh Step Clumping Litter 14lb",  "product_category": "litter",    "product_price": 18.99},
    {"product_id": "SKU-008", "product_name": "Breeze Litter Box System",         "product_category": "litter",    "product_price": 49.99},
    {"product_id": "SKU-009", "product_name": "Heated Cat Bed",                   "product_category": "accessories","product_price": 29.99},
    {"product_id": "SKU-010", "product_name": "Stainless Steel Water Fountain",   "product_category": "accessories","product_price": 39.99},
]

PAGES = [
    {"page_url": "https://catsupplies.example.com/",                      "page_title": "Cat Supplies — Home"},
    {"page_url": "https://catsupplies.example.com/food",                  "page_title": "Cat Food | Cat Supplies"},
    {"page_url": "https://catsupplies.example.com/toys",                  "page_title": "Cat Toys | Cat Supplies"},
    {"page_url": "https://catsupplies.example.com/grooming",              "page_title": "Cat Grooming | Cat Supplies"},
    {"page_url": "https://catsupplies.example.com/litter",                "page_title": "Cat Litter | Cat Supplies"},
    {"page_url": "https://catsupplies.example.com/accessories",           "page_title": "Accessories | Cat Supplies"},
    {"page_url": "https://catsupplies.example.com/cart",                  "page_title": "Your Cart | Cat Supplies"},
    {"page_url": "https://catsupplies.example.com/checkout",              "page_title": "Checkout | Cat Supplies"},
]

BROWSERS = ["Chrome", "Firefox", "Safari", "Edge"]
OPERATING_SYSTEMS = ["Windows", "macOS", "iOS", "Android", "Linux"]
COUNTRIES = ["US", "CA", "GB", "AU", "DE", "FR"]
SEARCH_QUERIES = ["cat food", "litter box", "cat toys", "grooming brush", "heated bed", "water fountain", "kitten food"]
REFERRERS = ["https://www.google.com/", "https://www.bing.com/", "https://www.instagram.com/", None]

fake = Faker()


def _build_event(session_pool: dict) -> dict:
    """Return a single randomised telemetry event."""
    now = datetime.now(timezone.utc)
    event_name = random.choice(EVENTS)
    page = random.choice(PAGES)
    product = random.choice(PRODUCTS) if event_name in {
        "product_view", "add_to_cart", "remove_from_cart"
    } else None

    # Reuse an existing session ~70 % of the time to simulate real traffic.
    if session_pool and random.random() < 0.7:
        session_id, user_id = random.choice(list(session_pool.items()))
    else:
        session_id = str(uuid.uuid4())
        user_id = str(uuid.uuid4()) if random.random() > 0.3 else None
        session_pool[session_id] = user_id

    event: dict = {
        "event_id": str(uuid.uuid4()),
        "event_name": event_name,
        "collector_tstamp": now.isoformat(),
        "dvce_created_tstamp": now.isoformat(),
        "user_id": user_id,
        "session_id": session_id,
        "page_url": page["page_url"],
        "page_title": page["page_title"],
        "product_id": product["product_id"] if product else None,
        "product_name": product["product_name"] if product else None,
        "product_category": product["product_category"] if product else None,
        "product_price": product["product_price"] if product else None,
        "search_query": random.choice(SEARCH_QUERIES) if event_name == "search" else None,
        "refr_url": random.choice(REFERRERS),
        "br_name": random.choice(BROWSERS),
        "os_name": random.choice(OPERATING_SYSTEMS),
        "geo_country": random.choice(COUNTRIES),
    }
    return event


def run(project_id: str, interval_seconds: int = 60) -> None:
    topic_path = f"projects/{project_id}/topics/{TOPIC_NAME}"
    publisher = pubsub_v1.PublisherClient()
    session_pool: dict = {}

    print(f"Publishing to {topic_path} every {interval_seconds}s. Ctrl-C to stop.")

    while True:
        event = _build_event(session_pool)
        payload = json.dumps(event).encode("utf-8")
        future = publisher.publish(topic_path, payload)
        msg_id = future.result()
        print(f"[{event['collector_tstamp']}] published {event['event_name']} "
              f"(event_id={event['event_id'][:8]}…, msg_id={msg_id})")
        time.sleep(interval_seconds)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description="Cat Supplies telemetry producer.")
    parser.add_argument("--project-id", required=True, help="GCP project ID.")
    parser.add_argument(
        "--interval",
        type=int,
        default=60,
        help="Seconds between published events (default: 60).",
    )
    args = parser.parse_args()
    run(project_id=args.project_id, interval_seconds=args.interval)
