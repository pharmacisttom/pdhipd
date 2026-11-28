-- ============================================================================
-- PROPOSED SCHEMA DDL - MYSQL 8.x (RC01)
-- Project: PDH IPD Paperless - Pluakdaeng Hospital
-- Database: pdhipdnext_db
-- Target Engine: MySQL 8.x (Preferred: MySQL 8.4 LTS)
-- Storage Engine: InnoDB
-- Character Set: utf8mb4 / Collation: utf8mb4_0900_ai_ci (utf8mb4_bin for identifiers)
-- Status: PROPOSAL ONLY - OFFLINE VERIFICATION (DO NOT EXECUTE DIRECTLY)
-- ============================================================================

-- SQL Mode: STRICT_TRANS_TABLES,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION
SET NAMES utf8mb4;
SET FOREIGN_KEY_CHECKS = 0;

-- ----------------------------------------------------------------------------
-- DOMAIN: sys_ (System Configuration & Distributed Locks)
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS sys_configs (
    config_key VARCHAR(100) COLLATE utf8mb4_bin NOT NULL PRIMARY KEY,
    config_value TEXT NOT NULL,
    description VARCHAR(255) NULL,
    is_sensitive BOOLEAN NOT NULL DEFAULT FALSE,
    updated_by VARCHAR(64) NOT NULL,
    updated_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE IF NOT EXISTS sys_locks (
    lock_key VARCHAR(100) COLLATE utf8mb4_bin NOT NULL PRIMARY KEY,
    owner_id VARCHAR(100) NOT NULL,
    acquired_at DATETIME(3) NOT NULL,
    expires_at DATETIME(3) NOT NULL,
    INDEX idx_sys_locks_expiry (expires_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- ----------------------------------------------------------------------------
-- DOMAIN: auth_ (Authentication, RBAC & Clinical Sessions)
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS auth_users (
    user_id CHAR(36) NOT NULL PRIMARY KEY,
    username VARCHAR(100) COLLATE utf8mb4_bin NOT NULL UNIQUE,
    password_hash VARCHAR(255) NOT NULL,
    full_name VARCHAR(150) NOT NULL,
    professional_license_no VARCHAR(50) NULL,
    hospital_role VARCHAR(50) NOT NULL,
    department_id VARCHAR(50) NULL,
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
    updated_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE IF NOT EXISTS auth_roles (
    role_id VARCHAR(50) COLLATE utf8mb4_bin NOT NULL PRIMARY KEY,
    role_name VARCHAR(100) NOT NULL,
    description VARCHAR(255) NULL,
    created_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE IF NOT EXISTS auth_user_roles (
    user_id CHAR(36) NOT NULL,
    role_id VARCHAR(50) COLLATE utf8mb4_bin NOT NULL,
    assigned_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
    PRIMARY KEY (user_id, role_id),
    CONSTRAINT fk_aur_user FOREIGN KEY (user_id) REFERENCES auth_users(user_id) ON DELETE CASCADE,
    CONSTRAINT fk_aur_role FOREIGN KEY (role_id) REFERENCES auth_roles(role_id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE IF NOT EXISTS auth_sessions (
    session_id CHAR(36) NOT NULL PRIMARY KEY,
    user_id CHAR(36) NOT NULL,
    token_hash VARCHAR(255) NOT NULL,
    ip_address VARCHAR(45) NULL,
    user_agent VARCHAR(255) NULL,
    expires_at DATETIME(3) NOT NULL,
    created_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
    INDEX idx_auth_sessions_user (user_id),
    INDEX idx_auth_sessions_expiry (expires_at),
    CONSTRAINT fk_asess_user FOREIGN KEY (user_id) REFERENCES auth_users(user_id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- ----------------------------------------------------------------------------
-- DOMAIN: mst_ (Master Data & Code Systems)
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS mst_wards (
    ward_id VARCHAR(50) COLLATE utf8mb4_bin NOT NULL PRIMARY KEY,
    ward_code VARCHAR(20) COLLATE utf8mb4_bin NOT NULL UNIQUE,
    ward_name VARCHAR(100) NOT NULL,
    building VARCHAR(50) NULL,
    floor VARCHAR(20) NULL,
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE IF NOT EXISTS mst_beds (
    bed_id VARCHAR(50) COLLATE utf8mb4_bin NOT NULL PRIMARY KEY,
    ward_id VARCHAR(50) COLLATE utf8mb4_bin NOT NULL,
    bed_number VARCHAR(20) COLLATE utf8mb4_bin NOT NULL,
    bed_type VARCHAR(50) NOT NULL DEFAULT 'STANDARD',
    is_occupied BOOLEAN NOT NULL DEFAULT FALSE,
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
    UNIQUE KEY uq_mst_bed_ward_num (ward_id, bed_number),
    CONSTRAINT fk_mst_beds_ward FOREIGN KEY (ward_id) REFERENCES mst_wards(ward_id) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE IF NOT EXISTS mst_icd10 (
    code VARCHAR(20) COLLATE utf8mb4_bin NOT NULL PRIMARY KEY,
    description_en VARCHAR(255) NOT NULL,
    description_th VARCHAR(255) NULL,
    is_active BOOLEAN NOT NULL DEFAULT TRUE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE IF NOT EXISTS mst_drugs (
    drug_id VARCHAR(50) COLLATE utf8mb4_bin NOT NULL PRIMARY KEY,
    drug_code VARCHAR(50) COLLATE utf8mb4_bin NOT NULL UNIQUE,
    generic_name VARCHAR(255) NOT NULL,
    trade_name VARCHAR(255) NULL,
    strength VARCHAR(100) NULL,
    dosage_form VARCHAR(50) NULL,
    is_high_alert BOOLEAN NOT NULL DEFAULT FALSE,
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- ----------------------------------------------------------------------------
-- DOMAIN: pat_ (Canonical Patient & Demographics)
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS pat_patients (
    patient_id CHAR(36) NOT NULL PRIMARY KEY,
    hn VARCHAR(20) COLLATE utf8mb4_bin NOT NULL UNIQUE,
    national_id VARCHAR(20) COLLATE utf8mb4_bin NULL,
    passport_no VARCHAR(30) COLLATE utf8mb4_bin NULL,
    title VARCHAR(30) NULL,
    first_name VARCHAR(100) NOT NULL,
    last_name VARCHAR(100) NOT NULL,
    dob DATE NOT NULL,
    gender VARCHAR(10) NOT NULL,
    blood_group VARCHAR(10) NULL,
    rh_group VARCHAR(10) NULL,
    phone_number VARCHAR(30) NULL,
    address_text TEXT NULL,
    death_status BOOLEAN NOT NULL DEFAULT FALSE,
    death_datetime DATETIME(3) NULL,
    lock_version INT NOT NULL DEFAULT 0,
    created_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
    updated_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
    INDEX idx_pat_dob (dob),
    INDEX idx_pat_name (last_name, first_name)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE IF NOT EXISTS pat_external_identifiers (
    identifier_id CHAR(36) NOT NULL PRIMARY KEY,
    patient_id CHAR(36) NOT NULL,
    source_namespace VARCHAR(100) COLLATE utf8mb4_bin NOT NULL,
    source_system VARCHAR(100) NOT NULL,
    source_database VARCHAR(100) NOT NULL,
    source_table VARCHAR(100) NOT NULL,
    source_key VARCHAR(100) COLLATE utf8mb4_bin NOT NULL,
    id_type VARCHAR(50) NOT NULL,
    identifier_value VARCHAR(100) COLLATE utf8mb4_bin NOT NULL,
    evidence_date DATETIME(3) NOT NULL,
    provenance VARCHAR(255) NOT NULL,
    verification_status VARCHAR(50) NOT NULL DEFAULT 'NOT_VERIFIED',
    is_primary BOOLEAN NOT NULL DEFAULT FALSE,
    created_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
    UNIQUE KEY uq_pat_ext_id (source_system, source_table, source_key, id_type),
    INDEX idx_pat_ext_val (id_type, identifier_value),
    CONSTRAINT fk_pat_ext_patient FOREIGN KEY (patient_id) REFERENCES pat_patients(patient_id) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE IF NOT EXISTS pat_allergies (
    allergy_id CHAR(36) NOT NULL PRIMARY KEY,
    patient_id CHAR(36) NOT NULL,
    drug_id VARCHAR(50) COLLATE utf8mb4_bin NULL,
    allergen_name VARCHAR(255) NOT NULL,
    reaction_symptoms TEXT NOT NULL,
    severity_level VARCHAR(50) NOT NULL DEFAULT 'MODERATE',
    verification_status VARCHAR(50) NOT NULL DEFAULT 'UNCONFIRMED',
    reported_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
    verified_by CHAR(36) NULL,
    verified_at DATETIME(3) NULL,
    created_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
    INDEX idx_pat_allergies_pat (patient_id),
    CONSTRAINT fk_pat_allergies_pat FOREIGN KEY (patient_id) REFERENCES pat_patients(patient_id) ON DELETE RESTRICT,
    CONSTRAINT fk_pat_allergies_drug FOREIGN KEY (drug_id) REFERENCES mst_drugs(drug_id) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- ----------------------------------------------------------------------------
-- DOMAIN: enc_ (Canonical Encounter & Hospital Stay)
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS enc_encounters (
    encounter_id CHAR(36) NOT NULL PRIMARY KEY,
    patient_id CHAR(36) NOT NULL,
    an VARCHAR(20) COLLATE utf8mb4_bin NOT NULL UNIQUE,
    vn VARCHAR(20) COLLATE utf8mb4_bin NULL,
    encounter_type VARCHAR(30) NOT NULL DEFAULT 'IPD',
    admission_datetime DATETIME(3) NOT NULL,
    discharge_datetime DATETIME(3) NULL,
    discharge_status VARCHAR(50) NULL,
    discharge_type VARCHAR(50) NULL,
    attending_doctor_id CHAR(36) NOT NULL,
    admission_ward_id VARCHAR(50) COLLATE utf8mb4_bin NOT NULL,
    current_ward_id VARCHAR(50) COLLATE utf8mb4_bin NOT NULL,
    lock_version INT NOT NULL DEFAULT 0,
    created_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
    updated_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
    INDEX idx_enc_patient (patient_id),
    INDEX idx_enc_admission (admission_datetime),
    INDEX idx_enc_ward (current_ward_id),
    CONSTRAINT fk_enc_patient FOREIGN KEY (patient_id) REFERENCES pat_patients(patient_id) ON DELETE RESTRICT,
    CONSTRAINT fk_enc_adm_ward FOREIGN KEY (admission_ward_id) REFERENCES mst_wards(ward_id) ON DELETE RESTRICT,
    CONSTRAINT fk_enc_cur_ward FOREIGN KEY (current_ward_id) REFERENCES mst_wards(ward_id) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE IF NOT EXISTS enc_external_identifiers (
    identifier_id CHAR(36) NOT NULL PRIMARY KEY,
    encounter_id CHAR(36) NOT NULL,
    source_namespace VARCHAR(100) COLLATE utf8mb4_bin NOT NULL,
    source_system VARCHAR(100) NOT NULL,
    source_database VARCHAR(100) NOT NULL,
    source_table VARCHAR(100) NOT NULL,
    source_key VARCHAR(100) COLLATE utf8mb4_bin NOT NULL,
    id_type VARCHAR(50) NOT NULL,
    identifier_value VARCHAR(100) COLLATE utf8mb4_bin NOT NULL,
    evidence_date DATETIME(3) NOT NULL,
    provenance VARCHAR(255) NOT NULL,
    verification_status VARCHAR(50) NOT NULL DEFAULT 'NOT_VERIFIED',
    created_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
    UNIQUE KEY uq_enc_ext_id (source_system, source_table, source_key, id_type),
    INDEX idx_enc_ext_val (id_type, identifier_value),
    CONSTRAINT fk_enc_ext_enc FOREIGN KEY (encounter_id) REFERENCES enc_encounters(encounter_id) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- ----------------------------------------------------------------------------
-- DOMAIN: adt_ (Admission, Discharge & Bed Management)
-- Safeguard: Active bed assignment uniqueness via STORED GENERATED COLUMN
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS adt_bed_assignments (
    assignment_id CHAR(36) NOT NULL PRIMARY KEY,
    encounter_id CHAR(36) NOT NULL,
    patient_id CHAR(36) NOT NULL,
    ward_id VARCHAR(50) COLLATE utf8mb4_bin NOT NULL,
    bed_id VARCHAR(50) COLLATE utf8mb4_bin NOT NULL,
    assign_datetime DATETIME(3) NOT NULL,
    release_datetime DATETIME(3) NULL,
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    -- Emulation of PostgreSQL partial index: WHERE is_active = TRUE AND release_datetime IS NULL
    active_bed_key VARCHAR(64) GENERATED ALWAYS AS (
        CASE WHEN is_active = TRUE AND release_datetime IS NULL THEN bed_id ELSE NULL END
    ) STORED,
    created_by CHAR(36) NOT NULL,
    created_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
    UNIQUE KEY uq_adt_active_bed (active_bed_key),
    INDEX idx_adt_enc (encounter_id),
    INDEX idx_adt_pat (patient_id),
    CONSTRAINT fk_adt_enc FOREIGN KEY (encounter_id) REFERENCES enc_encounters(encounter_id) ON DELETE RESTRICT,
    CONSTRAINT fk_adt_pat FOREIGN KEY (patient_id) REFERENCES pat_patients(patient_id) ON DELETE RESTRICT,
    CONSTRAINT fk_adt_ward FOREIGN KEY (ward_id) REFERENCES mst_wards(ward_id) ON DELETE RESTRICT,
    CONSTRAINT fk_adt_bed FOREIGN KEY (bed_id) REFERENCES mst_beds(bed_id) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE IF NOT EXISTS adt_transfers (
    transfer_id CHAR(36) NOT NULL PRIMARY KEY,
    encounter_id CHAR(36) NOT NULL,
    from_ward_id VARCHAR(50) COLLATE utf8mb4_bin NOT NULL,
    to_ward_id VARCHAR(50) COLLATE utf8mb4_bin NOT NULL,
    transfer_status VARCHAR(30) NOT NULL DEFAULT 'REQUESTED',
    requested_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
    completed_at DATETIME(3) NULL,
    requested_by CHAR(36) NOT NULL,
    CONSTRAINT fk_trf_enc FOREIGN KEY (encounter_id) REFERENCES enc_encounters(encounter_id) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- ----------------------------------------------------------------------------
-- DOMAIN: cln_ (Clinical Documentation & Vitals)
-- Safeguard: Signed clinical document immutability & version history
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS cln_clinical_notes (
    note_id CHAR(36) NOT NULL PRIMARY KEY,
    encounter_id CHAR(36) NOT NULL,
    patient_id CHAR(36) NOT NULL,
    note_type VARCHAR(50) NOT NULL,
    title VARCHAR(200) NOT NULL,
    content LONGTEXT NOT NULL,
    author_id CHAR(36) NOT NULL,
    is_signed BOOLEAN NOT NULL DEFAULT FALSE,
    signed_at DATETIME(3) NULL,
    signer_id CHAR(36) NULL,
    signature_digest VARCHAR(128) NULL,
    lock_version INT NOT NULL DEFAULT 0,
    created_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
    updated_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
    INDEX idx_cln_enc (encounter_id),
    INDEX idx_cln_pat (patient_id),
    CONSTRAINT fk_cln_enc FOREIGN KEY (encounter_id) REFERENCES enc_encounters(encounter_id) ON DELETE RESTRICT,
    CONSTRAINT fk_cln_pat FOREIGN KEY (patient_id) REFERENCES pat_patients(patient_id) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE IF NOT EXISTS cln_document_versions (
    version_id CHAR(36) NOT NULL PRIMARY KEY,
    note_id CHAR(36) NOT NULL,
    version_number INT NOT NULL,
    snapshot_content LONGTEXT NOT NULL,
    snapshot_digest VARCHAR(128) NOT NULL,
    modified_by CHAR(36) NOT NULL,
    modified_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
    edit_reason VARCHAR(255) NOT NULL,
    UNIQUE KEY uq_cln_doc_ver (note_id, version_number),
    CONSTRAINT fk_cln_ver_note FOREIGN KEY (note_id) REFERENCES cln_clinical_notes(note_id) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE IF NOT EXISTS cln_vital_signs (
    vital_id CHAR(36) NOT NULL PRIMARY KEY,
    encounter_id CHAR(36) NOT NULL,
    patient_id CHAR(36) NOT NULL,
    record_datetime DATETIME(3) NOT NULL,
    temperature DECIMAL(4,1) NULL,
    heart_rate INT NULL,
    respiratory_rate INT NULL,
    systolic_bp INT NULL,
    diastolic_bp INT NULL,
    spo2 DECIMAL(4,1) NULL,
    pain_score INT NULL,
    recorded_by CHAR(36) NOT NULL,
    created_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
    INDEX idx_vitals_enc_time (encounter_id, record_datetime),
    CONSTRAINT fk_vitals_enc FOREIGN KEY (encounter_id) REFERENCES enc_encounters(encounter_id) ON DELETE RESTRICT,
    CONSTRAINT fk_vitals_pat FOREIGN KEY (patient_id) REFERENCES pat_patients(patient_id) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- ----------------------------------------------------------------------------
-- DOMAIN: dx_ (Diagnoses & Coding)
-- Safeguard: Exactly one Principal Diagnosis per Encounter via STORED GENERATED COLUMN
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS dx_diagnoses (
    diagnosis_id CHAR(36) NOT NULL PRIMARY KEY,
    encounter_id CHAR(36) NOT NULL,
    patient_id CHAR(36) NOT NULL,
    icd10_code VARCHAR(20) COLLATE utf8mb4_bin NOT NULL,
    diagnosis_name VARCHAR(255) NOT NULL,
    diagnosis_type VARCHAR(50) NOT NULL,
    is_principal BOOLEAN NOT NULL DEFAULT FALSE,
    -- Emulation of PostgreSQL partial index: WHERE is_principal = TRUE
    principal_dx_key VARCHAR(64) GENERATED ALWAYS AS (
        CASE WHEN is_principal = TRUE THEN encounter_id ELSE NULL END
    ) STORED,
    diagnosed_by CHAR(36) NOT NULL,
    diagnosed_at DATETIME(3) NOT NULL,
    created_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
    UNIQUE KEY uq_dx_principal (principal_dx_key),
    INDEX idx_dx_enc (encounter_id),
    INDEX idx_dx_code (icd10_code),
    CONSTRAINT fk_dx_enc FOREIGN KEY (encounter_id) REFERENCES enc_encounters(encounter_id) ON DELETE RESTRICT,
    CONSTRAINT fk_dx_pat FOREIGN KEY (patient_id) REFERENCES pat_patients(patient_id) ON DELETE RESTRICT,
    CONSTRAINT fk_dx_icd10 FOREIGN KEY (icd10_code) REFERENCES mst_icd10(code) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- ----------------------------------------------------------------------------
-- DOMAIN: ord_ (General Orders & Idempotency)
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS ord_orders (
    order_id CHAR(36) NOT NULL PRIMARY KEY,
    encounter_id CHAR(36) NOT NULL,
    patient_id CHAR(36) NOT NULL,
    order_category VARCHAR(50) NOT NULL,
    idempotency_key VARCHAR(64) COLLATE utf8mb4_bin NOT NULL UNIQUE,
    order_datetime DATETIME(3) NOT NULL,
    ordering_doctor_id CHAR(36) NOT NULL,
    order_status VARCHAR(30) NOT NULL DEFAULT 'ACTIVE',
    created_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
    updated_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
    INDEX idx_ord_enc (encounter_id),
    CONSTRAINT fk_ord_enc FOREIGN KEY (encounter_id) REFERENCES enc_encounters(encounter_id) ON DELETE RESTRICT,
    CONSTRAINT fk_ord_pat FOREIGN KEY (patient_id) REFERENCES pat_patients(patient_id) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- ----------------------------------------------------------------------------
-- DOMAIN: pha_ (Pharmacy Orders & Verification)
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS pha_medication_orders (
    med_order_id CHAR(36) NOT NULL PRIMARY KEY,
    order_id CHAR(36) NOT NULL,
    encounter_id CHAR(36) NOT NULL,
    patient_id CHAR(36) NOT NULL,
    drug_id VARCHAR(50) COLLATE utf8mb4_bin NOT NULL,
    drug_name VARCHAR(255) NOT NULL,
    dose DECIMAL(10,3) NOT NULL,
    unit VARCHAR(50) NOT NULL,
    route VARCHAR(50) NOT NULL,
    frequency VARCHAR(50) NOT NULL,
    order_type VARCHAR(30) NOT NULL DEFAULT 'CONTINUOUS',
    start_datetime DATETIME(3) NOT NULL,
    end_datetime DATETIME(3) NULL,
    idempotency_key VARCHAR(64) COLLATE utf8mb4_bin NOT NULL UNIQUE,
    verification_status VARCHAR(50) NOT NULL DEFAULT 'PENDING',
    verified_by CHAR(36) NULL,
    verified_at DATETIME(3) NULL,
    special_instructions TEXT NULL,
    lock_version INT NOT NULL DEFAULT 0,
    created_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
    updated_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
    INDEX idx_pha_enc (encounter_id),
    INDEX idx_pha_status (verification_status),
    CONSTRAINT fk_pha_ord FOREIGN KEY (order_id) REFERENCES ord_orders(order_id) ON DELETE CASCADE,
    CONSTRAINT fk_pha_enc FOREIGN KEY (encounter_id) REFERENCES enc_encounters(encounter_id) ON DELETE RESTRICT,
    CONSTRAINT fk_pha_pat FOREIGN KEY (patient_id) REFERENCES pat_patients(patient_id) ON DELETE RESTRICT,
    CONSTRAINT fk_pha_drug FOREIGN KEY (drug_id) REFERENCES mst_drugs(drug_id) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- ----------------------------------------------------------------------------
-- DOMAIN: emar_ (Electronic Medication Administration Record)
-- Safeguard: Duplicate administration prevention via STORED GENERATED KEY
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS emar_administrations (
    admin_id CHAR(36) NOT NULL PRIMARY KEY,
    med_order_id CHAR(36) NOT NULL,
    encounter_id CHAR(36) NOT NULL,
    patient_id CHAR(36) NOT NULL,
    scheduled_datetime DATETIME(3) NOT NULL,
    actual_admin_datetime DATETIME(3) NULL,
    admin_status VARCHAR(50) NOT NULL DEFAULT 'PENDING',
    administered_by CHAR(36) NULL,
    dose_given DECIMAL(10,3) NULL,
    unit VARCHAR(50) NULL,
    route VARCHAR(50) NULL,
    notes TEXT NULL,
    -- Composite deduplication key ensuring no double administration for the same order and minute slot
    admin_dedup_key VARCHAR(128) GENERATED ALWAYS AS (
        CONCAT(med_order_id, '_', DATE_FORMAT(scheduled_datetime, '%Y%m%d%H%i'))
    ) STORED,
    created_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
    UNIQUE KEY uq_emar_dedup (admin_dedup_key),
    INDEX idx_emar_enc (encounter_id),
    INDEX idx_emar_schedule (scheduled_datetime),
    CONSTRAINT fk_emar_med_ord FOREIGN KEY (med_order_id) REFERENCES pha_medication_orders(med_order_id) ON DELETE RESTRICT,
    CONSTRAINT fk_emar_enc FOREIGN KEY (encounter_id) REFERENCES enc_encounters(encounter_id) ON DELETE RESTRICT,
    CONSTRAINT fk_emar_pat FOREIGN KEY (patient_id) REFERENCES pat_patients(patient_id) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- ----------------------------------------------------------------------------
-- DOMAIN: bcma_ (Bar Code Medication Administration Verification)
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS bcma_scans (
    scan_id CHAR(36) NOT NULL PRIMARY KEY,
    admin_id CHAR(36) NOT NULL,
    patient_id CHAR(36) NOT NULL,
    scanned_wristband_code VARCHAR(100) COLLATE utf8mb4_bin NOT NULL,
    scanned_medication_barcode VARCHAR(100) COLLATE utf8mb4_bin NOT NULL,
    verification_result VARCHAR(50) NOT NULL,
    scanned_by CHAR(36) NOT NULL,
    scanned_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
    override_reason TEXT NULL,
    supervisor_override_id CHAR(36) NULL,
    CONSTRAINT fk_bcma_admin FOREIGN KEY (admin_id) REFERENCES emar_administrations(admin_id) ON DELETE RESTRICT,
    CONSTRAINT fk_bcma_pat FOREIGN KEY (patient_id) REFERENCES pat_patients(patient_id) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- ----------------------------------------------------------------------------
-- DOMAIN: nur_ (Nursing Assessments & Care Plans)
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS nur_assessments (
    assessment_id CHAR(36) NOT NULL PRIMARY KEY,
    encounter_id CHAR(36) NOT NULL,
    patient_id CHAR(36) NOT NULL,
    template_type VARCHAR(50) NOT NULL,
    assessment_data JSON NOT NULL,
    assessed_by CHAR(36) NOT NULL,
    assessed_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
    CONSTRAINT fk_nur_ass_enc FOREIGN KEY (encounter_id) REFERENCES enc_encounters(encounter_id) ON DELETE RESTRICT,
    CONSTRAINT fk_nur_ass_pat FOREIGN KEY (patient_id) REFERENCES pat_patients(patient_id) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE IF NOT EXISTS nur_care_plans (
    plan_id CHAR(36) NOT NULL PRIMARY KEY,
    encounter_id CHAR(36) NOT NULL,
    nursing_diagnosis VARCHAR(255) NOT NULL,
    goal TEXT NOT NULL,
    intervention TEXT NOT NULL,
    evaluation TEXT NULL,
    status VARCHAR(30) NOT NULL DEFAULT 'ACTIVE',
    created_by CHAR(36) NOT NULL,
    created_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
    CONSTRAINT fk_nur_plan_enc FOREIGN KEY (encounter_id) REFERENCES enc_encounters(encounter_id) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- ----------------------------------------------------------------------------
-- DOMAIN: medrec_ (Medication Reconciliation)
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS medrec_reconciliations (
    reconciliation_id CHAR(36) NOT NULL PRIMARY KEY,
    encounter_id CHAR(36) NOT NULL,
    patient_id CHAR(36) NOT NULL,
    stage VARCHAR(50) NOT NULL,
    home_medication_name VARCHAR(255) NOT NULL,
    dosage_instruction VARCHAR(255) NOT NULL,
    reconciliation_action VARCHAR(50) NOT NULL,
    action_reason VARCHAR(255) NULL,
    reconciled_by CHAR(36) NOT NULL,
    reconciled_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
    CONSTRAINT fk_medrec_enc FOREIGN KEY (encounter_id) REFERENCES enc_encounters(encounter_id) ON DELETE RESTRICT,
    CONSTRAINT fk_medrec_pat FOREIGN KEY (patient_id) REFERENCES pat_patients(patient_id) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- ----------------------------------------------------------------------------
-- DOMAIN: adr_ (Adverse Drug Reactions)
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS adr_reports (
    adr_id CHAR(36) NOT NULL PRIMARY KEY,
    encounter_id CHAR(36) NOT NULL,
    patient_id CHAR(36) NOT NULL,
    drug_id VARCHAR(50) COLLATE utf8mb4_bin NOT NULL,
    reaction_symptoms TEXT NOT NULL,
    naranjo_score INT NULL,
    reported_by CHAR(36) NOT NULL,
    reported_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
    CONSTRAINT fk_adr_enc FOREIGN KEY (encounter_id) REFERENCES enc_encounters(encounter_id) ON DELETE RESTRICT,
    CONSTRAINT fk_adr_pat FOREIGN KEY (patient_id) REFERENCES pat_patients(patient_id) ON DELETE RESTRICT,
    CONSTRAINT fk_adr_drug FOREIGN KEY (drug_id) REFERENCES mst_drugs(drug_id) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- ----------------------------------------------------------------------------
-- DOMAIN: lab_ (Laboratory Requests & Results)
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS lab_requests (
    lab_request_id CHAR(36) NOT NULL PRIMARY KEY,
    order_id CHAR(36) NOT NULL,
    encounter_id CHAR(36) NOT NULL,
    patient_id CHAR(36) NOT NULL,
    test_code VARCHAR(50) COLLATE utf8mb4_bin NOT NULL,
    test_name VARCHAR(255) NOT NULL,
    specimen_type VARCHAR(100) NOT NULL,
    status VARCHAR(30) NOT NULL DEFAULT 'REQUESTED',
    requested_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
    CONSTRAINT fk_lab_req_ord FOREIGN KEY (order_id) REFERENCES ord_orders(order_id) ON DELETE RESTRICT,
    CONSTRAINT fk_lab_req_enc FOREIGN KEY (encounter_id) REFERENCES enc_encounters(encounter_id) ON DELETE RESTRICT,
    CONSTRAINT fk_lab_req_pat FOREIGN KEY (patient_id) REFERENCES pat_patients(patient_id) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE IF NOT EXISTS lab_results (
    result_id CHAR(36) NOT NULL PRIMARY KEY,
    lab_request_id CHAR(36) NOT NULL,
    test_item_code VARCHAR(50) COLLATE utf8mb4_bin NOT NULL,
    test_item_name VARCHAR(255) NOT NULL,
    result_value VARCHAR(255) NOT NULL,
    unit VARCHAR(50) NULL,
    reference_range VARCHAR(100) NULL,
    abnormal_flag VARCHAR(20) NULL,
    verified_by CHAR(36) NULL,
    verified_at DATETIME(3) NULL,
    created_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
    CONSTRAINT fk_lab_res_req FOREIGN KEY (lab_request_id) REFERENCES lab_requests(lab_request_id) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- ----------------------------------------------------------------------------
-- DOMAIN: rad_ (Radiology)
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS rad_requests (
    rad_request_id CHAR(36) NOT NULL PRIMARY KEY,
    order_id CHAR(36) NOT NULL,
    encounter_id CHAR(36) NOT NULL,
    patient_id CHAR(36) NOT NULL,
    procedure_name VARCHAR(255) NOT NULL,
    status VARCHAR(30) NOT NULL DEFAULT 'PENDING',
    report_text LONGTEXT NULL,
    reported_at DATETIME(3) NULL,
    radiologist_id CHAR(36) NULL,
    CONSTRAINT fk_rad_req_ord FOREIGN KEY (order_id) REFERENCES ord_orders(order_id) ON DELETE RESTRICT,
    CONSTRAINT fk_rad_req_enc FOREIGN KEY (encounter_id) REFERENCES enc_encounters(encounter_id) ON DELETE RESTRICT,
    CONSTRAINT fk_rad_req_pat FOREIGN KEY (patient_id) REFERENCES pat_patients(patient_id) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- ----------------------------------------------------------------------------
-- DOMAIN: or_ (Operating Room & Operative Notes)
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS or_bookings (
    booking_id CHAR(36) NOT NULL PRIMARY KEY,
    encounter_id CHAR(36) NOT NULL,
    procedure_name VARCHAR(255) NOT NULL,
    planned_datetime DATETIME(3) NOT NULL,
    surgeon_id CHAR(36) NOT NULL,
    status VARCHAR(30) NOT NULL DEFAULT 'SCHEDULED',
    CONSTRAINT fk_or_book_enc FOREIGN KEY (encounter_id) REFERENCES enc_encounters(encounter_id) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE IF NOT EXISTS or_operation_notes (
    op_note_id CHAR(36) NOT NULL PRIMARY KEY,
    booking_id CHAR(36) NOT NULL,
    pre_op_dx VARCHAR(255) NOT NULL,
    post_op_dx VARCHAR(255) NOT NULL,
    operative_findings LONGTEXT NOT NULL,
    procedure_description LONGTEXT NOT NULL,
    blood_loss_ml INT NULL,
    start_datetime DATETIME(3) NOT NULL,
    end_datetime DATETIME(3) NOT NULL,
    primary_surgeon_id CHAR(36) NOT NULL,
    signed_at DATETIME(3) NULL,
    CONSTRAINT fk_or_note_book FOREIGN KEY (booking_id) REFERENCES or_bookings(booking_id) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- ----------------------------------------------------------------------------
-- DOMAIN: anes_ (Anesthesia Records)
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS anes_records (
    record_id CHAR(36) NOT NULL PRIMARY KEY,
    booking_id CHAR(36) NOT NULL,
    anesthesia_type VARCHAR(50) NOT NULL,
    asa_class VARCHAR(10) NOT NULL,
    anesthesiologist_id CHAR(36) NOT NULL,
    start_datetime DATETIME(3) NOT NULL,
    end_datetime DATETIME(3) NOT NULL,
    complications TEXT NULL,
    CONSTRAINT fk_anes_book FOREIGN KEY (booking_id) REFERENCES or_bookings(booking_id) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- ----------------------------------------------------------------------------
-- DOMAIN: bb_ (Blood Bank & Transfusions)
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS bb_crossmatch_requests (
    request_id CHAR(36) NOT NULL PRIMARY KEY,
    encounter_id CHAR(36) NOT NULL,
    blood_component VARCHAR(50) NOT NULL,
    units_requested INT NOT NULL,
    status VARCHAR(30) NOT NULL DEFAULT 'REQUESTED',
    requested_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
    CONSTRAINT fk_bb_req_enc FOREIGN KEY (encounter_id) REFERENCES enc_encounters(encounter_id) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE IF NOT EXISTS bb_transfusions (
    transfusion_id CHAR(36) NOT NULL PRIMARY KEY,
    request_id CHAR(36) NOT NULL,
    encounter_id CHAR(36) NOT NULL,
    unit_barcode VARCHAR(100) COLLATE utf8mb4_bin NOT NULL,
    blood_group VARCHAR(10) NOT NULL,
    rh_factor VARCHAR(10) NOT NULL,
    dual_verif_nurse1_id CHAR(36) NOT NULL,
    dual_verif_nurse2_id CHAR(36) NOT NULL,
    start_datetime DATETIME(3) NOT NULL,
    end_datetime DATETIME(3) NULL,
    reaction_noted BOOLEAN NOT NULL DEFAULT FALSE,
    reaction_notes TEXT NULL,
    CONSTRAINT fk_bb_trf_req FOREIGN KEY (request_id) REFERENCES bb_crossmatch_requests(request_id) ON DELETE RESTRICT,
    CONSTRAINT fk_bb_trf_enc FOREIGN KEY (encounter_id) REFERENCES enc_encounters(encounter_id) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- ----------------------------------------------------------------------------
-- DOMAIN: nut_ (Clinical Nutrition & Diet Orders)
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS nut_diet_orders (
    diet_order_id CHAR(36) NOT NULL PRIMARY KEY,
    encounter_id CHAR(36) NOT NULL,
    diet_type VARCHAR(100) NOT NULL,
    consistency VARCHAR(50) NOT NULL,
    special_instructions TEXT NULL,
    ordered_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
    CONSTRAINT fk_nut_enc FOREIGN KEY (encounter_id) REFERENCES enc_encounters(encounter_id) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- ----------------------------------------------------------------------------
-- DOMAIN: ic_ (Infection Control & Healthcare-Associated Infections)
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS ic_infections (
    infection_id CHAR(36) NOT NULL PRIMARY KEY,
    encounter_id CHAR(36) NOT NULL,
    patient_id CHAR(36) NOT NULL,
    pathogen_name VARCHAR(255) NOT NULL,
    is_hai BOOLEAN NOT NULL DEFAULT FALSE,
    isolation_type VARCHAR(50) NOT NULL DEFAULT 'STANDARD',
    identified_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
    CONSTRAINT fk_ic_enc FOREIGN KEY (encounter_id) REFERENCES enc_encounters(encounter_id) ON DELETE RESTRICT,
    CONSTRAINT fk_ic_pat FOREIGN KEY (patient_id) REFERENCES pat_patients(patient_id) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- ----------------------------------------------------------------------------
-- DOMAIN: dsc_ (Discharge Summaries)
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS dsc_discharge_summaries (
    summary_id CHAR(36) NOT NULL PRIMARY KEY,
    encounter_id CHAR(36) NOT NULL,
    patient_id CHAR(36) NOT NULL,
    discharge_condition VARCHAR(100) NOT NULL,
    home_meds_summary TEXT NULL,
    follow_up_instructions TEXT NULL,
    signed_by CHAR(36) NULL,
    signed_at DATETIME(3) NULL,
    lock_version INT NOT NULL DEFAULT 0,
    created_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
    CONSTRAINT fk_dsc_enc FOREIGN KEY (encounter_id) REFERENCES enc_encounters(encounter_id) ON DELETE RESTRICT,
    CONSTRAINT fk_dsc_pat FOREIGN KEY (patient_id) REFERENCES pat_patients(patient_id) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- ----------------------------------------------------------------------------
-- DOMAIN: mr_ (Medical Records Management)
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS mr_medical_records (
    record_id CHAR(36) NOT NULL PRIMARY KEY,
    encounter_id CHAR(36) NOT NULL,
    chart_status VARCHAR(50) NOT NULL DEFAULT 'INCOMPLETE',
    chart_location VARCHAR(100) NULL,
    deadline_date DATE NOT NULL,
    finalized_at DATETIME(3) NULL,
    finalized_by CHAR(36) NULL,
    CONSTRAINT fk_mr_enc FOREIGN KEY (encounter_id) REFERENCES enc_encounters(encounter_id) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- ----------------------------------------------------------------------------
-- DOMAIN: drg_ (DRG Coding & Relative Weight)
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS drg_calculations (
    calculation_id CHAR(36) NOT NULL PRIMARY KEY,
    encounter_id CHAR(36) NOT NULL,
    drg_version VARCHAR(20) NOT NULL,
    drg_code VARCHAR(20) COLLATE utf8mb4_bin NOT NULL,
    relative_weight DECIMAL(8,4) NOT NULL,
    calculated_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
    CONSTRAINT fk_drg_enc FOREIGN KEY (encounter_id) REFERENCES enc_encounters(encounter_id) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- ----------------------------------------------------------------------------
-- DOMAIN: claim_ (Claims & Billing Reconciliation)
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS claim_billing (
    claim_id CHAR(36) NOT NULL PRIMARY KEY,
    encounter_id CHAR(36) NOT NULL,
    scheme_type VARCHAR(50) NOT NULL,
    total_charges DECIMAL(12,2) NOT NULL,
    claim_status VARCHAR(50) NOT NULL DEFAULT 'DRAFT',
    created_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
    CONSTRAINT fk_claim_enc FOREIGN KEY (encounter_id) REFERENCES enc_encounters(encounter_id) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- ----------------------------------------------------------------------------
-- DOMAIN: qa_ (Clinical QA & Patient Safety Incidents)
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS qa_incidents (
    incident_id CHAR(36) NOT NULL PRIMARY KEY,
    encounter_id CHAR(36) NULL,
    patient_id CHAR(36) NULL,
    severity_level VARCHAR(20) NOT NULL,
    description TEXT NOT NULL,
    reported_by CHAR(36) NOT NULL,
    reported_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
    CONSTRAINT fk_qa_enc FOREIGN KEY (encounter_id) REFERENCES enc_encounters(encounter_id) ON DELETE SET NULL,
    CONSTRAINT fk_qa_pat FOREIGN KEY (patient_id) REFERENCES pat_patients(patient_id) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- ----------------------------------------------------------------------------
-- DOMAIN: int_ (HIMPRO Integration Sync Logs)
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS int_sync_logs (
    log_id CHAR(36) NOT NULL PRIMARY KEY,
    sync_direction VARCHAR(50) NOT NULL DEFAULT 'HIMPRO_TO_PAPERLESS',
    source_table VARCHAR(100) NOT NULL,
    source_key VARCHAR(100) COLLATE utf8mb4_bin NOT NULL,
    target_table VARCHAR(100) NOT NULL,
    target_key VARCHAR(100) COLLATE utf8mb4_bin NOT NULL,
    sync_status VARCHAR(50) NOT NULL,
    error_message TEXT NULL,
    retry_count INT NOT NULL DEFAULT 0,
    executed_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
    INDEX idx_int_sync_status (sync_status, executed_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- ----------------------------------------------------------------------------
-- DOMAIN: audit_ (Immutable Append-Only Audit Trail)
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS audit_events (
    event_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    event_uuid CHAR(36) NOT NULL UNIQUE,
    event_timestamp DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
    actor_id VARCHAR(64) NOT NULL,
    actor_role VARCHAR(64) NULL,
    ip_address VARCHAR(45) NULL,
    action VARCHAR(64) NOT NULL,
    entity_type VARCHAR(64) NOT NULL,
    entity_id VARCHAR(64) NOT NULL,
    before_state JSON NULL,
    after_state JSON NULL,
    checksum VARCHAR(128) NOT NULL,
    INDEX idx_audit_entity (entity_type, entity_id),
    INDEX idx_audit_time (event_timestamp),
    INDEX idx_audit_actor (actor_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

SET FOREIGN_KEY_CHECKS = 1;
