# Local sensor pipeline

From this directory on Linux, run `./start-local.sh insecure` for the isolated baseline or `./start-local.sh secure-local` for the certificate-based stack. Both require Docker Compose, OpenSSL, Bash and Python 3. Both stacks can run together with Docker Compose 2.24.4 or newer. The secured dashboard uses http://localhost:3001 and the baseline uses http://localhost:3000. Each keeps its own database volume and generated credentials.

For a baseline smoke check, wait for Telegraf to connect, then send one reading from inside the Compose network:

```sh
docker compose -f insecure/docker-compose.yml exec mosquitto mosquitto_pub \
  -t sensors/s01/telemetry -m '{"temperature":22.5,"humidity":41,"battery":88}' -q 1
```

Open http://localhost:3000, sign in as `admin` with the password from `<mode>/secrets/grafana_admin_password`, and open **SecureIoT → Sensor telemetry**. Check that s01 appears with the three values above. The plaintext broker is only reachable inside the baseline network.

For the secure stack, create a local Python environment and install the simulator dependency before publishing readings with the device certificate.

```sh
python3 -m venv .venv
.venv/bin/python -m pip install -r requirements.txt
.venv/bin/python tools/publish-test.py --host localhost --port 8883 --devices s01 --count 5 \
  --ca secure-local/certs/ca.crt --cert secure-local/certs/s01.crt --key secure-local/certs/s01.key
```

Both stacks store the device ID from the topic as the InfluxDB tag `device` in the `iot` bucket. Grafana reads the bucket using its own token. Generated certificates and secrets are for local use.

## Démonstration pour la revue de projet

Depuis ce dossier, avec la pile sécurisée démarrée, lancer
`.venv/bin/python tools/demo-secure.py`. Le script compare deux connexions TLS au même
courtier, puis envoie trois mesures par capteur avec les identités s01, s02 et s03.
Il interroge la source InfluxDB de Grafana pour vérifier les nouvelles mesures et
le compteur de capteurs actifs. Une panne réseau ou une erreur de validation du
certificat serveur interrompt le test.

Afficher les résultats horodatés et le tableau **Sensor telemetry** sur le port 3001.
Le compteur inclut tout capteur ayant transmis une température dans les cinq dernières
minutes. Pour le volet cloud, présenter séparément les ressources du groupe Azure
`rg-siot`. La démonstration des capteurs s'exécute actuellement sur Docker local.
