# RxGuardian

RxGuardian is a timing-aware clinical decision support pipeline for Beers-derived drug interaction detection and high-risk discharge prioritization in MIMIC-IV.

## Overview

RxGuardian addresses a common failure mode in medication safety workflows: many EHR drug-drug interaction alerts fire whenever two medications coexist on a medication list, even if they were never administered at the same time. RxGuardian instead requires overlapping administration windows and combines that detection layer with an interpretable admission-level risk model to help prioritize pharmacist review at hospital discharge.

The current implementation:
- uses de-identified MIMIC-IV v3.1 hospital and ICU data
- normalizes medications to generic names and classes using a custom exact-match mapping table
- flags co-active drug pairs only when administration windows overlap by at least 2 hours
- applies a hand-curated AGS Beers-derived ruleset with major, moderate, and minor interactions
- estimates admission-level risk of at least one major interaction
- supports optional risk ranking for downstream pharmacist review

## Implemented Beers-derived rules

The current ruleset includes selected medication-specific and class-based interactions, including warfarin-NSAID, warfarin-aspirin, warfarin-SSRI, warfarin-amiodarone, warfarin-TMP/SMX, DOAC-aspirin, opioid-benzodiazepine, duplicate NSAIDs, and duplicate anticholinergics in adults aged 65 years or older. This is a hand-curated, limited ruleset rather than a comprehensive representation of all Beers interactions.

## Repository contents

```text
├── README.md
├── .gitignore
├── RxGuardian.ipynb
└── RxGuardian.sql
```

## Pipeline

1. Drug normalization
2. Timing-aware co-administration detection
3. Beers-derived interaction matching
4. Feature engineering
5. Predictive modeling
6. Optional risk ranking and pharmacist queue generation

### Feature set

Current admission-level features:
- `n_drugs`
- `los_hours`
- `age`
- `n_diagnoses`
- `creatinine_median`
- `albumin_median`

### Models

- Logistic regression
- Random forest
- XGBoost

## Key results

On 358,038 admissions, approximately 8.7% had at least one major interaction within the implemented Beers-derived ruleset. Logistic regression on the expanded feature set achieved test ROC AUC 0.866, recall 78.3%, precision 25.7%, and F1 0.387. Threshold tuning improved precision to 29.3% at a threshold of 0.639, with recall 60.1% and F1 0.394. Tree-based models achieved slightly higher AUCs but much lower recall, making logistic regression the preferred triage model for this use case.

## Requirements

- Python 3.10+
- Google BigQuery access
- pandas
- numpy
- scikit-learn
- xgboost
- google-cloud-bigquery

Install dependencies:

```bash
pip install pandas numpy scikit-learn google-cloud-bigquery xgboost
```

## Running the workflow

1. Obtain credentialed access to MIMIC-IV.
2. Update project and dataset identifiers in the SQL if you are not using the original BigQuery project.
3. Authenticate to Google Cloud.
4. Run `RxGuardian.sql` to create the required tables and views.
5. Open `RxGuardian.ipynb` and run the notebook to query features, train models, evaluate performance, and optionally export a ranked admissions file.

## Data availability

This repository does not include MIMIC-IV patient data. MIMIC-IV is a restricted-access dataset and must be obtained directly through the approved credentialing process. This repository shares code, rule definitions, and pipeline logic only. Features and outcome labels in the current implementation reflect the mapped medication subset rather than the full inpatient medication regimen.

## Reproducibility notes

- The SQL file currently hardcodes the original project and dataset names. Change those before rerunning in a different environment.
- The notebook results reflect the expanded six-feature model and threshold-tuning workflow described in the manuscript.
- Do not commit credentials, patient-level exports, or generated risk rankings containing restricted data.

## Clinical disclaimer

This repository contains research code for retrospective evaluation and method development. It is not a medical device and should not be used for clinical decision-making without prospective validation, local governance review, and workflow-specific implementation testing.

## Citation

If you use this repository, please cite the associated manuscript:
*RxGuardian: a timing-aware tool for prioritizing high-risk medication combinations and outcomes at hospital discharge.*
