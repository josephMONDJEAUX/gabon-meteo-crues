# Météo et crues à Libreville : un projet d'Analytics Engineering

Ce projet est né d'une envie simple : passer de l'autre côté du tableau de bord. Dans mes projets Power BI, je préparais les données dans Excel ou Power Query, et personne ne pouvait vraiment vérifier ce que j'avais fait. Ici, je voulais travailler comme un Analytics Engineer : chaque transformation écrite en SQL, testée, documentée et versionnée avec Git.

J'ai choisi un sujet que je connais bien, celui de chez moi : la pluie à Libreville et les crues de la Komo, le fleuve dont l'estuaire borde la ville. Et je me suis imposé une règle : uniquement des outils gratuits.

## Pourquoi ce projet ?

À Libreville, les inondations reviennent presque chaque saison des pluies. Je voulais savoir si les données pouvaient raconter quelque chose de concret : quels mois sont les plus à risque, quelles années ont été exceptionnelles, et d'où viennent vraiment les crues.

Mais le but était surtout de construire une chaîne de données propre, du début à la fin, comme on le ferait dans une équipe data.

## Ce que j'ai découvert

**Novembre 2023 a été le mois le plus extrême depuis 1991.** Libreville a reçu 734 mm de pluie, soit 89 % de plus que la normale, et la Komo a passé 27 jours sur 30 au-dessus de son seuil d'alerte. Sur l'année, 2023 compte 53 jours d'alerte crue, presque le double de n'importe quelle autre année.

**La crue record ne vient pas de la pluie de Libreville.** Le débit le plus haut (2 157 m³/s) date de novembre 2000, alors que Libreville n'avait reçu que 20 % de pluie en plus ce mois-là. En novembre 2020, la pluie en ville était même normale, et la Komo a quand même passé 21 jours en alerte. La Komo réagit à la pluie tombée en amont, sur tout son bassin. Libreville fait donc face à deux risques différents : les fortes pluies sur la ville elle-même, et les crues venues de l'intérieur.

**Les années récentes concentrent plus de jours d'alerte.** De 2019 à 2023, la Komo a compté en moyenne environ 33 jours d'alerte par an, contre environ 16 entre 1997 et 2018. Je reste prudent : 30 ans de données simulées ne suffisent pas pour parler de tendance climatique.

**Le calendrier des pluies ressort très bien.** La grande saison sèche se voit nettement (34 à 36 mm en juillet-août), et octobre-novembre sont les mois les plus arrosés (350 à 387 mm), pour environ 2 590 mm par an.

## Ce que j'en retiens

Le plus gros apprentissage, c'est qu'une donnée présente n'est pas une donnée complète. En comptant les lignes année par année, j'ai découvert que l'API ne fournissait aucun débit avant 1997 pour mon point sur la Komo. Sans ce contrôle, j'aurais calculé des seuils de crue sur des données à moitié vides.

Pareil pour le point de mesure : mon premier choix donnait un débit moyen de 19 m³/s, beaucoup trop faible pour un fleuve. J'étais tombé sur un affluent. J'ai dû comparer les débits autour de Kango pour retrouver le lit principal.

J'ai aussi appris à travailler proprement avec Git : une branche par étape, une pull request relue à chaque fois, et quelques erreurs corrigées en route (dont un push forcé sur `main` que j'ai dû réparer).

## Comment j'ai travaillé sur les données

```
API Open-Meteo (météo + débit GloFAS)
        |
        v   script Python (dlt)
DuckDB, schéma raw
        |
        v   dbt
staging       -> types corrigés, noms clairs, jours sans débit retirés
intermediate  -> normales de pluie 1991-2020, seuils de crue de la Komo
marts         -> débit et météo jour par jour, bilan mensuel
        |
        v   MetricFlow
métriques     -> cumul de pluie, jours de forte pluie, jours d'alerte crue, débit max
```

Les seuils de crue sont calculés avec des centiles : la Komo est en vigilance au-dessus de 626 m³/s (dépassé 10 % du temps) et en alerte au-dessus de 728 m³/s (dépassé 5 % du temps). Une forte pluie, c'est 50 mm ou plus dans la journée.

Les métriques sont définies une seule fois dans le projet, avec MetricFlow. Tout le monde calcule donc « un jour d'alerte » de la même façon, et on peut interroger les chiffres sans écrire de SQL :

```
mf query --metrics jours_alerte_crue,cumul_pluie_mm --group-by metric_time__year
```

Côté qualité, le projet compte 28 tests automatiques : une ligne par jour, pas de valeur manquante, des valeurs dans des plages plausibles, l'ordre logique des seuils, et un test unitaire qui vérifie la règle de statut de crue sur des cas limites (un débit pile égal au seuil, par exemple). S'y ajoute un contrôle de fraîcheur qui prévient si les données n'ont pas été rechargées depuis plus de 2 jours.

Je tiens aussi un daily report pour chaque journée de travail, dans le dossier `reporting/`. C'est ma façon de travailler en entreprise, j'explique pourquoi dans ce dossier.

## Ce qu'il y a dans le dépôt

```
ingestion/            le script dlt qui charge les données dans DuckDB
meteo_gabon/          le projet dbt
  models/staging/     une vue par source
  models/intermediate/ les normales et les seuils
  models/marts/       les tables finales et le test unitaire
  models/semantic/    les métriques MetricFlow et le calendrier
reporting/            mes daily reports
requirements.txt      les versions exactes des outils
```

## Comment reproduire le projet ?

Il faut Python. Sous Windows, depuis le dossier du projet :

```
python -m venv .venv
.venv\Scripts\activate
pip install -r requirements.txt
python ingestion/ingestion_openmeteo.py
cd meteo_gabon
dbt deps
dbt build
```

Le script crée la base `data/meteo_gabon.duckdb` et y charge les données depuis 1991. `dbt build` construit ensuite toutes les tables et lance tous les tests.

## Limites

- Les données météo viennent d'une réanalyse (ERA5, une grille d'environ 25 km). Elle lisse les gros orages : une station à Libreville enregistrerait sans doute plus de jours de forte pluie. Les chiffres sont fiables pour comparer les années entre elles, moins pour l'intensité exacte.
- Les débits de la Komo sont simulés par le modèle GloFAS, pas mesurés sur le terrain, et ne sont disponibles qu'à partir de 1997 pour ce point.
- L'analyse est faite au mois. La petite saison sèche, qui dure à peu près un mois à cheval sur décembre et janvier, se voit donc mal.
- Pour l'instant, je lance l'ingestion à la main. La prochaine étape est de l'automatiser avec GitHub Actions, avec un `dbt build` à chaque pull request.

---

Un projet réalisé de bout en bout par Joseph Mondjeaux. [LinkedIn](https://www.linkedin.com/in/joseph-mondjeaux) · wenseslasmondjeaux@gmail.com
