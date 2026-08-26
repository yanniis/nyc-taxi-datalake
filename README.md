# NYC Taxi × Météo — Datalake Bronze/Silver/Gold

Architecture datalake (Bronze / Silver / Gold) sur les données NYC TLC Taxi & Limousine Commission, croisées avec la météo historique (Open-Meteo).

## Contenu

- `atelier_datalake_taxi_nyc.ipynb` — notebook complet, exécuté (ingestion, nettoyage/réconciliation, 5 analyses Gold avec visualisations)
- `docker-compose.yml` — cluster HDFS minimal (namenode + datanode) utilisé pour la démonstration réelle de la couche Bronze

Les données ne sont **pas** versionnées ici (trop volumineuses pour un repo git) — le notebook les télécharge lui-même depuis les sources publiques :
- Courses : `https://d37ci6vzurychx.cloudfront.net/trip-data/...` (TLC officiel)
- Zones taxi : shapefile officiel TLC
- Météo : [Open-Meteo Historical Weather API](https://open-meteo.com/) (gratuit, sans clé)

## Périmètre des données

Le notebook est prévu pour couvrir 2009–2026, mais faute d'espace disque disponible lors de la réalisation, seules 4 périodes représentatives (janvier–juin) ont été ingérées : **2009, 2016, 2019, 2025** — choisies pour couvrir les principales évolutions de schéma de la TLC (apparition des types de véhicules, transition GPS → LocationID, apparition progressive des suppléments tarifaires, CBD congestion fee 2025). Le pipeline (ingestion, réconciliation, modélisation) est générique et fonctionne sur n'importe quelle période disponible sans modification.

## Architecture

**Bronze** — Parquet brut, convention `<annee>/<mois>/<vehicule>_tripdata_<annee>-<mois>.parquet`, permettant de répondre par simple inspection des chemins (sans lire les fichiers) à : quels types sont ingérés, pour quelle période, un mois précis a-t-il déjà été ingéré. Ingestion idempotente. Démonstration réelle sur HDFS via le cluster Docker fourni.

**Silver** — Parquet partitionné (Spark), schéma unifié tous véhicules confondus. Réconciliation GPS ↔ zone (point-in-polygon, shapefile officiel TLC) pour les données antérieures à l'introduction du `LocationID`. Distinction stricte NULL (colonne pas encore introduite) vs 0 (valeur réelle) sur les suppléments tarifaires.

**Gold** — 5 tables/requêtes dédiées : évolution des suppléments tarifaires, flux de courses entre boroughs (diagramme en corde), évolution du prix par km par zone de départ (ridgeline), fréquence des courses par jour/heure (heatmap), écart de prix selon la météo.

## Reproduire

```powershell
docker compose up -d              # cluster HDFS pour la démo bronze
.\start_spark_cluster.ps1          # master + worker Spark standalone (spark://127.0.0.1:7077)
jupyter nbconvert --to notebook --execute --inplace atelier_datalake_taxi_nyc.ipynb
```

Nécessite : Python 3.13, PySpark 3.5.x (voir notebook pour la configuration Hadoop/winutils sous Windows), Docker Desktop.

Le job Silver/Gold tourne sur un vrai cluster Spark standalone (master + worker, `spark://127.0.0.1:7077`) et non en mode `local[*]`, démarré via `start_spark_cluster.ps1`. Master et worker tournent sur l'hôte (pas en conteneur) car le pipeline lit/écrit directement sur le système de fichiers local (`_silver/`, `_gold/`, `_ref/`) — seule l'ingestion Bronze passe par HDFS/Docker. UI master : http://127.0.0.1:8080, UI worker : http://127.0.0.1:8081.
