-- ============================================================================
-- Projet Protection Analytics -- Global Relief International (GRI)
-- Requetes SQL repondant aux 15 questions du coordinateur Protection
-- Moteur : SQLite (schema identique a un SGBD relationnel standard)
-- Tables : beneficiaires, zones_intervention, suivis_trimestriels, sorties_programme
-- Date de reference des calculs : 2026-07-18 | Dernier trimestre dispo : 2026-T2
-- ============================================================================

-- ----------------------------------------------------------------------------
-- Q1 : Combien de beneficiaires sont actuellement actifs dans le programme de protection ?
-- ----------------------------------------------------------------------------
SELECT COUNT(*) AS beneficiaires_actifs
FROM beneficiaires
WHERE statut = 'Actif';

-- ----------------------------------------------------------------------------
-- Q2 : Combien de sorties (clotures de cas) avons-nous eu sur les 12 derniers mois ?
-- ----------------------------------------------------------------------------
SELECT COUNT(*) AS sorties_12_derniers_mois
FROM sorties_programme
WHERE date_sortie >= date((SELECT valeur FROM parametres WHERE cle = 'date_reference'), '-12 months')
  AND date_sortie <= (SELECT valeur FROM parametres WHERE cle = 'date_reference');

-- ----------------------------------------------------------------------------
-- Q3 : Quelles zones d'intervention ont le taux de sortie le plus eleve ?
-- ----------------------------------------------------------------------------
SELECT
  b.zone_intervention,
  COUNT(DISTINCT b.id_beneficiaire) AS total_beneficiaires,
  COUNT(DISTINCT s.id_beneficiaire) AS total_sorties,
  ROUND(100.0 * COUNT(DISTINCT s.id_beneficiaire) / COUNT(DISTINCT b.id_beneficiaire), 1) AS taux_sortie_pct
FROM beneficiaires b
LEFT JOIN sorties_programme s ON s.id_beneficiaire = b.id_beneficiaire
GROUP BY b.zone_intervention
ORDER BY taux_sortie_pct DESC;

-- ----------------------------------------------------------------------------
-- Q4 : Quel est le budget moyen alloue par zone d'intervention ?
-- ----------------------------------------------------------------------------
SELECT
  ROUND(AVG(budget_alloue_usd), 0) AS budget_moyen_usd,
  MIN(budget_alloue_usd) AS budget_min_usd,
  MAX(budget_alloue_usd) AS budget_max_usd,
  COUNT(*) AS nb_zones
FROM zones_intervention;

-- ----------------------------------------------------------------------------
-- Q5 : Quels beneficiaires sont pris en charge depuis plus de 18 mois (cas chroniques) ?
-- ----------------------------------------------------------------------------
SELECT
  id_beneficiaire, zone_intervention, categorie_vulnerabilite, statut,
  duree_prise_en_charge_mois
FROM beneficiaires
WHERE duree_prise_en_charge_mois >= 18
ORDER BY duree_prise_en_charge_mois DESC;

-- ----------------------------------------------------------------------------
-- Q6 : Classez les zones d'intervention par score de vulnerabilite moyen trimestriel.
-- ----------------------------------------------------------------------------
SELECT
  zone_intervention,
  trimestre,
  ROUND(AVG(score_vulnerabilite), 1) AS score_vulnerabilite_moyen
FROM suivis_trimestriels
GROUP BY zone_intervention, trimestre
ORDER BY trimestre, score_vulnerabilite_moyen DESC;

-- ----------------------------------------------------------------------------
-- Q6b : Classement global des zones par score de vulnerabilite moyen (tous trimestres confondus)
-- ----------------------------------------------------------------------------
SELECT
  zone_intervention,
  ROUND(AVG(score_vulnerabilite), 1) AS score_vulnerabilite_moyen_global,
  COUNT(*) AS nb_evaluations
FROM suivis_trimestriels
GROUP BY zone_intervention
ORDER BY score_vulnerabilite_moyen_global DESC;

-- ----------------------------------------------------------------------------
-- Q7 : Identifiez les 10 beneficiaires ayant montre la meilleure progression (baisse du score de vulnerabilite) sur les 3 derniers trimestres.
-- ----------------------------------------------------------------------------
WITH derniers_trimestres AS (
  SELECT DISTINCT trimestre FROM suivis_trimestriels ORDER BY trimestre DESC LIMIT 3
),
bornes AS (
  SELECT MIN(trimestre) AS trim_min, MAX(trimestre) AS trim_max FROM derniers_trimestres
),
scores_bornes AS (
  SELECT s.id_beneficiaire,
         MAX(CASE WHEN s.trimestre = b.trim_min THEN s.score_vulnerabilite END) AS score_debut,
         MAX(CASE WHEN s.trimestre = b.trim_max THEN s.score_vulnerabilite END) AS score_fin
  FROM suivis_trimestriels s, bornes b
  WHERE s.trimestre IN (SELECT trimestre FROM derniers_trimestres)
  GROUP BY s.id_beneficiaire
)
SELECT
  sb.id_beneficiaire,
  bf.zone_intervention,
  bf.categorie_vulnerabilite,
  sb.score_debut,
  sb.score_fin,
  (sb.score_debut - sb.score_fin) AS baisse_score
FROM scores_bornes sb
JOIN beneficiaires bf ON bf.id_beneficiaire = sb.id_beneficiaire
WHERE sb.score_debut IS NOT NULL AND sb.score_fin IS NOT NULL
ORDER BY baisse_score DESC
LIMIT 10;

-- ----------------------------------------------------------------------------
-- Q8 : Identifiez les beneficiaires dont la vulnerabilite s'aggrave le plus, et leur zone d'intervention.
-- ----------------------------------------------------------------------------
WITH derniers_trimestres AS (
  SELECT DISTINCT trimestre FROM suivis_trimestriels ORDER BY trimestre DESC LIMIT 3
),
bornes AS (
  SELECT MIN(trimestre) AS trim_min, MAX(trimestre) AS trim_max FROM derniers_trimestres
),
scores_bornes AS (
  SELECT s.id_beneficiaire,
         MAX(CASE WHEN s.trimestre = b.trim_min THEN s.score_vulnerabilite END) AS score_debut,
         MAX(CASE WHEN s.trimestre = b.trim_max THEN s.score_vulnerabilite END) AS score_fin
  FROM suivis_trimestriels s, bornes b
  WHERE s.trimestre IN (SELECT trimestre FROM derniers_trimestres)
  GROUP BY s.id_beneficiaire
)
SELECT
  sb.id_beneficiaire,
  bf.zone_intervention,
  bf.categorie_vulnerabilite,
  sb.score_debut,
  sb.score_fin,
  (sb.score_fin - sb.score_debut) AS hausse_score
FROM scores_bornes sb
JOIN beneficiaires bf ON bf.id_beneficiaire = sb.id_beneficiaire
WHERE sb.score_debut IS NOT NULL AND sb.score_fin IS NOT NULL
ORDER BY hausse_score DESC
LIMIT 10;

-- ----------------------------------------------------------------------------
-- Q9 : Calculez le taux de sortie reussie (volontaire) moyen par cohorte d'enregistrement.
-- ----------------------------------------------------------------------------
SELECT
  b.cohorte_enregistrement,
  COUNT(DISTINCT b.id_beneficiaire) AS total_beneficiaires,
  COUNT(DISTINCT CASE WHEN s.type_sortie = 'Volontaire' THEN s.id_beneficiaire END) AS sorties_volontaires,
  ROUND(100.0 * COUNT(DISTINCT CASE WHEN s.type_sortie = 'Volontaire' THEN s.id_beneficiaire END)
        / COUNT(DISTINCT b.id_beneficiaire), 1) AS taux_sortie_volontaire_pct
FROM beneficiaires b
LEFT JOIN sorties_programme s ON s.id_beneficiaire = b.id_beneficiaire
GROUP BY b.cohorte_enregistrement
ORDER BY b.cohorte_enregistrement;

-- ----------------------------------------------------------------------------
-- Q10 : Quelles zones enregistrent le plus de nouveaux cas ? (12 derniers mois)
-- ----------------------------------------------------------------------------
SELECT
  zone_intervention,
  COUNT(*) AS nouveaux_cas_12_mois
FROM beneficiaires
WHERE date_enregistrement >= date((SELECT valeur FROM parametres WHERE cle = 'date_reference'), '-12 months')
  AND date_enregistrement <= (SELECT valeur FROM parametres WHERE cle = 'date_reference')
GROUP BY zone_intervention
ORDER BY nouveaux_cas_12_mois DESC;

-- ----------------------------------------------------------------------------
-- Q11 : Quelle proportion des sorties est volontaire (reussie) vs involontaire (abandon/exclusion) ?
-- ----------------------------------------------------------------------------
SELECT
  type_sortie,
  COUNT(*) AS nb_sorties,
  ROUND(100.0 * COUNT(*) / (SELECT COUNT(*) FROM sorties_programme), 1) AS proportion_pct
FROM sorties_programme
GROUP BY type_sortie
ORDER BY nb_sorties DESC;

-- ----------------------------------------------------------------------------
-- Q11b : Detail des raisons de sortie par type
-- ----------------------------------------------------------------------------
SELECT
  type_sortie,
  raison_sortie,
  COUNT(*) AS nb
FROM sorties_programme
GROUP BY type_sortie, raison_sortie
ORDER BY type_sortie, nb DESC;

-- ----------------------------------------------------------------------------
-- Q12 : Quelle est la distribution des categories de vulnerabilite selon la duree de prise en charge ?
-- ----------------------------------------------------------------------------
SELECT
  categorie_vulnerabilite,
  COUNT(*) AS nb_beneficiaires,
  ROUND(AVG(duree_prise_en_charge_mois), 1) AS duree_moyenne_mois,
  ROUND(MIN(duree_prise_en_charge_mois), 1) AS duree_min_mois,
  ROUND(MAX(duree_prise_en_charge_mois), 1) AS duree_max_mois
FROM beneficiaires
GROUP BY categorie_vulnerabilite
ORDER BY duree_moyenne_mois DESC;

-- ----------------------------------------------------------------------------
-- Q13 : Quels beneficiaires actifs n'ont pas encore recu de suivi trimestriel au cours du dernier trimestre (alerte de conformite de suivi) ?
-- ----------------------------------------------------------------------------
SELECT
  id_beneficiaire, zone_intervention, categorie_vulnerabilite, cohorte_enregistrement
FROM beneficiaires
WHERE statut = 'Actif'
  AND suivi_dernier_trimestre_recu = 0
ORDER BY zone_intervention, id_beneficiaire;

-- ----------------------------------------------------------------------------
-- Q13b : Alerte complementaire : beneficiaires actifs pas encore evalues sur le trimestre en cours (2026-T3, encore incomplet a la date de reference)
-- ----------------------------------------------------------------------------
SELECT
  b.id_beneficiaire, b.zone_intervention, b.categorie_vulnerabilite, b.categorie_risque
FROM beneficiaires b
WHERE b.statut = 'Actif'
  AND b.id_beneficiaire NOT IN (SELECT id_beneficiaire FROM suivis_trimestriels WHERE trimestre = '2026-T3')
ORDER BY b.zone_intervention, b.id_beneficiaire;

-- ----------------------------------------------------------------------------
-- Q14 : Segmentez les beneficiaires par niveau de risque : faible / moyen / eleve.
-- ----------------------------------------------------------------------------
SELECT
  categorie_risque,
  COUNT(*) AS nb_beneficiaires,
  ROUND(100.0 * COUNT(*) / (SELECT COUNT(*) FROM beneficiaires), 1) AS proportion_pct,
  SUM(CASE WHEN statut = 'Actif' THEN 1 ELSE 0 END) AS dont_actifs
FROM beneficiaires
GROUP BY categorie_risque
ORDER BY
  CASE categorie_risque WHEN 'Eleve' THEN 1 WHEN 'Moyen' THEN 2 WHEN 'Faible' THEN 3 ELSE 4 END;

-- ----------------------------------------------------------------------------
-- Q15 : Tableau recapitulatif des indicateurs MEAL (KPI) par zone d'intervention et par cohorte d'enregistrement.
-- ----------------------------------------------------------------------------
SELECT
  b.zone_intervention,
  b.cohorte_enregistrement,
  COUNT(*) AS nb_beneficiaires,
  SUM(CASE WHEN b.statut = 'Actif' THEN 1 ELSE 0 END) AS nb_actifs,
  SUM(CASE WHEN b.statut != 'Actif' THEN 1 ELSE 0 END) AS nb_clotures,
  ROUND(AVG(b.score_vulnerabilite_dernier), 1) AS score_vulnerabilite_moyen,
  ROUND(AVG(b.duree_prise_en_charge_mois), 1) AS duree_moyenne_mois,
  ROUND(AVG(b.montant_assistance_mensuel_usd), 0) AS assistance_moyenne_usd
FROM beneficiaires b
GROUP BY b.zone_intervention, b.cohorte_enregistrement
ORDER BY b.zone_intervention, b.cohorte_enregistrement;
