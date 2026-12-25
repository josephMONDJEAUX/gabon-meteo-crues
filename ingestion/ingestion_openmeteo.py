from datetime import date, datetime, timedelta, timezone
from pathlib import Path

import dlt
import requests

# CONFIGURATION DES APIS ET DES PARAMÈTRES GÉOGRAPHIQUES

#archives météo et prévisions/historique hydrologique
URL_METEO = "https://archive-api.open-meteo.com/v1/archive"
URL_DEBIT = "https://flood-api.open-meteo.com/v1/flood"

# Coordonnées GPS des zones étudiées au Gabon
LIBREVILLE = {"latitude": 0.39, "longitude": 9.45}  
KOMO = {"latitude": 0.15, "longitude": 9.85} 

# Plage temporelle d'extraction
DATE_DEBUT = "1991-01-01"
# 5 jours de delay pour consolider les données
DATE_FIN = str(date.today() - timedelta(days=6))


#  FONCTION API

def appeler_api(url: str, params: dict) -> dict:
    """Interroge une API Open-Meteo et retourne le dictionnaire des données journalières."""
    reponse = requests.get(url, params=params, timeout=120)
    reponse.raise_for_status()
    return reponse.json()["daily"]


# RESSOURCES DLT (EXTRACTION & NORMALISATION)

# write_disposition="merge" + primary_key="date" : met à jour les dates existantes
# et insère uniquement les nouvelles lignes sans créer de doublons.
@dlt.resource(name="meteo_libreville", primary_key="date", write_disposition="merge")
def meteo_libreville():
    """Extrait l'historique météorologique journalier pour Libreville."""
    params = {
        **LIBREVILLE,
        "start_date": DATE_DEBUT,
        "end_date": DATE_FIN,
        "daily": (
            "precipitation_sum,"
            "precipitation_hours,"
            "temperature_2m_max,"
            "temperature_2m_min,"
            "wind_speed_10m_max"
        ),
        "timezone": "Africa/Libreville",
    }

    donnees = appeler_api(URL_METEO, params)
    charge_le = datetime.now(timezone.utc)

    for i, jour in enumerate(donnees["time"]):
        yield {
            "date": jour,
            "pluie_mm": donnees["precipitation_sum"][i],
            "heures_pluie": donnees["precipitation_hours"][i],
            "temp_max_c": donnees["temperature_2m_max"][i],
            "temp_min_c": donnees["temperature_2m_min"][i],
            "vent_max_kmh": donnees["wind_speed_10m_max"][i],
            "charge_le": charge_le,
        }


@dlt.resource(name="debit_komo", primary_key="date", write_disposition="merge")
def debit_komo():
    """Extrait l'historique journalier du débit fluvial (m³/s) du fleuve Komo."""
    params = {
        **KOMO,
        "start_date": DATE_DEBUT,
        "end_date": DATE_FIN,
        "daily": "river_discharge",
    }

    donnees = appeler_api(URL_DEBIT, params)
    charge_le = datetime.now(timezone.utc)

    for i, jour in enumerate(donnees["time"]):
        yield {
            "date": jour,
            "debit_m3s": donnees["river_discharge"][i],
            "charge_le": charge_le,
        }


# EXÉCUTION DU PIPELINE VERS DUCKDB

if __name__ == "__main__":
   
    Path("data").mkdir(parents=True, exist_ok=True)

    # Initialisation du pipeline dlt vers la base locale DuckDB (schéma 'raw')
    pipeline = dlt.pipeline(
        pipeline_name="openmeteo_libreville",
        destination=dlt.destinations.duckdb("data/meteo_gabon.duckdb"),
        dataset_name="raw",
    )

    # Exécution simultanée des deux ressources et rapport de chargement
    infos = pipeline.run([meteo_libreville(), debit_komo()])
    print(infos)

