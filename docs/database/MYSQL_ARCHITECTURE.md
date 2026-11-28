# MySQL 8.x Architecture Standard — PDH IPD Paperless

> **Database Name:** `pdhipdnext_db`  
> **Preferred Version:** MySQL 8.4 LTS (Fallback: MySQL 8.0.36+)  
> **Storage Engine:** InnoDB  
> **Status:** APPROVED PROPOSAL (RC01)  

---

## 1. Engine Configuration & Runtime Parameters

The production database server on `192.168.111.240` must be provisioned according to the following MySQL 8.x enterprise standards:

### 1.1 Character Set and Collation Policy
- **Database Default Character Set:** `utf8mb4`
- **Default Collation:** `utf8mb4_0900_ai_ci`
  - Provides Unicode 9.0 compliance with accurate Thai language sorting and case-insensitive comparison for general narrative text, names, and notes.
- **Identifier Collation:** `utf8mb4_bin`
  - Explicitly assigned to all identifier columns: `hn`, `an`, `vn`, `national_id`, `drug_code`, `icd10_code`, `idempotency_key`, `checksum`, and foreign key code strings.
  - **Clinical Safety Justification:** Prevents unintended collisions between clinically distinct codes that differ only in casing, whitespace, or special punctuation. Ensures exact binary equality for leading zeros and alphanumeric identifiers.

### 1.2 Strict SQL Mode
The instance must operate under strict SQL mode. In `my.cnf`:
```ini
[mysqld]
sql_mode = "STRICT_TRANS_TABLES,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION,NO_ZERO_DATE,NO_ZERO_IN_DATE"
```
- **Safety Directive:** Prevents implicit truncation of strings, invalid dates (`0000-00-00`), or silent type coercions that could corrupt clinical records.

### 1.3 Timezone and Timestamp Storage Policy
- **Database Server Timezone:** Configured to `UTC` (+00:00).
- **Column Data Type:** `DATETIME(3)` with fractional millisecond precision.
- **Application Policy:** All timestamps written by Next.js/Prisma must be normalized to UTC prior to insertion.
- **Presentation Layer:** The Next.js UI formats all timestamps to `Asia/Bangkok` (+07:00) during rendering.
- **Avoidance of 32-bit TIMESTAMP:** `TIMESTAMP` columns in MySQL are constrained to the Year 2038 epoch problem (January 19, 2038). `DATETIME(3)` supports dates up to year 9999 with 1ms granularity, making it mandatory for all clinical records.

---

## 2. Storage Engine & Memory Sizing (Server 240)

- **Storage Engine:** **InnoDB** exclusively. `MyISAM` or `MEMORY` engines are strictly forbidden due to lack of crash recovery and ACID transactions.
- **ACID & Durability Settings:**
  ```ini
  innodb_flush_log_at_trx_commit = 1
  sync_binlog = 1
  innodb_file_per_table = 1
  innodb_autoinc_lock_mode = 2
  ```
- **Buffer Pool Allocation:**
  - Allocate 50% to 70% of available physical RAM on Server 240 to `innodb_buffer_pool_size` (subject to co-located Node.js and Valkey processes).
  - Example (if Server 240 has 32 GB RAM):
    ```ini
    innodb_buffer_pool_size = 16G
    innodb_buffer_pool_instances = 8
    innodb_log_file_size = 2G
    ```

---

## 3. Key and Indexing Architecture

### 3.1 Primary Keys
- **Canonical Entities:** `CHAR(36)` containing RFC 4122 v4 UUIDs generated at the application tier via `@default(uuid())`.
- **High-Throughput Append-Only Logs:** `BIGINT AUTO_INCREMENT` (e.g., `audit_events.event_id`) combined with an indexed `event_uuid CHAR(36)` to prevent InnoDB B-Tree page splits during massive audit logging.

### 3.2 Emulation of PostgreSQL Partial Unique Indexes
MySQL 8.x lacks native partial indexes (`CREATE UNIQUE INDEX ... WHERE condition`). To enforce clinical uniqueness on conditional subsets:
- **STORED Generated Columns:** Compute a deterministic key that resolves to the entity ID when the active condition is met, and `NULL` otherwise.
- **Unique Constraint on Generated Column:** MySQL InnoDB permits multiple `NULL` values in a unique index (per SQL-92 standards).
- **Examples:**
  1. `adt_bed_assignments.active_bed_key`: Returns `bed_id` if `is_active = TRUE AND release_datetime IS NULL`, else `NULL`.
  2. `dx_diagnoses.principal_dx_key`: Returns `encounter_id` if `is_principal = TRUE`, else `NULL`.
  3. `emar_administrations.admin_dedup_key`: Deduplicates medication order and scheduled time slot.

### 3.3 Foreign Keys and Referential Integrity
- All cross-table clinical references define explicit foreign keys.
- **Referential Action:** `ON DELETE RESTRICT` for all clinical encounters, patients, orders, notes, and master codes. Cascading deletes (`ON DELETE CASCADE`) are restricted strictly to user-role junctions and order child items during draft states.
