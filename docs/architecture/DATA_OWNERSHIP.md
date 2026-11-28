# Data Ownership & Master Data Architecture — PDH IPD Paperless

> **Document Version:** RC01  
> **Status:** APPROVED  
> **Systems in Scope:**  
> - **HIS (HIMPRO):** Server 254 (`192.168.111.254`)  
> - **Paperless Inpatient System:** Server 240 (`192.168.111.240`, `pdhipdnext_db`)  

---

## 1. System of Record (SoR) Boundaries

A clear demarcation of master data ownership is required to guarantee clinical data integrity and legal accountability.

| Clinical / Administrative Domain | System of Record (SoR) | Integration Flow | Paperless Storage Strategy |
| :--- | :--- | :--- | :--- |
| **Patient Demographics (HN, National ID, Address)** | HIMPRO HIS | One-way sync (HIMPRO -> Paperless) | Mirrored in `pat_patients` with source link in `pat_external_identifiers`. Read-only in Paperless. |
| **Admission & Bed Assignment (AN, Ward, Bed)** | Hybrid (HIMPRO initial, Paperless operational) | Initial admission from HIMPRO; intra-ward bed moves managed in Paperless | Initial AN synced to `enc_encounters`. Real-time bed assignments tracked in `adt_bed_assignments`. |
| **Inpatient Nursing Notes & Vital Signs** | PDH IPD Paperless (`pdhipdnext_db`) | Originates in Paperless | Authoritative source stored in `cln_clinical_notes` and `cln_vital_signs`. |
| **Clinical Orders (Medications, Labs, X-rays)** | PDH IPD Paperless (`pdhipdnext_db`) | Originates in Paperless | Authoritative source in `ord_orders` and `pha_medication_orders`. |
| **Medication Administration (eMAR / BCMA)** | PDH IPD Paperless (`pdhipdnext_db`) | Originates in Paperless | Authoritative source in `emar_administrations` and `bcma_scans`. |
| **Laboratory Test Results** | HIMPRO HIS / LIS | One-way sync (HIMPRO -> Paperless) | Replicated into `lab_requests` and `lab_results` for clinical review. |
| **Operating Room & Anesthesia Records** | PDH IPD Paperless (`pdhipdnext_db`) | Originates in Paperless | Authoritative source in `or_operation_notes` and `anes_records`. |
| **Discharge Summary & Medical Coding** | PDH IPD Paperless (`pdhipdnext_db`) | Originates in Paperless | Authoritative source in `dsc_discharge_summaries` and `dx_diagnoses`. |
| **Final Billing & Claim Submission** | HIMPRO HIS | Paperless provides certified clinical data for HIS coders | HIMPRO remains authoritative for final financial transactions. |

---

## 2. Canonical Patient and Encounter Identity Model

In healthcare informatics, legacy identifiers such as HN (Hospital Number), AN (Admission Number), or Citizen ID must not be assumed globally unique, immutable, or 1-to-1:
- A single person may have multiple legacy records across clinics or past hospital mergers.
- Temporary or unidentified emergency patients (trauma, unconscious) initially receive provisional HNs before reconciliation.
- External systems may reuse or reformat identifier strings (stripping leading zeros).

### 2.1 Canonical Architecture Principles

1. **Synthetic Canonical UUIDs:**
   - Every patient is assigned a canonical `patient_id CHAR(36)` generated upon initial Paperless ingestion.
   - Every inpatient encounter is assigned a canonical `encounter_id CHAR(36)`.
2. **Composite External Identifier Store:**
   - All legacy identifiers (HN, AN, Citizen ID, Passport) are stored in decoupled identifier tables:
     - `pat_external_identifiers`
     - `enc_external_identifiers`
   - Every identifier record includes full source provenance:
     - `source_namespace`: e.g., `TH_MOPH_HOSPITAL_CODE_11470`
     - `source_system`: e.g., `HIMPRO`
     - `source_database`: e.g., `himpro_db`
     - `source_table`: e.g., `patient` or `ipt`
     - `source_key`: e.g., `hn` or `an`
     - `evidence_date`: Timestamp of the source record evidence.
     - `provenance`: Ingestion batch or sync pipeline identifier.
     - `verification_status`: `VERIFIED`, `NOT_VERIFIED`, or `BLOCKED`.
3. **Leading Zero Preservation:**
   - All HNs, ANs, and Citizen IDs are defined strictly as `VARCHAR` / `CHAR` with `COLLATE utf8mb4_bin`.
   - Never store hospital identifiers as numeric `INT` or `BIGINT`.

---

## 3. Direction of Data Flow and Write-Back Policy

```text
[ Server 254: HIMPRO HIS ]
          │
          │ (One-Way Isolated Read via mysql2)
          ▼
[ BullMQ Sync Worker on Server 240 ]
          │
          │ (Normalization & Transformation)
          ▼
[ Server 240: pdhipdnext_db ]
```

### Strict Write-Back Prohibition:
- In this architecture phase (RC01), **HIS Write-Back is strictly DISABLED**.
- The system variable `HIMPRO_WRITE_ENABLED=false` is enforced at the application code level, database configuration level, and connection pool credentials.
- No DDL or DML write operations will be performed against Server 254.
