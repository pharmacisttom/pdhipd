-- ============================================================================
-- ARCHIVED HISTORICAL SCHEMA - POSTGRESQL DESIGN (SUPERSEDED)
-- Project: PDH IPD Paperless - Pluakdaeng Hospital
-- Database: pdhipdnext_pg_db (Proposed Historical)
-- Status: SUPERSEDED by MySQL 8.x Architecture RC01
-- Notice: DO NOT EXECUTE. FOR ARCHIVAL AND TRACEABILITY PURPOSES ONLY.
-- ============================================================================

CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- Schemas
CREATE SCHEMA IF NOT EXISTS clinical;
CREATE SCHEMA IF NOT EXISTS identity;
CREATE SCHEMA IF NOT EXISTS orders;
CREATE SCHEMA IF NOT EXISTS audit;

-- Types / Enums
CREATE TYPE clinical.encounter_type AS ENUM ('IPD', 'OPD', 'EMERGENCY');
CREATE TYPE clinical.dx_type AS ENUM ('PRINCIPAL', 'CO_MORBIDITY', 'COMPLICATION', 'EXTERNAL_CAUSE', 'OTHER');
CREATE TYPE orders.order_category AS ENUM ('MEDICATION', 'LAB', 'RADIOLOGY', 'NURSING', 'PROCEDURE', 'DIET');
CREATE TYPE orders.order_status AS ENUM ('ACTIVE', 'COMPLETED', 'DISCONTINUED', 'CANCELLED');

-- Identity: Patients
CREATE TABLE identity.patients (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    national_id VARCHAR(13) UNIQUE,
    hn VARCHAR(20) NOT NULL,
    first_name VARCHAR(100) NOT NULL,
    last_name VARCHAR(100) NOT NULL,
    dob DATE NOT NULL,
    gender VARCHAR(10) NOT NULL,
    blood_group VARCHAR(10),
    rh_group VARCHAR(5),
    death_status BOOLEAN DEFAULT FALSE,
    death_datetime TIMESTAMPTZ,
    lock_version INT DEFAULT 0,
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP
);

CREATE UNIQUE INDEX idx_pat_hn ON identity.patients(hn);

-- Encounters
CREATE TABLE clinical.encounters (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    patient_id UUID NOT NULL REFERENCES identity.patients(id) ON DELETE RESTRICT,
    an VARCHAR(20) NOT NULL UNIQUE,
    vn VARCHAR(20),
    encounter_type clinical.encounter_type NOT NULL DEFAULT 'IPD',
    admission_datetime TIMESTAMPTZ NOT NULL,
    discharge_datetime TIMESTAMPTZ,
    discharge_status VARCHAR(50),
    discharge_type VARCHAR(50),
    attending_doctor_id VARCHAR(64) NOT NULL,
    admission_ward_id VARCHAR(64) NOT NULL,
    current_ward_id VARCHAR(64) NOT NULL,
    lock_version INT DEFAULT 0,
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP
);

-- ADT Bed Assignments with PostgreSQL Partial Index
CREATE TABLE clinical.bed_assignments (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    encounter_id UUID NOT NULL REFERENCES clinical.encounters(id) ON DELETE RESTRICT,
    patient_id UUID NOT NULL REFERENCES identity.patients(id) ON DELETE RESTRICT,
    ward_id VARCHAR(64) NOT NULL,
    bed_id VARCHAR(64) NOT NULL,
    assign_datetime TIMESTAMPTZ NOT NULL,
    release_datetime TIMESTAMPTZ,
    is_active BOOLEAN DEFAULT TRUE,
    created_by VARCHAR(64) NOT NULL,
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP
);

-- PostgreSQL Partial Unique Index: only 1 active encounter per bed
CREATE UNIQUE INDEX idx_bed_active_unique 
ON clinical.bed_assignments (bed_id) 
WHERE is_active = TRUE AND release_datetime IS NULL;

-- Diagnoses with PostgreSQL Partial Unique Index: only 1 principal diagnosis per encounter
CREATE TABLE clinical.diagnoses (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    encounter_id UUID NOT NULL REFERENCES clinical.encounters(id) ON DELETE RESTRICT,
    patient_id UUID NOT NULL REFERENCES identity.patients(id) ON DELETE RESTRICT,
    icd10_code VARCHAR(20) NOT NULL,
    diagnosis_name VARCHAR(255) NOT NULL,
    diagnosis_type clinical.dx_type NOT NULL,
    is_principal BOOLEAN DEFAULT FALSE,
    diagnosed_by VARCHAR(64) NOT NULL,
    diagnosed_at TIMESTAMPTZ NOT NULL,
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP
);

CREATE UNIQUE INDEX idx_dx_principal_unique 
ON clinical.diagnoses (encounter_id) 
WHERE is_principal = TRUE;

-- Orders
CREATE TABLE orders.orders (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    encounter_id UUID NOT NULL REFERENCES clinical.encounters(id) ON DELETE RESTRICT,
    patient_id UUID NOT NULL REFERENCES identity.patients(id) ON DELETE RESTRICT,
    order_category orders.order_category NOT NULL,
    idempotency_key VARCHAR(64) NOT NULL UNIQUE,
    order_datetime TIMESTAMPTZ NOT NULL,
    ordering_doctor_id VARCHAR(64) NOT NULL,
    order_status orders.order_status NOT NULL DEFAULT 'ACTIVE',
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP
);

-- Medication Orders
CREATE TABLE orders.medication_orders (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    order_id UUID NOT NULL REFERENCES orders.orders(id) ON DELETE CASCADE,
    encounter_id UUID NOT NULL REFERENCES clinical.encounters(id) ON DELETE RESTRICT,
    patient_id UUID NOT NULL REFERENCES identity.patients(id) ON DELETE RESTRICT,
    drug_id VARCHAR(64) NOT NULL,
    drug_name VARCHAR(255) NOT NULL,
    dose NUMERIC(10,3) NOT NULL,
    unit VARCHAR(50) NOT NULL,
    route VARCHAR(50) NOT NULL,
    frequency VARCHAR(50) NOT NULL,
    order_type VARCHAR(20) NOT NULL,
    start_datetime TIMESTAMPTZ NOT NULL,
    end_datetime TIMESTAMPTZ,
    idempotency_key VARCHAR(64) NOT NULL UNIQUE,
    verification_status VARCHAR(50) DEFAULT 'PENDING',
    verified_by VARCHAR(64),
    verified_at TIMESTAMPTZ,
    special_instructions TEXT,
    lock_version INT DEFAULT 0,
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP
);

-- eMAR Administrations
CREATE TABLE clinical.emar_administrations (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    med_order_id UUID NOT NULL REFERENCES orders.medication_orders(id) ON DELETE RESTRICT,
    encounter_id UUID NOT NULL REFERENCES clinical.encounters(id) ON DELETE RESTRICT,
    patient_id UUID NOT NULL REFERENCES identity.patients(id) ON DELETE RESTRICT,
    scheduled_datetime TIMESTAMPTZ NOT NULL,
    actual_admin_datetime TIMESTAMPTZ,
    admin_status VARCHAR(50) NOT NULL,
    administered_by VARCHAR(64),
    dose_given NUMERIC(10,3),
    unit VARCHAR(50),
    route VARCHAR(50),
    notes TEXT,
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT uq_emar_schedule UNIQUE (med_order_id, scheduled_datetime)
);

-- Audit Events using JSONB
CREATE TABLE audit.events (
    id BIGSERIAL PRIMARY KEY,
    event_uuid UUID NOT NULL UNIQUE DEFAULT uuid_generate_v4(),
    event_timestamp TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    actor_id VARCHAR(64) NOT NULL,
    actor_role VARCHAR(64),
    ip_address INET,
    action VARCHAR(64) NOT NULL,
    entity_type VARCHAR(64) NOT NULL,
    entity_id VARCHAR(64) NOT NULL,
    before_state JSONB,
    after_state JSONB,
    checksum VARCHAR(128) NOT NULL
);
