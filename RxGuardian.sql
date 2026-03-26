CREATE SCHEMA IF NOT EXISTS `rxguardian-478023.rxguardian`
  OPTIONS(location = 'US');
CREATE OR REPLACE TABLE `rxguardian-478023.rxguardian.rxg_params` AS
SELECT 2.0 AS coactive_hours;
CREATE OR REPLACE TABLE `rxguardian-478023.rxguardian.rxg_drug_map` AS
SELECT * FROM UNNEST(ARRAY<STRUCT<src_name STRING, generic STRING, class STRING, source STRING>>[
  ('warfarin','warfarin','warfarin','seed'),
  ('coumadin','warfarin','warfarin','seed'),
  ('apixaban','apixaban','doac','seed'),
  ('eliquis','apixaban','doac','seed'),
  ('rivaroxaban','rivaroxaban','doac','seed'),
  ('xarelto','rivaroxaban','doac','seed'),
  ('dabigatran','dabigatran','doac','seed'),
  ('pradaxa','dabigatran','doac','seed'),
  ('edoxaban','edoxaban','doac','seed'),
  ('savaysa','edoxaban','doac','seed'),
  ('aspirin','aspirin','antiplatelet','seed'),
  ('ibuprofen','ibuprofen','nsaid','seed'),
  ('naproxen','naproxen','nsaid','seed'),
  ('ketorolac','ketorolac','nsaid','seed'),
  ('lorazepam','lorazepam','benzodiazepine','seed'),
  ('diazepam','diazepam','benzodiazepine','seed'),
  ('alprazolam','alprazolam','benzodiazepine','seed'),
  ('clonazepam','clonazepam','benzodiazepine','seed'),
  ('morphine','morphine','opioid','seed'),
  ('hydromorphone','hydromorphone','opioid','seed'),
  ('fentanyl','fentanyl','opioid','seed'),
  ('oxycodone','oxycodone','opioid','seed'),
  ('sertraline','sertraline','ssri','seed'),
  ('zoloft','sertraline','ssri','seed'),
  ('fluoxetine','fluoxetine','ssri','seed'),
  ('prozac','fluoxetine','ssri','seed'),
  ('citalopram','citalopram','ssri','seed'),
  ('escitalopram','escitalopram','ssri','seed'),
  ('paroxetine','paroxetine','ssri','seed'),
  ('amiodarone','amiodarone','antiarrhythmic','seed'),
  ('trimethoprim-sulfamethoxazole','trimethoprim-sulfamethoxazole','antibiotic','seed'),
  ('tmp-smx','trimethoprim-sulfamethoxazole','antibiotic','seed'),
  ('bactrim','trimethoprim-sulfamethoxazole','antibiotic','seed'),
  ('septra','trimethoprim-sulfamethoxazole','antibiotic','seed'),
  ('diphenhydramine','diphenhydramine','anticholinergic','seed'),
  ('hydroxyzine','hydroxyzine','anticholinergic','seed'),
  ('meclizine','meclizine','anticholinergic','seed'),
  ('dicyclomine','dicyclomine','anticholinergic','seed'),
  ('hyoscyamine','hyoscyamine','anticholinergic','seed')
]);
CREATE OR REPLACE TABLE `rxguardian-478023.rxguardian.rxg_rules` AS
SELECT * FROM UNNEST(ARRAY<STRUCT<
    rule_id STRING,
    rule_type STRING,
    left_generic STRING,
    left_class STRING,
    right_generic STRING,
    right_class STRING,
    min_age INT64,
    severity STRING,
    evidence STRING,
    rationale STRING,
    source STRING
>>[
  ('R001','generic+class','warfarin',NULL,NULL,'nsaid',NULL,'major',
   'AGS Beers 2023 Tables 2 & 5',
   'NSAIDs with anticoagulants increase major and GI bleeding; avoid or add gastroprotection if unavoidable.',
   'American Geriatrics Society Beers Criteria (2023)'),
  ('R002','generic+generic','warfarin',NULL,'aspirin',NULL,NULL,'major',
   'AGS Beers 2023 Table 2',
   'Antiplatelet with warfarin markedly increases bleeding; avoid unless compelling, time-limited indication.',
   'American Geriatrics Society Beers Criteria (2023)'),
  ('R003','generic+class','warfarin',NULL,NULL,'ssri',NULL,'major',
   'AGS Beers 2023 Table 5',
   'SSRIs increase bleeding with warfarin; closer INR or bleeding monitoring.',
   'American Geriatrics Society Beers Criteria (2023)'),
  ('R004','generic+generic','warfarin',NULL,'amiodarone',NULL,NULL,'major',
   'AGS Beers 2023 Table 5',
   'Amiodarone inhibits warfarin metabolism, increases INR; reduce dose and monitor.',
   'American Geriatrics Society Beers Criteria (2023)'),
  ('R005','generic+generic','warfarin',NULL,'trimethoprim-sulfamethoxazole',NULL,NULL,'major',
   'AGS Beers 2023 Table 5',
   'TMP-SMX increases warfarin effect; avoid or adjust dose with close INR monitoring.',
   'American Geriatrics Society Beers Criteria (2023)'),
  ('R006','class+generic',NULL,'doac','aspirin',NULL,NULL,'moderate',
   'AGS Beers 2023 narrative/anticoagulation summary',
   'Combination raises bleeding risk; prefer monotherapy unless clear indication.',
   'American Geriatrics Society Beers Criteria (2023)'),
  ('R007','class+class',NULL,'opioid',NULL,'benzodiazepine',NULL,'major',
   'AGS Beers 2023 Table 5',
   'Concomitant use increases risk of severe sedation, respiratory depression, and death.',
   'American Geriatrics Society Beers Criteria (2023)'),
  ('R008','class+class',NULL,'nsaid',NULL,'nsaid',NULL,'minor',
   'Clinical duplication',
   'Avoid duplicate NSAIDs; overlapping toxicity without added benefit.',
   'Clinical consensus'),
  ('R009','class+class',NULL,'anticholinergic',NULL,'anticholinergic',65,'moderate',
   'AGS Beers 2023 Tables 2,3,5',
   'Cumulative anticholinergic burden increases cognitive adverse effects, delirium, and falls in older adults.',
   'American Geriatrics Society Beers Criteria (2023)')
]);
CREATE OR REPLACE VIEW `rxguardian-478023.rxguardian.rxg_source_meds` AS
SELECT
  m.subject_id,
  m.hadm_id,
  m.src_mod,
  m.src_table,
  LOWER(m.raw_name) AS raw_name,
  dm.generic,
  dm.class,
  m.start_time,
  m.end_time,
  m.route
FROM (
  SELECT
    pr.subject_id,
    pr.hadm_id,
    'hosp' AS src_mod,
    'prescriptions' AS src_table,
    pr.drug AS raw_name,
    TIMESTAMP(pr.starttime) AS start_time,
    TIMESTAMP(pr.stoptime)  AS end_time,
    pr.route
  FROM `physionet-data.mimiciv_3_1_hosp.prescriptions` pr
  WHERE pr.hadm_id IS NOT NULL
    AND pr.starttime IS NOT NULL
    AND pr.stoptime  IS NOT NULL
    AND pr.stoptime  > pr.starttime
  UNION ALL
  SELECT
    ie.subject_id,
    ie.hadm_id,
    'icu' AS src_mod,
    'inputevents' AS src_table,
    di.label AS raw_name,
    TIMESTAMP(ie.starttime) AS start_time,
    TIMESTAMP(ie.endtime)   AS end_time,
    'IV' AS route
  FROM `physionet-data.mimiciv_3_1_icu.inputevents` ie
  JOIN `physionet-data.mimiciv_3_1_icu.d_items` di USING (itemid)
  WHERE ie.hadm_id IS NOT NULL
    AND ie.starttime IS NOT NULL
    AND ie.endtime   IS NOT NULL
    AND ie.endtime   > ie.starttime
) AS m
LEFT JOIN `rxguardian-478023.rxguardian.rxg_drug_map` dm
  ON LOWER(m.raw_name) = dm.src_name
WHERE dm.generic IS NOT NULL;
CREATE OR REPLACE VIEW `rxguardian-478023.rxguardian.rxg_pairs_coactive` AS
WITH p AS (SELECT * FROM `rxguardian-478023.rxguardian.rxg_params`)
SELECT
  a.subject_id,
  a.hadm_id,
  CASE WHEN a.generic < b.generic THEN a.generic ELSE b.generic END AS drug_a,
  CASE WHEN a.generic < b.generic THEN b.generic ELSE a.generic END AS drug_b,
  CASE WHEN a.generic < b.generic THEN a.class   ELSE b.class   END AS class_a,
  CASE WHEN a.generic < b.generic THEN b.class   ELSE a.class   END AS class_b,
  TIMESTAMP_DIFF(
    LEAST(a.end_time, b.end_time),
    GREATEST(a.start_time, b.start_time),
    SECOND
  ) / 3600.0 AS overlap_hours
FROM `rxguardian-478023.rxguardian.rxg_source_meds` a
JOIN `rxguardian-478023.rxguardian.rxg_source_meds` b
  ON a.subject_id = b.subject_id
 AND a.hadm_id   = b.hadm_id
 AND a.generic   < b.generic
WHERE
  GREATEST(a.start_time, b.start_time) < LEAST(a.end_time, b.end_time)
  AND TIMESTAMP_DIFF(
        LEAST(a.end_time, b.end_time),
        GREATEST(a.start_time, b.start_time),
        SECOND
      ) / 3600.0 >= (SELECT coactive_hours FROM p);
CREATE OR REPLACE VIEW `rxguardian-478023.rxguardian.rxg_interactions` AS
WITH pairs AS (
  SELECT * FROM `rxguardian-478023.rxguardian.rxg_pairs_coactive`
),
rules AS (
  SELECT * FROM `rxguardian-478023.rxguardian.rxg_rules`
),
patients AS (
  SELECT subject_id, anchor_age
  FROM `physionet-data.mimiciv_3_1_hosp.patients`
)
SELECT
  pairs.subject_id,
  pairs.hadm_id,
  pairs.drug_a,
  pairs.drug_b,
  pairs.class_a,
  pairs.class_b,
  pairs.overlap_hours,
  rules.rule_id,
  rules.rule_type,
  rules.severity,
  rules.evidence,
  rules.rationale,
  rules.source,
  rules.min_age
FROM pairs
JOIN rules
ON (
     (rules.rule_type = 'generic+generic' AND (
       (pairs.drug_a = rules.left_generic  AND pairs.drug_b = rules.right_generic) OR
       (pairs.drug_b = rules.left_generic  AND pairs.drug_a = rules.right_generic)
     ))
     OR
     (rules.rule_type = 'generic+class' AND (
       (pairs.drug_a = rules.left_generic  AND pairs.class_b = rules.right_class) OR
       (pairs.drug_b = rules.left_generic  AND pairs.class_a = rules.right_class)
     ))
     OR
     (rules.rule_type = 'class+generic' AND (
       (pairs.class_a = rules.left_class   AND pairs.drug_b = rules.right_generic) OR
       (pairs.class_b = rules.left_class   AND pairs.drug_a = rules.right_generic)
     ))
     OR
     (rules.rule_type = 'class+class' AND (
       (pairs.class_a = rules.left_class   AND pairs.class_b = rules.right_class) OR
       (pairs.class_b = rules.left_class   AND pairs.class_a = rules.right_class)
     ))
   )
JOIN patients ON pairs.subject_id = patients.subject_id
WHERE (rules.min_age IS NULL OR patients.anchor_age >= rules.min_age);
CREATE OR REPLACE VIEW `rxguardian-478023.rxguardian.v_pharmacist_queue` AS
SELECT
  subject_id,
  hadm_id,
  CONCAT(drug_a, ' + ', drug_b) AS interacting_pair,
  severity,
  overlap_hours,
  rationale AS rule_note,
  CONCAT(
    'Two of your medicines (', UPPER(drug_a), ' and ', UPPER(drug_b),
    ') were taken at the same time during your stay. ',
    'This combination can increase the risk of adverse effects. ',
    rationale
  ) AS leaflet_text
FROM `rxguardian-478023.rxguardian.rxg_interactions`;