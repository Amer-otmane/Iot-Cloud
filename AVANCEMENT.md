# Mise en Œuvre de la Sécurité des Données IoT dans un Environnement Cloud

## Revue du 26 novembre 2026

**Résultat à montrer au professeur.** Une mesure publiée sur MQTT a été retrouvée dans Grafana avec le bon identifiant et les trois valeurs attendues. Sur Azure, un essai SSH a été refusé, puis autorisé après correction de l’unique adresse source admise. Ces deux démonstrations ont été réalisées séparément.

| Démonstration | Observation vérifiée |
|---|---|
| Collecte locale (KAN-21) | Pour le capteur de test `check-1b0adbcf98`, Grafana a renvoyé 22,5 °C, 41 % d’humidité et 88 % de batterie depuis InfluxDB. Le message a traversé Mosquitto et Telegraf. Test reproductible : `secureiot-data/tools/check-baseline.py`. |
| Identité locale (KAN-12) | Le capteur `s01` a établi une connexion avec son certificat sur le port 8883. Il reste à consigner le refus sans certificat et le résultat du test à trois capteurs. |
| Accès cloud (KAN-6 et KAN-7) | Dans Belgium Central, Network Watcher a indiqué `DenyAllInBound`, puis `Allow — allow-ssh-from-my-ip` après la correction de la source /32. La session SSH a renvoyé `vm-siot-1`, cloud-init terminé, Docker 29.1.3 et Compose 2.40.3. |
| Infrastructure | Une VM et son réseau sont opérationnels. L’association du sous-réseau au groupe de sécurité a été vérifiée dans Azure et importée. Terraform suit huit ressources ou associations. Le cluster Swarm à trois nœuds reste à réaliser. |

## Prochaine preuve commune

Publier une mesure depuis un capteur authentifié, la traiter sur la VM belge et la retrouver dans Grafana avec son identifiant, sa valeur et un horodatage postérieur au début du test. Conserver la sortie du test et une capture du tableau de bord. Le tarif relevé pour une VM est de 0,104 USD par heure de calcul, hors disque et réseau.

| Membre | Travail pouvant commencer maintenant | Preuve à apporter |
|---|---|---|
| Otmane | KAN-30 : collecter les journaux du courtier Mosquitto local. Utiliser une connexion normale de s01 pour vérifier la collecte. Ajouter Traefik et Keycloak quand ils seront disponibles. | Un événement dans l’outil de détection avec l’heure, le service et l’identité du client, accompagné de la ligne source correspondante. |
| Ilyas | KAN-22 : relever une mesure, redémarrer le conteneur InfluxDB, puis interroger la même mesure. Pour KAN-25, vérifier le compteur à trois capteurs. | Même identifiant, horodatage et valeur avant et après redémarrage ; capture du compteur. La restauration d’une sauvegarde fera l’objet d’un test distinct. |
| Zakariyae | KAN-15 et KAN-19 : lancer s01, s02 et s03 avec leurs certificats respectifs sur la pile locale. | Trois identités distinctes et trois séries de mesures récentes. |
| Reda | KAN-27 : préparer en local le realm Keycloak et les rôles admin/viewer pour Grafana. | Export du realm sans secrets et résultat de connexion pour les deux rôles. |
| Zakaria | Déployer le courtier sécurisé sur la VM et coordonner le test de bout en bout avec Zakariyae et Ilyas. | Une mesure récente reçue sur la VM et relue dans Grafana ; préciser où tourne chaque composant. |

## Historique des décisions cloud

Le premier essai en Allemagne a échoué avec `409 SkuNotAvailable` pour Standard_B1s. La politique de l’abonnement bloquait Sweden Central. Parmi les cinq régions autorisées, le relevé ne proposait aucune des trois tailles B recherchées sans restriction. L’équipe a retenu une Standard_D2as_v4 en Belgique (2 vCPU, 8 Gio).

Après la création, AzureRM a signalé un résultat incohérent. Les lectures directes Azure ont confirmé les ressources ; la VM et le groupe de sécurité ont été importés. La configuration traite cloud-init comme un paramètre de premier démarrage pour éviter un remplacement de VM après import. Le plan proposant de recréer le réseau virtuel a été écarté. Le rattachement du groupe de sécurité au sous-réseau a été effectué directement, vérifié, puis importé.
