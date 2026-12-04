"""
Airside Trajectory Analytics — Spatial & Prediction Engine (Phase 2)

Planned pipeline modules connecting to PostgreSQL / PostGIS:
1. 01_ingest_opensky.py     — OpenSky ADS-B ETL & bulk load into Vol / Trajectoire_atm.
2. 02_trajectory_builder.py  — LineString reconstruction, outlier filtering & kinematics.
3. 03_bottleneck_detector.py — Taxi-out queues, holding patterns (>360°) & TMA hotspots.
4. 04_predictor.py           — Dead-reckoning baseline, corridor clustering & ETA modeling.
5. app.py                    — Interactive 2D/3D Streamlit dashboard for trajectories & KPIs.

Target stack: Python, SQLAlchemy / psycopg2, GeoPandas, Shapely, Streamlit, PyDeck / Folium.
"""

# TODO (01_ingest_opensky): Connect to PostGIS, normalize OpenSky ADS-B vectors, and bulk-insert
# TODO (02_trajectory_builder): Query Trajectoire_atm via GIST index and build Shapely LineStrings
# TODO (03_bottleneck_detector): Measure taxi-out queues, detect holding loops, and aggregate TMA grid density
# TODO (04_predictor): Project short-term positions (t+5m), cluster O-D corridors, and estimate ETA
# TODO (app): Build Streamlit + PyDeck/Folium map displaying 3D paths, bottlenecks, and delay KPIs
