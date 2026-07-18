# Projet Protection Analytics — Global Relief International (GRI)

Analyse MEAL (Suivi, Évaluation, Redevabilité, Apprentissage) du programme de **Protection** de GRI, à partir du classeur source `Protection_MEAL_DataLendo.xlsx`.

> ⚠️ **Toutes les données sont fictives et anonymisées** (identifiants type `BEN-0001`, aucune coordonnée géographique précise, aucune information permettant d'identifier une personne réelle), conformément aux principes de protection des données humanitaires (*do no harm*, minimisation, confidentialité). Projet réalisé à des fins de démonstration / formation.

**Date de référence des calculs : 18 juillet 2026** · **Dernier trimestre complet disponible : 2026-T2** (2026-T3 en cours, données partielles à la date de référence).

---

## 1. Contenu du dépôt

```
Livrables/
├── README.md                              ce fichier
├── resultats_analyses.json                résultats bruts des 18 requêtes (15 questions + 3 compléments)
├── synthese.json                          agrégats compacts utilisés pour rédiger le rapport/présentation
├── protection_meal.db                     base SQLite utilisée pour exécuter les requêtes SQL
│
├── sql/
│   ├── 00_toutes_les_requetes.sql         script consolidé : les 15 questions + 3 requêtes complémentaires
│   └── 01_schema.sql                      schéma des 4 tables + colonnes dérivées (documentation)
│
├── dataset/
│   ├── beneficiaires_enrichi.xlsx         dataset enrichi (4 feuilles) — colonnes dérivées incluses
│   └── beneficiaires_enrichi.csv          version CSV du dataset bénéficiaires enrichi
│
├── charts/                                8 graphiques (PNG) utilisés dans le rapport Word et la présentation
│
├── Rapport_Insights_Protection_GRI.docx   rapport d'analyse (contexte, méthodologie, insights, recommandations)
├── Presentation_Protection_GRI.pptx       présentation PowerPoint (11 slides) pour le département Protection
├── Dashboard_Protection_GRI.xlsx          tableau de bord Excel interactif (filtre par zone, tables, graphiques natifs)
└── dashboard_web/
    ├── index.html                         tableau de bord web autonome (HTML/CSS/JS, sans dépendance externe)
    └── data.json                          données agrégées consommées par index.html
```

---

## 2. Sources et schéma des données

Le classeur source `Protection_MEAL_DataLendo.xlsx` contient 4 tables et un onglet `Dashboard_MEAL` avec des indicateurs pré-calculés par formules.

| Table | Grain | Colonnes clés |
|---|---|---|
| `beneficiaires` | 1 ligne / bénéficiaire (300 lignes) | `id_beneficiaire`, `sexe`, `age`, `statut_deplacement`, `zone_intervention`, `categorie_vulnerabilite`, `handicap`, `type_prise_en_charge`, `montant_assistance_mensuel_usd`, `date_enregistrement`, `cohorte_enregistrement`, `date_sortie`, `statut` (Actif/Clôturé) |
| `zones_intervention` | 1 ligne / zone (5 lignes) | `zone`, `type_site`, `responsable_terrain`, `budget_alloue_usd`, `population_cible` |
| `suivis_trimestriels` | 1 ligne / bénéficiaire / trimestre (2 043 lignes) | `id_beneficiaire`, `trimestre` (AAAA-Tn), `date_evaluation`, `score_vulnerabilite` (0-100), `objectifs_plan_action_atteints_pct`, `agent_gestion_cas` |
| `sorties_programme` | 1 ligne / sortie (189 lignes) | `id_beneficiaire`, `date_sortie`, `type_sortie` (Volontaire/Involontaire), `raison_sortie`, `anciennete_mois` |

Relations : `beneficiaires.zone_intervention → zones_intervention.zone` ; `suivis_trimestriels.id_beneficiaire` et `sorties_programme.id_beneficiaire → beneficiaires.id_beneficiaire`.

---

## 3. Transformations et colonnes dérivées

Calculées sur la table `beneficiaires` (voir `dataset/beneficiaires_enrichi.xlsx` et `sql/01_schema.sql`) :

| Colonne | Calcul | Hypothèse |
|---|---|---|
| `duree_prise_en_charge_mois` | `(date_sortie ou date de référence) − date_enregistrement`, en mois (`/30.4375`) | Pour les cas actifs, la durée est calculée jusqu'à la date de référence (18/07/2026), pas jusqu'à aujourd'hui au sens strict — le jeu de données est figé à cette date. |
| `score_vulnerabilite_moyen` | Moyenne de `score_vulnerabilite` sur tous les trimestres disponibles pour ce bénéficiaire | — |
| `score_vulnerabilite_dernier` / `dernier_trimestre_suivi` | Dernier score connu, au dernier trimestre où le bénéficiaire a été évalué (peut être 2026-T3 si déjà évalué) | Utilisé pour la segmentation de risque (photo la plus à jour possible par individu). |
| `categorie_risque` | Faible (score < 40) / Moyen (40-70) / Élevé (> 70), sur `score_vulnerabilite_dernier` | Seuils repris de l'onglet `Dashboard_MEAL` du classeur source (Q14a/b/c). |
| `nb_suivis_total` | Nombre de trimestres évalués pour ce bénéficiaire | — |
| `suivi_dernier_trimestre_recu` | Vrai si évalué sur **2026-T2** (dernier trimestre *complet*) | 2026-T3 n'est pas utilisé comme référence de conformité : il n'est pas terminé à la date de référence (28 évaluations sur 111 actifs seulement) et pénaliserait injustement les bénéficiaires pas encore dus. Une alerte séparée et non bloquante est calculée pour 2026-T3 (voir Q13b). |
| `cas_chronique_18m` | Vrai si `duree_prise_en_charge_mois ≥ 18` | Seuil fourni dans l'énoncé de la question 5. |

---

## 4. Méthodologie d'analyse

1. Chargement des 4 tables sources dans une base **SQLite** (`protection_meal.db`), schéma identique à un SGBD relationnel standard.
2. Calcul des colonnes dérivées ci-dessus avec `pandas` et export du dataset enrichi.
3. Écriture et exécution de **15 requêtes SQL** répondant point par point aux questions du coordinateur Protection, plus 3 requêtes complémentaires utiles (classement global des zones, détail des raisons de sortie, alerte de conformité sur le trimestre en cours) — voir `sql/00_toutes_les_requetes.sql`.
4. Les résultats de chaque requête sont sauvegardés dans `resultats_analyses.json` (détail complet) et synthétisés dans `synthese.json` (agrégats utilisés pour la rédaction du rapport, de la présentation et des tableaux de bord).
5. Les graphiques (`charts/*.png`) sont générés avec `matplotlib`, à partir d'une palette catégorielle et de couleurs de statut validées pour l'accessibilité (contraste, distinction daltonisme).
6. Le rapport Word, la présentation PowerPoint et le tableau de bord Excel sont générés programmatiquement (`python-docx`, `python-pptx`, `openpyxl`) à partir des mêmes résultats consolidés, garantissant la cohérence des chiffres entre tous les livrables.
7. Le tableau de bord web (`dashboard_web/index.html`) est une page HTML/CSS/JS autonome (aucune dépendance externe, aucun CDN) qui recharge les données agrégées (`data.json`) et permet de filtrer les indicateurs par zone d'intervention, avec bascule clair/sombre.

### Correspondance questions ↔ requêtes SQL

| # | Question | Repère dans `00_toutes_les_requetes.sql` |
|---|---|---|
| 1 | Bénéficiaires actuellement actifs | Q1 |
| 2 | Sorties sur les 12 derniers mois | Q2 |
| 3 | Zones avec le taux de sortie le plus élevé | Q3 |
| 4 | Budget moyen alloué par zone | Q4 |
| 5 | Bénéficiaires pris en charge > 18 mois | Q5 |
| 6 | Classement des zones par score de vulnérabilité trimestriel | Q6 / Q6b |
| 7 | Top 10 meilleure progression (3 derniers trimestres) | Q7 |
| 8 | Bénéficiaires dont la vulnérabilité s'aggrave le plus | Q8 |
| 9 | Taux de sortie volontaire moyen par cohorte | Q9 |
| 10 | Zones avec le plus de nouveaux cas | Q10 |
| 11 | Proportion sorties volontaires vs involontaires | Q11 / Q11b |
| 12 | Distribution vulnérabilité vs durée de prise en charge | Q12 |
| 13 | Bénéficiaires actifs sans suivi trimestriel (alerte conformité) | Q13 (2026-T2, complet) / Q13b (2026-T3, en cours) |
| 14 | Segmentation par niveau de risque | Q14 |
| 15 | Tableau récapitulatif des KPI par zone et cohorte | Q15 |

---

## 5. Comment réutiliser ces livrables

- **Explorer les données** : ouvrir `dataset/beneficiaires_enrichi.xlsx` ou `Dashboard_Protection_GRI.xlsx` (tables filtrables via les flèches d'en-tête Excel).
- **Rejouer les requêtes** : ouvrir `protection_meal.db` avec n'importe quel client SQLite (DB Browser for SQLite, DBeaver, l'extension SQLite de VS Code…) et exécuter `sql/00_toutes_les_requetes.sql`.
- **Consulter le tableau de bord web** : ouvrir `dashboard_web/index.html` directement dans un navigateur (aucun serveur requis).
- **Mettre à jour l'analyse** avec de nouvelles données : remplacer `Protection_MEAL_DataLendo.xlsx`, adapter au besoin la date de référence et le dernier trimestre complet dans les scripts de génération, puis relancer la chaîne (chargement → SQL → synthèse → rapport / présentation / tableaux de bord).

---

## 6. Limites connues

- Le trimestre **2026-T3** est incomplet à la date de référence (18/07/2026) : les indicateurs qui utiliseraient ce trimestre comme référence de suivi « actuel » sous-estimeraient artificiellement la conformité. Le dashboard et le rapport distinguent explicitement 2026-T2 (référence de conformité) et 2026-T3 (alerte précoce, non bloquante).
- Le montant moyen d'assistance monétaire par zone (feuille `KPI_Par_Zone` / Q15) inclut les bénéficiaires ne recevant pas d'assistance cash (valeur 0) — un indicateur calculé uniquement sur les bénéficiaires cash est fourni séparément dans `synthese.json` (`montant_assistance_moyen_cash`) et dans le rapport Word.
- L'échantillon (300 bénéficiaires) est fictif et de taille modeste : les tendances par cohorte trimestrielle (Q9) portent parfois sur moins de 15 bénéficiaires et doivent être lues avec prudence statistique.
