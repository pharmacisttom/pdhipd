# SQL and Prisma Consistency Review — PDH IPD Paperless

> **Review Date:** Phase RC01  
> **Target Schema:** `database/proposals/mysql-schema-proposed.sql`  
> **Target Prisma Model:** `database/proposals/schema-proposed.prisma`  
> **Manifest:** `database/proposals/proposal_model_manifest.json`  
> **Reviewers:** Principal Software Architect, Senior MySQL DBA, and Prisma Engineer  

---

## 1. Executive Summary & Model Count

An offline cross-layer consistency verification was conducted between the proposed MySQL DDL (`mysql-schema-proposed.sql`) and the proposed Prisma Schema (`schema-proposed.prisma`):
- **Actual Proposed SQL Tables:** **46 Tables**
- **Actual Proposed Prisma Models:** **46 Models**
- **Domain Coverage:** All 29 domain prefixes specified in the architecture standard (`auth_`, `mst_`, `pat_`, `enc_`, `adt_`, `cln_`, `dx_`, `ord_`, `nur_`, `pha_`, `medrec_`, `adr_`, `emar_`, `bcma_`, `lab_`, `rad_`, `or_`, `anes_`, `bb_`, `nut_`, `ic_`, `dsc_`, `mr_`, `drg_`, `claim_`, `qa_`, `int_`, `audit_`, `sys_`).
- **Consistency Status:** **100% Structural Consistency Achieved**.

---

## 2. Detailed Verification Matrix

### 2.1 Model-to-Table Name Mapping
Every Prisma model explicitly maps to its corresponding SQL table via `@@map("table_name")`:
- `SysConfig` ➔ `@@map("sys_configs")`
- `AuthUser` ➔ `@@map("auth_users")`
- `PatPatient` ➔ `@@map("pat_patients")`
- `EncEncounter` ➔ `@@map("enc_encounters")`
- `AdtBedAssignment` ➔ `@@map("adt_bed_assignments")`
- `ClnClinicalNote` ➔ `@@map("cln_clinical_notes")`
- `DxDiagnosis` ➔ `@@map("dx_diagnoses")`
- `PhaMedicationOrder` ➔ `@@map("pha_medication_orders")`
- `EmarAdministration` ➔ `@@map("emar_administrations")`
- `AuditEvent` ➔ `@@map("audit_events")`

### 2.2 Primary Keys & Data Types
- **UUID Keys:** All clinical entities define `@id @default(uuid()) @db.Char(36)` in Prisma, matching `CHAR(36) NOT NULL PRIMARY KEY` in SQL DDL.
- **Log Keys:** `AuditEvent` defines `BigInt @id @default(autoincrement()) @map("event_id")`, matching `BIGINT AUTO_INCREMENT PRIMARY KEY` in SQL DDL.
- **Composite Keys:** `AuthUserRole` defines `@@id([userId, roleId])`, matching `PRIMARY KEY (user_id, role_id)` in SQL DDL.

### 2.3 Foreign Keys & Referential Actions
- All relational constraints enforce `onDelete: Restrict` across all clinical encounters, patients, and master data in both Prisma and MySQL DDL.
- Cascading deletes (`onDelete: Cascade`) are restricted to `AuthUserRole`, `AuthSession`, and `OrdOrder` ➔ `PhaMedicationOrder` during draft order lifecycles.
- Nullable relationships (e.g. `QaIncident` without an encounter or patient) enforce `onDelete: SetNull`.

### 2.4 Generated Columns & Partial Unique Index Emulation
MySQL lacks PostgreSQL partial indexes (`WHERE is_active = TRUE`). The SQL DDL employs **STORED Generated Columns** combined with unique constraints.
- In Prisma, these columns are declared as nullable fields mapped to the generated column name with `@@unique` constraints:
  1. **Active Bed Assignment:**
     - SQL: `active_bed_key VARCHAR(64) GENERATED ALWAYS AS (CASE WHEN is_active = TRUE AND release_datetime IS NULL THEN bed_id ELSE NULL END) STORED, UNIQUE KEY uq_adt_active_bed (active_bed_key)`
     - Prisma: `activeBedKey String? @unique(map: "uq_adt_active_bed") @map("active_bed_key") @db.VarChar(64)`
  2. **Principal Diagnosis:**
     - SQL: `principal_dx_key VARCHAR(64) GENERATED ALWAYS AS (CASE WHEN is_principal = TRUE THEN encounter_id ELSE NULL END) STORED, UNIQUE KEY uq_dx_principal (principal_dx_key)`
     - Prisma: `principalDxKey String? @unique(map: "uq_dx_principal") @map("principal_dx_key") @db.VarChar(64)`
  3. **eMAR Administration Deduplication:**
     - SQL: `admin_dedup_key VARCHAR(128) GENERATED ALWAYS AS (CONCAT(med_order_id, '_', DATE_FORMAT(scheduled_datetime, '%Y%m%d%H%i'))) STORED, UNIQUE KEY uq_emar_dedup (admin_dedup_key)`
     - Prisma: `adminDedupKey String? @unique(map: "uq_emar_dedup") @map("admin_dedup_key") @db.VarChar(128)`

### 2.5 Index Key Lengths and Collation Safety
- MySQL InnoDB enforces a maximum index prefix length of 3072 bytes (in `DYNAMIC` or `COMPACT` row formats).
- All indexed strings (`VARCHAR(20)`, `VARCHAR(50)`, `VARCHAR(100)`) with `utf8mb4` (max 4 bytes/char) occupy at most $100 \times 4 = 400$ bytes, well within the 3072-byte limit.
- Identifiers subject to unique constraints enforce `utf8mb4_bin` collation in SQL DDL to guarantee exact case sensitivity and preserve leading zeros.

---

## 3. SQL-Only Constraints & Application-Level Controls

Certain low-level SQL constructs are defined directly in the proposed SQL DDL and managed via Prisma's `$executeRaw` or migration hooks:
1. `STORED GENERATED ALWAYS AS (...)`: Handled directly by InnoDB during row insertion/updates. Prisma reads the value automatically.
2. `DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3)`: Handled natively by MySQL engine, mirrored in Prisma via `@default(now()) @updatedAt`.
3. Checksum verification triggers: Audited and calculated at the application service tier before insert.

---

## 4. Offline Verification Conclusion

The proposed MySQL SQL DDL and Prisma Schema are completely synchronized in data types, nullability, key definitions, and relational integrity. No orphan relations or unmapped columns exist.
