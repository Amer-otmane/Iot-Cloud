#!/usr/bin/env python3
"""Mini-simulateur de capteurs pour tester la chaîne de données.

Non sécurisé :  python publish-test.py
Sécurisé    :  python publish-test.py --port 8883 --ca certs/ca.crt --cert certs/s01.crt --key certs/s01.key --devices s01
Tests       :  --count 5 (envoie 5 fois puis s'arrête), --extra (ajoute un champ inventé "hack")
Prérequis   :  pip install "paho-mqtt>=2"
"""
import argparse
import json
import random
import ssl
import sys
import time

import paho.mqtt.client as mqtt

p = argparse.ArgumentParser()
p.add_argument("--host", default="localhost")
p.add_argument("--port", type=int, default=1883)
p.add_argument("--devices", default="s01,s02,s03", help="capteurs séparés par des virgules")
p.add_argument("--interval", type=float, default=2.0, help="secondes entre deux envois")
p.add_argument("--count", type=int, default=0, help="nombre d'envois puis arrêt (0 = infini)")
p.add_argument("--extra", action="store_true", help="ajoute un champ non autorisé 'hack'")
p.add_argument("--ca"); p.add_argument("--cert"); p.add_argument("--key")
a = p.parse_args()

connected = {"rc": None}

def on_connect(client, userdata, flags, reason_code, properties):
    connected["rc"] = reason_code

client = mqtt.Client(mqtt.CallbackAPIVersion.VERSION2, client_id=f"test-pub-{random.randint(0, 99999)}")
client.on_connect = on_connect
if a.ca:
    client.tls_set(ca_certs=a.ca, certfile=a.cert, keyfile=a.key, tls_version=ssl.PROTOCOL_TLS_CLIENT)

try:
    client.connect(a.host, a.port, keepalive=30)
    client.loop_start()
    for _ in range(50):
        if connected["rc"] is not None:
            break
        time.sleep(0.1)
except Exception as e:  # TLS refusé, port fermé...
    print(f"CONNEXION REFUSEE : {type(e).__name__}: {e}")
    sys.exit(2)

if connected["rc"] is None or connected["rc"].is_failure:
    raison = connected["rc"] if connected["rc"] is not None else "certificat absent ou non reconnu (TLS)"
    print(f"CONNEXION REFUSEE par le broker : {raison}")
    client.loop_stop()
    sys.exit(2)

devices = [d.strip() for d in a.devices.split(",") if d.strip()]
state = {d: {"temperature": 22.0 + random.random() * 3, "humidity": 45.0, "battery": 100.0} for d in devices}
print(f"Connecté à {a.host}:{a.port} - publication pour {devices} (Ctrl+C pour arrêter)")

sent = 0
try:
    while a.count == 0 or sent < a.count:
        for d in devices:
            s = state[d]
            s["temperature"] = round(s["temperature"] + random.uniform(-0.3, 0.3), 2)
            s["humidity"] = round(min(90, max(20, s["humidity"] + random.uniform(-1, 1))), 1)
            s["battery"] = round(max(0, s["battery"] - 0.01), 2)
            payload = dict(s, hack=1) if a.extra else s
            client.publish(f"sensors/{d}/telemetry", json.dumps(payload), qos=1).wait_for_publish(5)
        sent += 1
        if a.count == 0 or sent < a.count:
            time.sleep(a.interval)
    print(f"{sent} envoi(s) terminé(s).")
except KeyboardInterrupt:
    pass
finally:
    client.loop_stop()
    client.disconnect()
