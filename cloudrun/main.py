import json
import datetime
import requests
from flask import Flask, jsonify
from google.cloud import storage

app = Flask(__name__)
storage_client = storage.Client()

RAW_BUCKET = "weather-raw-main"

LOCATIONS = [
    {"city": "hyderabad", "lat": 17.3850, "lon": 78.4867},
    {"city": "bangalore", "lat": 12.9716, "lon": 77.5946},
    {"city": "delhi", "lat": 28.6139, "lon": 77.2090},
]

def fetch_weather(lat, lon):
    url = (
        "https://api.open-meteo.com/v1/forecast"
        f"?latitude={lat}&longitude={lon}"
        "&hourly=temperature_2m,relativehumidity_2m,"
        "windspeed_10m,pressure_msl"
        "&timezone=UTC"
    )
    r = requests.get(url, timeout=30)
    r.raise_for_status()
    return r.json()

@app.route("/", methods=["POST"])
def ingest():
    now = datetime.datetime.utcnow()
    folder = now.strftime("weather/raw/%Y/%m/%d/%H")
    bucket = storage_client.bucket(RAW_BUCKET)

    for loc in LOCATIONS:
        data = fetch_weather(loc["lat"], loc["lon"])
        data["city"] = loc["city"]
        data["ingestion_ts"] = now.isoformat()

        file_name = f"{folder}/{loc['city']}_{now.strftime('%Y%m%d%H%M%S')}.json"
        blob = bucket.blob(file_name)
        blob.upload_from_string(json.dumps(data), content_type="application/json")

    return jsonify({"status": "success"})
