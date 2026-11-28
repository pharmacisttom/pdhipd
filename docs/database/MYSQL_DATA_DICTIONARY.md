# MySQL Data Dictionary — PDH IPD Paperless

> **Database:** `pdhipdnext_db`  
> **Engine:** MySQL 8.x (InnoDB)  
> **Collation:** `utf8mb4_0900_ai_ci` (General) / `utf8mb4_bin` (Identifiers)  
> **Total Tables:** 46 Tables across 29 Domains  
> **Status:** APPROVED PROPOSAL (RC01)  

---

## 1. Domain Catalog and Table Inventory

### 1.1 `sys_` Domain (System Configuration & Mutex Locks)
- **`sys_configs`**: System-wide configuration key-values.
  - `config_key` (VARCHAR(100) utf8mb4_bin, PK): Unique configuration identifier.
  - `config_value` (TEXT, NOT NULL): Configuration parameter value.
  - `description` (VARCHAR(255), NULL): Human-readable parameter description.
  - `is_sensitive` (BOOLEAN, NOT NULL DEFAULT FALSE): Flag preventing plaintext display in UI.
  - `updated_by` (VARCHAR(64), NOT NULL): Clinician/Admin user ID who updated the key.
  - `updated_at` (DATETIME(3), NOT NULL): UTC timestamp of update.
- **`sys_locks`**: Distributed lock table for high-risk critical concurrent operations.
  - `lock_key` (VARCHAR(100) utf8mb4_bin, PK): Lock resource identifier.
  - `owner_id` (VARCHAR(100), NOT NULL): Process/Worker ID holding the lock.
  - `acquired_at` (DATETIME(3), NOT NULL): UTC acquisition time.
  - `expires_at` (DATETIME(3), NOT NULL): TTL expiration time.

### 1.2 `auth_` Domain (Authentication & RBAC)
- **`auth_users`**: Hospital staff user accounts.
  - `user_id` (CHAR(36), PK): Canonical user UUID.
  - `username` (VARCHAR(100) utf8mb4_bin, UNIQUE): Login username.
  - `password_hash` (VARCHAR(255), NOT NULL): Argon2id / bcrypt password hash.
  - `full_name` (VARCHAR(150), NOT NULL): Staff full name with title.
  - `professional_license_no` (VARCHAR(50), NULL): Medical/Nursing license ID (ว., พ., etc.).
  - `hospital_role` (VARCHAR(50), NOT NULL): Primary professional role.
  - `department_id` (VARCHAR(50), NULL): Home department / clinical unit.
  - `is_active` (BOOLEAN, NOT NULL DEFAULT TRUE): Active employment flag.
  - `created_at` / `updated_at` (DATETIME(3), NOT NULL): UTC audit timestamps.
- **`auth_roles`**: System role definitions.
  - `role_id` (VARCHAR(50) utf8mb4_bin, PK): Role identifier (e.g. `DOCTOR`, `IPD_NURSE`, `PHARMACIST`).
  - `role_name` (VARCHAR(100), NOT NULL): Display name.
  - `description` (VARCHAR(255), NULL): Detailed privileges description.
- **`auth_user_roles`**: Many-to-many junction between users and roles.
  - `user_id` (CHAR(36), PK, FK -> `auth_users.user_id`).
  - `role_id` (VARCHAR(50) utf8mb4_bin, PK, FK -> `auth_roles.role_id`).
  - `assigned_at` (DATETIME(3), NOT NULL).
- **`auth_sessions`**: Web and tablet active clinical sessions.
  - `session_id` (CHAR(36), PK): Session UUID.
  - `user_id` (CHAR(36), FK -> `auth_users.user_id`).
  - `token_hash` (VARCHAR(255), NOT NULL): Cryptographic session token hash.
  - `ip_address` (VARCHAR(45), NULL): Client IPv4/IPv6 address.
  - `user_agent` (VARCHAR(255), NULL): Client device user agent.
  - `expires_at` (DATETIME(3), NOT NULL): UTC session expiration.

### 1.3 `mst_` Domain (Master Reference Data)
- **`mst_wards`**: Inpatient hospital wards.
  - `ward_id` (VARCHAR(50) utf8mb4_bin, PK): Master ward ID.
  - `ward_code` (VARCHAR(20) utf8mb4_bin, UNIQUE): Hospital ward code (e.g. `W3_MED`).
  - `ward_name` (VARCHAR(100), NOT NULL): Full ward name (e.g. หอผู้ป่วยอายุรกรรมชาย).
  - `building` (VARCHAR(50), NULL): Hospital building name.
  - `floor` (VARCHAR(20), NULL): Floor level.
  - `is_active` (BOOLEAN, NOT NULL DEFAULT TRUE): Active ward status.
- **`mst_beds`**: Physical hospital bed inventory.
  - `bed_id` (VARCHAR(50) utf8mb4_bin, PK): Bed identifier.
  - `ward_id` (VARCHAR(50) utf8mb4_bin, FK -> `mst_wards.ward_id`): Parent ward.
  - `bed_number` (VARCHAR(20) utf8mb4_bin, NOT NULL): Bed label (e.g. `12`, `ICU-01`).
  - `bed_type` (VARCHAR(50), NOT NULL DEFAULT 'STANDARD'): Standard, ICU, Isolation, Negative Pressure.
  - `is_occupied` (BOOLEAN, NOT NULL DEFAULT FALSE): Current physical occupancy state.
  - `is_active` (BOOLEAN, NOT NULL DEFAULT TRUE): Active bed availability.
  - Constraint: `UNIQUE KEY uq_mst_bed_ward_num (ward_id, bed_number)`.
- **`mst_icd10`**: International Classification of Diseases (10th Revision).
  - `code` (VARCHAR(20) utf8mb4_bin, PK): ICD-10 code (e.g. `J18.9`, `I10`).
  - `description_en` (VARCHAR(255), NOT NULL): English official disease name.
  - `description_th` (VARCHAR(255), NULL): Thai translation / clinical description.
  - `is_active` (BOOLEAN, NOT NULL DEFAULT TRUE): Active coding flag.
- **`mst_drugs`**: Hospital inpatient drug formulary.
  - `drug_id` (VARCHAR(50) utf8mb4_bin, PK): Formulary drug ID.
  - `drug_code` (VARCHAR(50) utf8mb4_bin, UNIQUE): 24-digit TMT code or internal hospital HIS code.
  - `generic_name` (VARCHAR(255), NOT NULL): International Nonproprietary Name (INN).
  - `trade_name` (VARCHAR(255), NULL): Commercial brand name.
  - `strength` (VARCHAR(100), NULL): Drug concentration / strength.
  - `dosage_form` (VARCHAR(50), NULL): Tablet, Vial, Ampoule, Syrup, etc.
  - `is_high_alert` (BOOLEAN, NOT NULL DEFAULT FALSE): HAD flag requiring double-check.

### 1.4 `pat_` Domain (Canonical Patient & Identity)
- **`pat_patients`**: Canonical patient master entity.
  - `patient_id` (CHAR(36), PK): Canonical patient UUID.
  - `hn` (VARCHAR(20) utf8mb4_bin, UNIQUE): Hospital Number (leading zeros preserved).
  - `national_id` (VARCHAR(20) utf8mb4_bin, NULL): Thai Citizen 13-digit ID.
  - `passport_no` (VARCHAR(30) utf8mb4_bin, NULL): Foreign passport number.
  - `title` (VARCHAR(30), NULL): Title (นาย, นาง, น.ส., ด.ช., etc.).
  - `first_name` (VARCHAR(100), NOT NULL): Patient given name.
  - `last_name` (VARCHAR(100), NOT NULL): Patient family name.
  - `dob` (DATE, NOT NULL): Gregorian date of birth.
  - `gender` (VARCHAR(10), NOT NULL): Biological gender (`MALE`, `FEMALE`, `OTHER`).
  - `blood_group` (VARCHAR(10), NULL): ABO blood group (`A`, `B`, `AB`, `O`).
  - `rh_group` (VARCHAR(10), NULL): Rhesus factor (`POSITIVE`, `NEGATIVE`).
  - `death_status` (BOOLEAN, NOT NULL DEFAULT FALSE): Deceased flag.
  - `death_datetime` (DATETIME(3), NULL): UTC timestamp of death.
  - `lock_version` (INT, NOT NULL DEFAULT 0): Optimistic concurrency counter.
  - `created_at` / `updated_at` (DATETIME(3), NOT NULL): UTC audit timestamps.
- **`pat_external_identifiers`**: Provenance-tracked legacy identifier mapping.
  - `identifier_id` (CHAR(36), PK): Synthetic UUID.
  - `patient_id` (CHAR(36), FK -> `pat_patients.patient_id`): Canonical patient UUID.
  - `source_namespace` (VARCHAR(100) utf8mb4_bin, NOT NULL): Hospital / system namespace.
  - `source_system` (VARCHAR(100), NOT NULL): Originating software (`HIMPRO`).
  - `source_database` (VARCHAR(100), NOT NULL): Source database name.
  - `source_table` (VARCHAR(100), NOT NULL): Source table (`patient`).
  - `source_key` (VARCHAR(100) utf8mb4_bin, NOT NULL): Source record primary key.
  - `id_type` (VARCHAR(50), NOT NULL): Identifier type (`HN`, `CITIZEN_ID`, `PASSPORT`).
  - `identifier_value` (VARCHAR(100) utf8mb4_bin, NOT NULL): Raw identifier string.
  - `evidence_date` (DATETIME(3), NOT NULL): Source record observation timestamp.
  - `provenance` (VARCHAR(255), NOT NULL): Ingestion job identifier / ETL trace.
  - `verification_status` (VARCHAR(50), NOT NULL DEFAULT 'NOT_VERIFIED'): Verification status (`VERIFIED`, `NOT_VERIFIED`, `BLOCKED`).
  - `is_primary` (BOOLEAN, NOT NULL DEFAULT FALSE): Primary display identifier flag.
- **`pat_allergies`**: Patient drug allergy registry.
  - `allergy_id` (CHAR(36), PK): Allergy record UUID.
  - `patient_id` (CHAR(36), FK -> `pat_patients.patient_id`): Canonical patient.
  - `drug_id` (VARCHAR(50) utf8mb4_bin, NULL, FK -> `mst_drugs.drug_id`): Linked formulary drug.
  - `allergen_name` (VARCHAR(255), NOT NULL): Drug or substance name.
  - `reaction_symptoms` (TEXT, NOT NULL): Clinical symptoms (anaphylaxis, rash, angioedema).
  - `severity_level` (VARCHAR(50), NOT NULL DEFAULT 'MODERATE'): Severity grade.
  - `verification_status` (VARCHAR(50), NOT NULL DEFAULT 'UNCONFIRMED'): Pharmacist verification status.
  - `reported_at` (DATETIME(3), NOT NULL): Reported UTC timestamp.
  - `verified_by` (CHAR(36), NULL): Pharmacist user ID.
  - `verified_at` (DATETIME(3), NULL): Verification timestamp.

### 1.5 `enc_` Domain (Inpatient Encounters)
- **`enc_encounters`**: Inpatient admission episodes.
  - `encounter_id` (CHAR(36), PK): Canonical encounter UUID.
  - `patient_id` (CHAR(36), FK -> `pat_patients.patient_id`): Canonical patient.
  - `an` (VARCHAR(20) utf8mb4_bin, UNIQUE): Admission Number (leading zeros preserved).
  - `vn` (VARCHAR(20) utf8mb4_bin, NULL): Optional Visit Number (for admissions via OPD/ER).
  - `encounter_type` (VARCHAR(30), NOT NULL DEFAULT 'IPD'): Episode type.
  - `admission_datetime` (DATETIME(3), NOT NULL): UTC admission timestamp.
  - `discharge_datetime` (DATETIME(3), NULL): UTC discharge timestamp.
  - `discharge_status` (VARCHAR(50), NULL): Discharge clinical status.
  - `discharge_type` (VARCHAR(50), NULL): Discharge administrative type (with approval, against advice, transfer).
  - `attending_doctor_id` (CHAR(36), NOT NULL): Attending physician user ID.
  - `admission_ward_id` (VARCHAR(50) utf8mb4_bin, FK -> `mst_wards.ward_id`): Initial ward.
  - `current_ward_id` (VARCHAR(50) utf8mb4_bin, FK -> `mst_wards.ward_id`): Current ward.
  - `lock_version` (INT, NOT NULL DEFAULT 0): Optimistic concurrency counter.
- **`enc_external_identifiers`**: Provenance-tracked encounter external keys.
  - Same structure as `pat_external_identifiers`, referencing `encounter_id` (mapping AN, VN, HIS episode keys).

### 1.6 `adt_` Domain (Bed Assignments & Transfers)
- **`adt_bed_assignments`**: Real-time bed occupancy history.
  - `assignment_id` (CHAR(36), PK): Assignment UUID.
  - `encounter_id` (CHAR(36), FK -> `enc_encounters.encounter_id`): Inpatient encounter.
  - `patient_id` (CHAR(36), FK -> `pat_patients.patient_id`): Patient.
  - `ward_id` (VARCHAR(50) utf8mb4_bin, FK -> `mst_wards.ward_id`): Ward.
  - `bed_id` (VARCHAR(50) utf8mb4_bin, FK -> `mst_beds.bed_id`): Bed.
  - `assign_datetime` (DATETIME(3), NOT NULL): Occupancy start timestamp.
  - `release_datetime` (DATETIME(3), NULL): Occupancy end timestamp.
  - `is_active` (BOOLEAN, NOT NULL DEFAULT TRUE): Active occupancy flag.
  - `active_bed_key` (VARCHAR(64), STORED GENERATED): Evaluates to `bed_id` if active and unreleased, else NULL.
  - Constraint: `UNIQUE KEY uq_adt_active_bed (active_bed_key)`.
- **`adt_transfers`**: Inter-ward transfer requests.
  - `transfer_id` (CHAR(36), PK): Transfer UUID.
  - `encounter_id` (CHAR(36), FK -> `enc_encounters.encounter_id`): Encounter.
  - `from_ward_id` / `to_ward_id` (VARCHAR(50) utf8mb4_bin, NOT NULL): Origin and destination wards.
  - `transfer_status` (VARCHAR(30), NOT NULL DEFAULT 'REQUESTED'): Transfer lifecycle state.

### 1.7 `cln_` Domain (Clinical Notes & Vitals)
- **`cln_clinical_notes`**: Physician progress notes, admission records, and consultation notes.
  - `note_id` (CHAR(36), PK): Note UUID.
  - `encounter_id` (CHAR(36), FK -> `enc_encounters.encounter_id`): Encounter.
  - `patient_id` (CHAR(36), FK -> `pat_patients.patient_id`): Patient.
  - `note_type` (VARCHAR(50), NOT NULL): Progress Note, Admission Note, Discharge Summary.
  - `title` (VARCHAR(200), NOT NULL): Note title.
  - `content` (LONGTEXT, NOT NULL): Note body content.
  - `author_id` (CHAR(36), NOT NULL): Author clinician ID.
  - `is_signed` (BOOLEAN, NOT NULL DEFAULT FALSE): Digital signature flag.
  - `signed_at` (DATETIME(3), NULL): UTC signature timestamp.
  - `signer_id` (CHAR(36), NULL): Signer clinician user ID.
  - `signature_digest` (VARCHAR(128), NULL): SHA-256 digital signature digest.
  - `lock_version` (INT, NOT NULL DEFAULT 0): Optimistic concurrency counter.
- **`cln_document_versions`**: Audit snapshots of signed notes.
  - `version_id` (CHAR(36), PK): Snapshot UUID.
  - `note_id` (CHAR(36), FK -> `cln_clinical_notes.note_id`): Parent note.
  - `version_number` (INT, NOT NULL): Sequential version index.
  - `snapshot_content` (LONGTEXT, NOT NULL): Immutable content copy.
  - `snapshot_digest` (VARCHAR(128), NOT NULL): Cryptographic hash.
  - `modified_by` (CHAR(36), NOT NULL): Amending clinician user ID.
  - `edit_reason` (VARCHAR(255), NOT NULL): Mandatory justification for amendment.
- **`cln_vital_signs`**: Patient physiological measurements.
  - `vital_id` (CHAR(36), PK): Vitals record UUID.
  - `encounter_id` (CHAR(36), FK -> `enc_encounters.encounter_id`): Encounter.
  - `patient_id` (CHAR(36), FK -> `pat_patients.patient_id`): Patient.
  - `record_datetime` (DATETIME(3), NOT NULL): Observation timestamp.
  - `temperature` (DECIMAL(4,1), NULL): Body temperature (°C).
  - `heart_rate` (INT, NULL): Pulse rate (bpm).
  - `respiratory_rate` (INT, NULL): Breathing rate (breaths/min).
  - `systolic_bp` / `diastolic_bp` (INT, NULL): Blood pressure (mmHg).
  - `spo2` (DECIMAL(4,1), NULL): Oxygen saturation (%).
  - `pain_score` (INT, NULL): Numerical pain scale (0-10).
  - `recorded_by` (CHAR(36), NOT NULL): Nurse user ID.

### 1.8 `dx_` Domain (Diagnoses & Coding)
- **`dx_diagnoses`**: Encounter diagnoses and ICD-10 coding.
  - `diagnosis_id` (CHAR(36), PK): Diagnosis UUID.
  - `encounter_id` (CHAR(36), FK -> `enc_encounters.encounter_id`): Encounter.
  - `patient_id` (CHAR(36), FK -> `pat_patients.patient_id`): Patient.
  - `icd10_code` (VARCHAR(20) utf8mb4_bin, FK -> `mst_icd10.code`): ICD-10 code.
  - `diagnosis_name` (VARCHAR(255), NOT NULL): Clinical diagnosis text.
  - `diagnosis_type` (VARCHAR(50), NOT NULL): Principal, Co-morbidity, Complication, External Cause.
  - `is_principal` (BOOLEAN, NOT NULL DEFAULT FALSE): Principal diagnosis flag.
  - `principal_dx_key` (VARCHAR(64), STORED GENERATED): Evaluates to `encounter_id` if principal, else NULL.
  - Constraint: `UNIQUE KEY uq_dx_principal (principal_dx_key)`.

### 1.9 `ord_` & `pha_` Domains (Orders & Inpatient Pharmacy)
- **`ord_orders`**: Clinical order master header.
  - `order_id` (CHAR(36), PK): Order UUID.
  - `encounter_id` (CHAR(36), FK -> `enc_encounters.encounter_id`): Encounter.
  - `patient_id` (CHAR(36), FK -> `pat_patients.patient_id`): Patient.
  - `order_category` (VARCHAR(50), NOT NULL): MEDICATION, LAB, RADIOLOGY, NURSING, PROCEDURE, DIET.
  - `idempotency_key` (VARCHAR(64) utf8mb4_bin, UNIQUE): Client UUID preventing duplicate submissions.
  - `order_datetime` (DATETIME(3), NOT NULL): Ordering timestamp.
  - `ordering_doctor_id` (CHAR(36), NOT NULL): Prescriber clinician ID.
  - `order_status` (VARCHAR(30), NOT NULL DEFAULT 'ACTIVE'): ACTIVE, COMPLETED, DISCONTINUED, CANCELLED.
- **`pha_medication_orders`**: Detailed medication orders.
  - `med_order_id` (CHAR(36), PK): Medication order UUID.
  - `order_id` (CHAR(36), FK -> `ord_orders.order_id` ON DELETE CASCADE): Parent order.
  - `encounter_id` (CHAR(36), FK -> `enc_encounters.encounter_id`): Encounter.
  - `patient_id` (CHAR(36), FK -> `pat_patients.patient_id`): Patient.
  - `drug_id` (VARCHAR(50) utf8mb4_bin, FK -> `mst_drugs.drug_id`): Formulary drug ID.
  - `drug_name` (VARCHAR(255), NOT NULL): Drug name and strength.
  - `dose` (DECIMAL(10,3), NOT NULL): Prescribed dose quantity.
  - `unit` (VARCHAR(50), NOT NULL): Dose unit (mg, g, ml, tab, etc.).
  - `route` (VARCHAR(50), NOT NULL): Route (PO, IV, SC, IM, PR, etc.).
  - `frequency` (VARCHAR(50), NOT NULL): Administration frequency (OD, BID, TID, QID, PRN).
  - `order_type` (VARCHAR(30), NOT NULL DEFAULT 'CONTINUOUS'): STAT, PRN, CONTINUOUS, ONE_DAY.
  - `start_datetime` / `end_datetime` (DATETIME(3)): Scheduled administration period.
  - `idempotency_key` (VARCHAR(64) utf8mb4_bin, UNIQUE): Order line deduplication key.
  - `verification_status` (VARCHAR(50), NOT NULL DEFAULT 'PENDING'): Pharmacist verification status.
  - `verified_by` (CHAR(36), NULL): Pharmacist user ID.
  - `verified_at` (DATETIME(3), NULL): Verification timestamp.
  - `lock_version` (INT, NOT NULL DEFAULT 0): Optimistic concurrency counter.

### 1.10 `emar_` & `bcma_` Domains (eMAR & Bedside Verification)
- **`emar_administrations`**: Electronic medication administration log.
  - `admin_id` (CHAR(36), PK): Administration log UUID.
  - `med_order_id` (CHAR(36), FK -> `pha_medication_orders.med_order_id`): Medication order.
  - `encounter_id` (CHAR(36), FK -> `enc_encounters.encounter_id`): Encounter.
  - `patient_id` (CHAR(36), FK -> `pat_patients.patient_id`): Patient.
  - `scheduled_datetime` (DATETIME(3), NOT NULL): Scheduled administration time slot.
  - `actual_admin_datetime` (DATETIME(3), NULL): Timestamp of nurse execution.
  - `admin_status` (VARCHAR(50), NOT NULL DEFAULT 'PENDING'): GIVEN, REFUSED, HELD, MISSED.
  - `administered_by` (CHAR(36), NULL): Administering nurse user ID.
  - `dose_given` (DECIMAL(10,3), NULL): Exact dose given.
  - `admin_dedup_key` (VARCHAR(128), STORED GENERATED): `CONCAT(med_order_id, '_', DATE_FORMAT(scheduled_datetime, '%Y%m%d%H%i'))`.
  - Constraint: `UNIQUE KEY uq_emar_dedup (admin_dedup_key)`.
- **`bcma_scans`**: Barcode medication administration 5-Rights scanning record.
  - `scan_id` (CHAR(36), PK): Scan UUID.
  - `admin_id` (CHAR(36), FK -> `emar_administrations.admin_id`): Administration record.
  - `patient_id` (CHAR(36), FK -> `pat_patients.patient_id`): Patient.
  - `scanned_wristband_code` (VARCHAR(100) utf8mb4_bin, NOT NULL): Wristband barcode.
  - `scanned_medication_barcode` (VARCHAR(100) utf8mb4_bin, NOT NULL): Drug packaging barcode.
  - `verification_result` (VARCHAR(50), NOT NULL): MATCH, MISMATCH_PATIENT, MISMATCH_DRUG, MISMATCH_TIME.
  - `scanned_by` (CHAR(36), NOT NULL): Nurse user ID.
  - `override_reason` (TEXT, NULL): Clinical override justification if forced.
  - `supervisor_override_id` (CHAR(36), NULL): Charge nurse authorizing override.

### 1.11 Other Clinical & Administrative Domains
- **`nur_assessments`**: Nursing forms with `assessment_data JSON`.
- **`nur_care_plans`**: Nursing goals, diagnoses, and interventions.
- **`medrec_reconciliations`**: Admission and transfer medication reconciliation.
- **`adr_reports`**: Adverse drug reactions with Naranjo probability score.
- **`lab_requests` & `lab_results`**: Laboratory requisitions and verified quantitative results.
- **`rad_requests`**: Radiology exam requests and radiologist diagnostic reports.
- **`or_bookings` & `or_operation_notes`**: Operating room scheduling and surgical records.
- **`anes_records`**: Perioperative anesthesia monitoring and Aldrete recovery scores.
- **`bb_crossmatch_requests` & `bb_transfusions`**: Blood component orders and dual-nurse bedside verification.
- **`nut_diet_orders`**: Therapeutic hospital diet orders.
- **`ic_infections`**: Infection control pathogen surveillance and contact precautions.
- **`dsc_discharge_summaries`**: Discharge instructions, conditions, and reconciled home medications.
- **`mr_medical_records`**: Medical record completeness tracking and auditing.
- **`drg_calculations`**: Thai DRG version, MDC, and relative weight scoring.
- **`claim_billing`**: Health insurance scheme reimbursement claims (UCS, SSS, CSMBS).
- **`qa_incidents`**: Clinical incident and near-miss event reporting.
- **`int_sync_logs`**: HIMPRO ETL synchronization logs, retry counters.
- **`audit_events`**: Append-only cryptographic audit logs (`BIGINT AUTO_INCREMENT` PK, SHA-256 checksum).
