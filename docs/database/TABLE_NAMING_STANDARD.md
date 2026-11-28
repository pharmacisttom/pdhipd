# Table and Domain Naming Standard — PDH IPD Paperless

> **Database:** `pdhipdnext_db`  
> **Target Engine:** MySQL 8.x  
> **Status:** APPROVED STANDARD  

---

## 1. Domain-Prefixed Table Standard

To achieve clean architectural modularity within a single MySQL database schema without sacrificing relational foreign keys, the PDH IPD Paperless system adopts a **domain-prefixed** naming standard.

### Approved Prefix Catalog

| Domain Prefix | Functional Area | Example Proposed Tables | Description & Responsibility |
| :--- | :--- | :--- | :--- |
| `auth_` | Authentication & RBAC | `auth_users`, `auth_roles`, `auth_user_roles`, `auth_sessions` | User accounts, credentials, hospital roles, active sessions |
| `mst_` | Master Reference Data | `mst_wards`, `mst_beds`, `mst_icd10`, `mst_drugs` | Hospital physical layout, international code catalogs, formulary |
| `pat_` | Patient Demographics | `pat_patients`, `pat_external_identifiers`, `pat_allergies` | Canonical patient identity, legacy identifier mapping, allergy registry |
| `enc_` | Encounter / Episode | `enc_encounters`, `enc_external_identifiers` | Hospital inpatient stays, admission/discharge timestamps |
| `adt_` | Bed & Ward ADT | `adt_bed_assignments`, `adt_transfers` | Bed occupancy, intra-hospital transfers, bed safety constraints |
| `cln_` | Clinical Notes & Vitals | `cln_clinical_notes`, `cln_document_versions`, `cln_vital_signs` | Doctor/nurse notes, vital sign flowsheets, signed note immutability |
| `dx_` | Diagnoses & Coding | `dx_diagnoses` | Clinical and ICD-10 diagnoses; principal diagnosis uniqueness |
| `ord_` | General Orders | `ord_orders` | Header orders across all clinical disciplines; idempotency tracking |
| `nur_` | Nursing Care | `nur_assessments`, `nur_care_plans` | Nursing admission forms, pain scales, daily care plans |
| `pha_` | Pharmacy Orders | `pha_medication_orders` | Inpatient medication orders, dosage, route, pharmacist verification |
| `medrec_`| Medication Recon | `medrec_reconciliations` | Home medication intake, transition of care reconciliation |
| `adr_` | Adverse Drug Reaction | `adr_reports` | ADR reporting, Naranjo probability scores |
| `emar_` | Medication Admin | `emar_administrations` | Electronic MAR scheduling, administration logs, deduplication keys |
| `bcma_` | Barcode Admin | `bcma_scans` | Bedside 5-Rights scanning verification logs |
| `lab_` | Laboratory | `lab_requests`, `lab_results` | Lab orders, specimen records, verified test results |
| `rad_` | Radiology | `rad_requests` | Imaging requisitions and radiologist reports |
| `or_` | Operating Room | `or_bookings`, `or_operation_notes` | Surgical scheduling, operative notes, blood loss logs |
| `anes_` | Anesthesia | `anes_records` | Pre-op anesthesia evaluation, monitoring, recovery scores |
| `bb_` | Blood Bank | `bb_crossmatch_requests`, `bb_transfusions` | Crossmatch orders, dual-nurse bedside verification |
| `nut_` | Clinical Nutrition | `nut_diet_orders` | Therapeutic diet specifications and consistency orders |
| `ic_` | Infection Control | `ic_infections` | HAI surveillance, multi-drug resistant pathogen isolation logs |
| `dsc_` | Discharge Summary | `dsc_discharge_summaries` | Formal inpatient discharge summaries and home meds |
| `mr_` | Medical Records | `mr_medical_records` | Chart completion deadlines, auditing, and archive status |
| `drg_` | DRG Coding | `drg_calculations` | Thai DRG relative weights and length of stay analytics |
| `claim_` | Billing & Claims | `claim_billing` | Financial charge summaries and reimbursement claims |
| `qa_` | Clinical QA | `qa_incidents` | Patient safety incident reporting and near-miss logs |
| `int_` | Integration Logs | `int_sync_logs` | HIMPRO ETL synchronization logs, retry counters |
| `audit_` | Audit Trail | `audit_events` | Immutable, append-only cryptographic event log |
| `sys_` | System Configuration | `sys_configs`, `sys_locks` | Dynamic application settings and distributed mutex locks |

---

## 2. Column Naming Conventions

- **Casing:** All table and column names must be `snake_case` in SQL.
- **Primary Keys:**
  - Standard entity primary keys: `<singular_domain_entity>_id` (e.g., `patient_id`, `encounter_id`, `order_id`).
  - Bridge table primary keys: Composite `(user_id, role_id)`.
  - Log tables: `event_id` (`BIGINT AUTO_INCREMENT`).
- **Foreign Keys:** Exact match to the referenced primary key column (e.g., `encounter_id` in `cln_clinical_notes` references `enc_encounters(encounter_id)`).
- **Boolean Flags:** Prefixed with `is_` or `has_` (e.g., `is_active`, `is_signed`, `is_principal`, `is_occupied`).
- **Timestamps:** Suffixed with `_at` or `_datetime` (e.g., `created_at`, `updated_at`, `admission_datetime`, `signed_at`).
- **Optimistic Concurrency:** `lock_version INT NOT NULL DEFAULT 0` across all mutable clinical entities.
