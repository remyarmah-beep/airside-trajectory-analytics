-- =====================================================================
-- Civil Air Trajectory & Flow Analyzer - PostgreSQL / PL/pgSQL Triggers
-- File: sql/02_triggers.sql
-- Prerequisite: Run sql/01_schema.sql first
-- =====================================================================

-- ==========================================
-- 3. TRIGGER FUNCTIONS & TRIGGERS (PL/pgSQL)
-- ==========================================

-- 3.1 T_differentAero: Departure != Arrival
CREATE OR REPLACE FUNCTION fn_different_aero()
RETURNS TRIGGER AS $$
BEGIN
    IF NEW.code_aeroport = NEW.code_aeroport_1 THEN
        RAISE EXCEPTION 'Erreur : Aeroport de depart = Aeroport d''arrivee.'
            USING ERRCODE = 'P0010';
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE OR REPLACE TRIGGER t_different_aero
BEFORE INSERT OR UPDATE ON Vol
FOR EACH ROW EXECUTE FUNCTION fn_different_aero();

-- 3.2 T_timemachine: Chronological consistency
CREATE OR REPLACE FUNCTION fn_timemachine()
RETURNS TRIGGER AS $$
BEGIN
    IF NEW.depart_prevu >= NEW.arrivee_prevue THEN
        RAISE EXCEPTION 'Erreur : l''heure de depart est apres l''heure d''arrivee.'
            USING ERRCODE = 'P0011';
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE  OR REPLACE TRIGGER t_timemachine
BEFORE INSERT OR UPDATE ON Vol
FOR EACH ROW EXECUTE FUNCTION fn_timemachine();

-- 3.3 T_secuPiste: Runway must be OPEN and belong to departure airport
CREATE OR REPLACE FUNCTION fn_secu_piste()
RETURNS TRIGGER AS $$
DECLARE
    att_statut VARCHAR(20);
    att_aero CHAR(3);
BEGIN
    IF NEW.id_piste IS NOT NULL THEN
        SELECT statut_piste, code_aeroport
        INTO att_statut, att_aero
        FROM Piste
        WHERE id_piste = NEW.id_piste;

        IF att_statut <> 'OUVERTE' OR att_aero <> NEW.code_aeroport THEN
            RAISE EXCEPTION 'Erreur : piste indisponible ou mauvais aeroport.'
                USING ERRCODE = 'P0012';
        END IF;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE OR REPLACE TRIGGER t_secu_piste
BEFORE INSERT OR UPDATE ON Vol
FOR EACH ROW EXECUTE FUNCTION fn_secu_piste();

-- 3.4 T_delay: Auto-flag flight as RETARDE if delay >= 15 min
CREATE OR REPLACE FUNCTION fn_delay_statut()
RETURNS TRIGGER AS $$
BEGIN
    IF EXTRACT(EPOCH FROM (NEW.depart_reel - NEW.depart_prevu)) / 60.0 >= 15
       AND NEW.statut_vol NOT IN ('TERMINE', 'ANNULE') THEN
        NEW.statut_vol := 'RETARDE';
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE OR REPLACE TRIGGER t_delay
BEFORE INSERT OR UPDATE ON Vol
FOR EACH ROW EXECUTE FUNCTION fn_delay_statut();

-- 3.5 T_delay_subit: Auto-log 'A_DEFINIR' delay in subit
CREATE OR REPLACE FUNCTION fn_delay_subit()
RETURNS TRIGGER AS $$
DECLARE
    nbr INTEGER := 0;
    delay_min DOUBLE PRECISION;
BEGIN
    delay_min := EXTRACT(EPOCH FROM (NEW.depart_reel - NEW.depart_prevu)) / 60.0;

    IF delay_min >= 15 AND NEW.statut_vol <> 'ANNULE' THEN
        SELECT COUNT(*)
        INTO nbr
        FROM subit
        WHERE id_vol = NEW.id_vol
          AND code_cause = 'A_DEFINIR';

        IF nbr = 0 THEN
            INSERT INTO subit (id_vol, code_cause, duree_impact_min)
            VALUES (NEW.id_vol, 'A_DEFINIR', ROUND(delay_min)::INTEGER);
        END IF;
    END IF;
    RETURN NULL;
END;
$$ LANGUAGE plpgsql;

CREATE OR REPLACE TRIGGER t_delay_subit
AFTER INSERT OR UPDATE ON Vol
FOR EACH ROW EXECUTE FUNCTION fn_delay_subit();

-- 3.6 T_liveTracking: Auto-build PostGIS Point & sync Vol takeoff/landing
CREATE OR REPLACE FUNCTION fn_live_tracking()
RETURNS TRIGGER AS $$
DECLARE
    depart_new TIMESTAMPTZ;
    arrivee_new TIMESTAMPTZ;
BEGIN
    -- Automatically populate PostGIS geometry from lat/lon
    IF NEW.geom IS NULL THEN
        NEW.geom := ST_SetSRID(ST_MakePoint(NEW.longitude, NEW.latitude), 4326);
    END IF;

    SELECT depart_reel, arrivee_reelle
    INTO depart_new, arrivee_new
    FROM Vol
    WHERE id_vol = NEW.id_vol;

    IF NEW.au_sol = FALSE AND depart_new IS NULL THEN
        UPDATE Vol
        SET statut_vol = 'EN_COURS', depart_reel = NEW.horodatage
        WHERE id_vol = NEW.id_vol;
    ELSIF NEW.au_sol = TRUE AND depart_new IS NOT NULL AND arrivee_new IS NULL THEN
        UPDATE Vol
        SET statut_vol = 'TERMINE', arrivee_reelle = NEW.horodatage
        WHERE id_vol = NEW.id_vol;
    END IF;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE OR REPLACE TRIGGER t_live_tracking
BEFORE INSERT ON Trajectoire_atm
FOR EACH ROW EXECUTE FUNCTION fn_live_tracking();
