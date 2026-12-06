# Healthcare Payment Integrity Pipeline

![dbt CI](https://github.com/Joelzac537/Healthcare-Payment-Integrity/actions/workflows/dbt_ci.yml/badge.svg)

An analytics engineering project that combines four public US healthcare datasets into a transparent risk score for every Medicare Part D prescriber in Massachusetts and Florida. The score helps investigators decide where to look first. It ranks providers for review; it does not indicate wrongdoing.

Built with Python, Google BigQuery, dbt, and GitHub Actions.

## The problem

Drug and device manufacturers pay doctors and other prescribers for meals, consulting, speaking, travel, and royalties. These payments are legal and publicly reported, but they can influence prescribing. Medicare also loses billions of dollars each year to improper payments, and some providers are eventually excluded from federal healthcare programs.

Investigators can only review a small share of providers. This project ranks every prescriber using three explainable signals, so that limited review time goes to the most unusual cases first.

## Data sources

| Source | Version | Rows loaded | One row per | Role |
|---|---|---|---|---|
| CMS Open Payments, General Payments | Program year 2024 | 1,578,418 | payment | Industry money |
| CMS Medicare Part D Prescribers by Provider | Data year 2024 | 137,908 | prescriber | Prescribing behavior |
| OIG LEIE exclusion list | August 2026 release | 84,001 | exclusion event | Federal exclusions |
| CMS NPPES NPI Registry | November 2026 snapshot | 920,942 | NPI | Provider identity |

All sources join on the National Provider Identifier (NPI). Open Payments, Part D, and NPPES are limited to Massachusetts and Florida to stay within free tier limits; LEIE is loaded for all states because excluded providers often move. The state list appears in a single extract filter, so the design scales to more states without changes to the dbt models.

## Architecture

```mermaid
flowchart LR
    A[Raw CSV files<br/>about 28 GB] --> B[Python extract<br/>filter rows and columns]
    B --> C[Parquet files<br/>about 80 MB]
    C --> D[BigQuery raw dataset]
    D --> E[dbt staging<br/>4 models]
    E --> F[dbt intermediate<br/>2 models]
    F --> G[dbt mart<br/>fct_provider_risk_score]
```

| Layer | Models | Purpose |
|---|---|---|
| Staging | `stg_open_payments`, `stg_part_d_prescribers`, `stg_leie_exclusions`, `stg_nppes_providers` | Rename, cast types, convert placeholders and blanks to nulls, standardize text, keep individuals only |
| Intermediate | `int_payments_per_provider`, `int_billing_vs_peers` | Aggregate payments per provider; compare prescribing costs with specialty peers |
| Mart | `fct_provider_risk_score` | Combine the three signals into one score and rank |

The Python extract only removes rows and columns. Every cleaning rule lives in dbt, where it is version controlled, tested, and visible in lineage.

## How the score works

| Signal | Input | Points |
|---|---|---|
| Industry money | Percentile of total payments among prescribers who received payments | 0 to 40 |
| Prescribing outlier | Percentile of cost per claim within the prescriber's specialty | 0 to 40 |
| Federal exclusion | NPI appears on the OIG exclusion list | 20 |

Percentiles are used instead of raw values because both payments and drug costs are highly skewed. Peer comparisons only include prescribers with at least 50 claims, in specialties with at least 30 eligible peers. Flags show which signals were available for each prescriber, so every score can be traced back to its inputs.

## Key findings

* 72,275 of 137,908 prescribers (52 percent) received at least one industry payment in 2024.
* Meals make up about 91 percent of payment records but only about 11 percent of payment dollars. Royalties and acquisitions make up about 0.1 percent of records but about 45 percent of dollars.
* 25 prescribers active in the 2024 Part D data were placed on the federal exclusion list in 2024 or later. None were excluded before 2024, which suggests exclusions are being enforced in the prescribing data. Each case would need verification before any conclusion.
* About 89 percent of LEIE records carry a placeholder NPI, so NPI matching can only find a small share of excluded providers.

## Data quality

* 46 dbt tests: primary keys, not null checks, accepted values, value ranges with `dbt_utils.accepted_range`, and singular tests for business rules (payment categories add up to each provider's total; every excluded prescriber receives the exclusion points).
* Every model was reconciled against the profiling results from the extract.
* Issues found and handled include: placeholder NPIs, CMS privacy suppression (kept as null rather than zero), 30 day fill counts that are fractional for 69 percent of prescribers, state names typed out in full, and two real people whose surname is "Null".

## Deployment and CI

* **Production:** a scheduled dbt job runs `dbt build` daily on the `main` branch into a separate production dataset.
* **CI:** a GitHub Actions workflow runs `dbt build` against a dedicated CI dataset on every pull request into `main`, so a failing model or test blocks the merge.
* **Environments:** development, CI, and production each build into their own BigQuery dataset.

## Known limitations

* Most LEIE records have no NPI, so many excluded providers cannot be matched.
* NPPES and LEIE are 2026 snapshots compared with 2024 activity, so some specialties, locations, and exclusion statuses may have changed.
* About 22 percent of prescribers do not receive a prescribing score because of low claim volume or small specialties.
* A high score indicates an unusual pattern, not misconduct. Expensive specialty drugs and legitimate industry relationships can both raise a score.

## Next steps

* Use the 25 later excluded prescribers as a validation set, to check whether the money and prescribing signals alone rank them above average.
* Add a snapshot on LEIE once a newer monthly release is loaded, to track new exclusions and reinstatements over time.
* Test a log scale z score as an alternative measure of prescribing outliers.

## Repository structure

```
extract/        Python notebooks for profiling and subsetting the raw files
models/
  staging/      one folder per source, with tests
  intermediate/ payments per provider, billing versus peers
  marts/        fct_provider_risk_score
seeds/          payment category groups
tests/          singular tests
ci/             dbt profile used by GitHub Actions
.github/        CI workflow
```

## Running it

1. Run the notebooks in `extract/` to create the Parquet files, then load them into a BigQuery dataset named `raw_payment_integrity`.
2. `dbt deps`
3. `dbt build`