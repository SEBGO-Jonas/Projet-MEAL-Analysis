-- ============================================================================
-- Schema des tables sources (issues de Protection_MEAL_DataLendo.xlsx)
-- ============================================================================

CREATE TABLE zones_intervention (
    zone                TEXT PRIMARY KEY,
    type_site           TEXT,
    responsable_terrain TEXT,
    budget_alloue_usd   INTEGER,
    population_cible    INTEGER
);

CREATE TABLE beneficiaires (
    id_beneficiaire                 TEXT PRIMARY KEY,
    sexe                            TEXT,
    age                             INTEGER,
    statut_deplacement              TEXT,
    zone_intervention               TEXT REFERENCES zones_intervention(zone),
    categorie_vulnerabilite         TEXT,
    handicap                        TEXT,
    type_prise_en_charge            TEXT,
    montant_assistance_mensuel_usd  INTEGER,
    date_enregistrement              DATE,
    cohorte_enregistrement           TEXT,
    date_sortie                       DATE,
    statut                            TEXT,          -- 'Actif' / 'Cloture'
    -- colonnes derivees (voir 01_load_and_enrich / dataset enrichi) :
    duree_prise_en_charge_mois        REAL,
    score_vulnerabilite_moyen         REAL,
    score_vulnerabilite_dernier       REAL,
    dernier_trimestre_suivi           TEXT,
    categorie_risque                  TEXT,          -- Faible / Moyen / Eleve
    nb_suivis_total                    INTEGER,
    suivi_dernier_trimestre_recu       BOOLEAN,
    cas_chronique_18m                  BOOLEAN
);

CREATE TABLE suivis_trimestriels (
    id_beneficiaire                     TEXT REFERENCES beneficiaires(id_beneficiaire),
    zone_intervention                   TEXT,
    categorie_vulnerabilite             TEXT,
    trimestre                           TEXT,          -- ex '2025-T1'
    date_evaluation                     DATE,
    score_vulnerabilite                 INTEGER,
    objectifs_plan_action_atteints_pct  INTEGER,
    agent_gestion_cas                   TEXT
);

CREATE TABLE sorties_programme (
    id_beneficiaire          TEXT REFERENCES beneficiaires(id_beneficiaire),
    zone_intervention        TEXT,
    categorie_vulnerabilite  TEXT,
    date_sortie               DATE,
    type_sortie                TEXT,        -- 'Volontaire' / 'Involontaire'
    raison_sortie               TEXT,
    anciennete_mois              REAL
);
