"""Publish one reading and verify its three values through Grafana's data source."""
import base64
import json
import subprocess
import time
import uuid
from pathlib import Path
from urllib.request import Request, urlopen

root = Path(__file__).resolve().parents[1]
device = "check-" + uuid.uuid4().hex[:10]
reading = {"temperature": 22.5, "humidity": 41, "battery": 88}
password = (root / "insecure/secrets/grafana_admin_password").read_text().strip()
auth = base64.b64encode(f"admin:{password}".encode()).decode()


def grafana(path, body=None):
    payload = None if body is None else json.dumps(body).encode()
    request = Request("http://127.0.0.1:3000/api/" + path, data=payload,
                      headers={"Authorization": "Basic " + auth, "Content-Type": "application/json"})
    with urlopen(request, timeout=5) as response:
        return json.load(response)


grafana("dashboards/uid/secureiot-telemetry")
subprocess.run(["docker", "compose", "-f", "insecure/docker-compose.yml", "exec", "-T",
                "mosquitto", "mosquitto_pub", "-q", "1", "-t", f"sensors/{device}/telemetry",
                "-m", json.dumps(reading)], cwd=root, check=True)

for field, expected in reading.items():
    flux = ('from(bucket: "iot") |> range(start: -5m) '
            f'|> filter(fn: (r) => r._measurement == "telemetry" and r.device == "{device}" '
            f'and r._field == "{field}") |> last() |> keep(columns: ["_time", "_value"])')
    query = {"refId": "A", "datasource": {"uid": "secureiot-influx", "type": "influxdb"},
             "query": flux, "intervalMs": 1000, "maxDataPoints": 10}
    for attempt in range(15):
        result = grafana("ds/query", {"from": "now-5m", "to": "now", "queries": [query]})["results"]["A"]
        if result.get("error"):
            raise SystemExit(result["error"])
        if any(expected in values for frame in result.get("frames", [])
               for schema, values in zip(frame["schema"]["fields"], frame["data"]["values"])
               if schema["type"] == "number"):
            break
        time.sleep(1)
    else:
        raise SystemExit(f"Grafana did not return {field}={expected} for {device}")
print(f"PASS: Grafana returned {reading} for {device} via its InfluxDB data source.")
