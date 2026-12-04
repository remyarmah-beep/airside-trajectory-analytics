# Airside Trajectory Analytics

An end-to-end aviation data engineering and spatial analytics pipeline combining a **PostgreSQL / PostGIS** relational database with a **Python** geospatial engine for flight trajectory reconstruction, holding pattern/time estimation, and taxiway bottleneck prediction.

---

## Project Architecture

This repository is built in two integrated phases:

1. **Phase 1 — Relational & Spatial Database (`sql/`):** Conceptual/Physical data modeling (Merise MCD/MPD), PostgreSQL 14+ schema, PostGIS point geometries (`EPSG:4326`), spatial/temporal indexing, and automated PL/pgSQL operational triggers.
2. **Phase 2 — Trajectory & Congestion Engine (`src/`):** Python spatial analytics pipeline (`GeoPandas`, `Shapely`) connecting to PostGIS to reconstruct 4D flight paths, detect airborne holding patterns, and model airside taxiway bottlenecks.

---

## Database Schema

> *Note: Table and column names follow the original French Merise relational design; see the glossary below for English equivalents.*

```mermaid
erDiagram
    COMPAGNIE ||--o{ AVION : operates
    AEROPORT ||--o{ PISTE : has
    AEROPORT ||--o{ VOL : "departs from"
    AEROPORT ||--o{ VOL : "arrives at"
    PISTE |o--o{ VOL : assigned
    AVION ||--o{ VOL : flies
    VOL ||--o{ TRAJECTOIRE_ATM : tracks
    VOL ||--o{ SUBIT : experiences
    RETARD ||--o{ SUBIT : classifies
```

<!-- Uncomment once exported from Looping:
### Conceptual Data Model (MCD)
![Conceptual Data Model](docs/mcd.png)
-->

### French-to-English Table Glossary

| SQL Table (FR) | English Equivalent | Role in Pipeline |
| :--- | :--- | :--- |
| `Compagnie` | Airline | Carrier reference data (IATA code, origin country) |
| `Aeroport` | Airport | Airport metadata (IATA/ICAO codes, city, country) |
| `Piste` | Runway | Runway length, operational status (`OUVERTE`, `MAINTENANCE`, `FERMEE`) |
| `Avion` | Aircraft | Airframe registration, `icao24` transponder hex, model, capacity |
| `Vol` | Flight | Scheduled vs. actual timestamps, assigned runway, departure/arrival airports |
| `Trajectoire_atm` | ATM Telemetry | Timestamped 4D points (lat/lon, altitude, speed, heading, phase, PostGIS `geom`) |
| `Retard` | Delay Cause | Standardized delay catalog (`INTERNE` / `EXTERNE` categories) |
| `subit` | Flight Delays (Join) | Many-to-many link logging delay causes and impact duration per flight |

### Automated Integrity & Tracking Triggers (`sql/02_triggers.sql`)

* **`t_different_aero` / `t_timemachine`:** Enforce route validity (departure $\neq$ arrival) and chronological schedule consistency.
* **`t_secu_piste`:** Verifies that an assigned runway is `OUVERTE` and belongs to the flight's departure airport.
* **`t_delay` / `t_delay_subit`:** Automatically flag flights delayed $\ge 15$ minutes as `RETARDE` and log a pending `'A_DEFINIR'` delay record in `subit`.
* **`t_live_tracking`:** Auto-populates the PostGIS `GEOMETRY(Point, 4326)` column from incoming telemetry and synchronizes actual takeoff (`depart_reel`) and landing (`arrivee_reelle`) timestamps on `Vol`.

---

## Tech Stack & Prerequisites

* **Database:** PostgreSQL **14+** (required for `CREATE OR REPLACE TRIGGER`) with **PostGIS** extension
* **Spatial & Analytics (Phase 2):** Python, GeoPandas, Shapely, SQLAlchemy / psycopg

### Database Setup Order

```bash
psql -d your_db -f sql/01_schema.sql
psql -d your_db -f sql/02_triggers.sql
psql -d your_db -f sql/03_seed_data.sql
psql -d your_db -f sql/04_queries.sql
```

---

## Repository Structure

```text
airside-trajectory-analytics/
├── docs/                          # MCD / MPD exports (Looping)
├── sql/
│   ├── 01_schema.sql              # Tables, domain constraints, PostGIS & GIST/B-tree indexes
│   ├── 02_triggers.sql            # PL/pgSQL operational triggers (idempotent)
│   ├── 03_seed_data.sql           # Reference & flight telemetry seed scripts
│   └── 04_queries.sql             # Analytical SQL queries (CTEs, Window Functions, KPIs)
├── src/
│   └── trajectory_reconstruction.py  # Phase 2 Python spatial analytics engine
└── README.md
```

---

## Project Roadmap

* [x] Relational schema & PostGIS spatial indexing (`01_schema.sql`)
* [x] Operational integrity & live-tracking triggers (`02_triggers.sql`)
* [ ] Export and embed Looping MCD / MPD diagrams (`docs/`)
* [ ] Populate reference and sample trajectory datasets (`03_seed_data.sql`)
* [ ] Analytical SQL queries: delay breakdowns, runway utilization, and Window Function KPIs (`04_queries.sql`)
* [ ] Python trajectory reconstruction & holding pattern/time estimation (`src/`)
* [ ] Taxiway queue and airside bottleneck prediction (`src/`)
