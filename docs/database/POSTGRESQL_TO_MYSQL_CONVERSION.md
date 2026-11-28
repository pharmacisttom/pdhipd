# PostgreSQL to MySQL 8.x Architecture Conversion Guide

> **Document Version:** RC01  
> **Status:** APPROVED PROPOSAL  
> **Target Database:** `pdhipdnext_db`  
> **Scope:** Detailed conversion analysis of all PostgreSQL-specific constructs to MySQL 8.x  

---

## Comprehensive Feature Conversion Matrix

This document provides the authoritative conversion specifications for transitioning the PDH IPD Paperless database from PostgreSQL to MySQL 8.x. Every feature is evaluated under six mandatory architectural criteria:
1. Original implementation
2. MySQL equivalent
3. Compatibility limitations
4. Clinical safety implications
5. Required application controls
6. Required acceptance tests

---

### 1. UUID (Native 128-bit vs. String / Binary)

1. **Original Implementation:** PostgreSQL native `UUID` data type (16 bytes compact storage) generated via `uuid-ossp` or `gen_random_uuid()`.
2. **MySQL Equivalent:** `CHAR(36)` with `@default(uuid())` in Prisma and `(UUID())` in raw MySQL 8.0+. (Optionally `BINARY(16)` with `BIN_TO_UUID()` / `UUID_TO_BIN()` for extreme scale, but `CHAR(36)` is chosen for direct Prisma ORM and REST API compatibility).
3. **Compatibility Limitations:** `CHAR(36)` occupies 36 bytes (plus utf8mb4 overhead if not ASCII-defined, hence `CHAR(36)` uses 36 bytes), leading to larger secondary index footprints compared to PostgreSQL 16-byte UUIDs.
4. **Clinical Safety Implications:** Low risk of collision (RFC 4122 v4 provides 122 bits of entropy). Primary keys are globally unique across shards and hospital systems.
5. **Required Application Controls:** Next.js and Prisma generate standard lowercase UUID strings. Enforce regex validation `^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$` at API ingress.
6. **Required Acceptance Tests:** Verify insertion and retrieval of 1,000,000 UUIDs without collation corruption, case mismatch, or string truncation.

---

### 2. JSONB vs. MySQL JSON

1. **Original Implementation:** PostgreSQL `JSONB` supporting binary decompressed storage and GIN indexing for arbitrary nested queries.
2. **MySQL Equivalent:** MySQL `JSON` data type. For searchable nested attributes, utilize **Generated Columns** (virtual or stored) backed by secondary B-Tree indexes.
3. **Compatibility Limitations:** MySQL does not support GIN indexing directly on JSON documents. Full-text search or multi-valued indexes (`MEMBER OF()`) must be used for array contents.
4. **Clinical Safety Implications:** Vital signs, nursing template answers, and audit payloads stored in JSON must maintain structural schema validation at the application tier.
5. **Required Application Controls:** Zod schema validation in TypeScript before writing to any JSON column (`nur_assessments.assessment_data`, `audit_events.before_state`).
6. **Required Acceptance Tests:** Benchmark query performance of extracting specific JSON keys via `->` and `->>` operators; confirm indexed generated columns produce an `INDEX` scan in `EXPLAIN`.

---

### 3. TIMESTAMPTZ vs. DATETIME(3) with UTC Policy

1. **Original Implementation:** PostgreSQL `TIMESTAMPTZ` storing UTC internally and converting to client connection timezones dynamically.
2. **MySQL Equivalent:** MySQL `DATETIME(3)` with strict application-enforced UTC storage policy. Presentation layer converts to `Asia/Bangkok` (+07:00).
3. **Compatibility Limitations:** MySQL `DATETIME` has no timezone awareness. MySQL `TIMESTAMP` is timezone-aware but limited to 1970–2038 (Year 2038 problem).
4. **Clinical Safety Implications:** A timestamp mismatch between medication administration time and observation time could lead to erroneous clinical decisions or legal disputes.
5. **Required Application Controls:** Prisma client middleware or Next.js server actions intercept all date inputs and run `.toISOString()` / UTC normalization before writing to MySQL.
6. **Required Acceptance Tests:** Verify round-trip conversion: store a Thai Buddhist Era date/time in Next.js, verify stored UTC in MySQL `DATETIME(3)`, and verify reconstructed `Asia/Bangkok` display time.

---

### 4. PostgreSQL Enums vs. MySQL ENUM or Lookup Tables

1. **Original Implementation:** PostgreSQL `CREATE TYPE name AS ENUM (...)` schema-level types.
2. **MySQL Equivalent:** For small, fixed states (e.g., `is_active`, `gender`), use MySQL `VARCHAR` with Prisma string unions or MySQL native `ENUM`. For domain codes (ward types, bed types), use dedicated master tables (`mst_*`).
3. **Compatibility Limitations:** Altering a MySQL `ENUM` definition requires table metadata lock and potential table rebuild in pre-8.0.29 versions.
4. **Clinical Safety Implications:** Adding a new clinical status or discharge type must not lock large inpatient tables during active hospital shifts.
5. **Required Application Controls:** Use `VARCHAR(50)` constrained by Prisma TypeScript enums, eliminating database-level DDL locks for enum expansions.
6. **Required Acceptance Tests:** Verify TypeScript enum rejects invalid clinical states prior to database query emission.

---

### 5. Native Arrays vs. Relational Child Tables / JSON

1. **Original Implementation:** PostgreSQL `TEXT[]`, `INT[]` native column arrays with array operators (`&&`, `@>`).
2. **MySQL Equivalent:** Normalized 1-to-N relation child tables, or MySQL `JSON` arrays accessed via `JSON_CONTAINS()` or multi-valued indexes (`CREATE INDEX idx ON tbl ((CAST(json_col AS CHAR(50) ARRAY)))`).
3. **Compatibility Limitations:** Complex joins required for relational tables; multi-valued indexes have syntax and type restrictions in MySQL.
4. **Clinical Safety Implications:** Relational normalization prevents orphan array entries and guarantees foreign key referential integrity on codes.
5. **Required Application Controls:** Enforce relational foreign keys for all critical lists (e.g., patient allergies normalized in `pat_allergies` rather than a string array).
6. **Required Acceptance Tests:** Test referential action `ON DELETE RESTRICT` when attempting to delete a drug linked to an active allergy entry.

---

### 6. BYTEA vs. MySQL BLOB

1. **Original Implementation:** PostgreSQL `BYTEA` for digital signatures, document digests, and binary blobs.
2. **MySQL Equivalent:** `VARBINARY(N)`, `MEDIUMBLOB` (up to 16MB), or `LONGBLOB` (up to 4GB). Document signatures stored as hex strings in `VARCHAR(128)` with `utf8mb4_bin`.
3. **Compatibility Limitations:** Max packet size (`max_allowed_packet`) limits MySQL blob transfer size.
4. **Clinical Safety Implications:** Clinical notes and signed orders store cryptographic SHA-256 digests in `VARCHAR(128) COLLATE utf8mb4_bin`. Large PDF chart exports are offloaded to object storage, storing only the hash and URL in the database.
5. **Required Application Controls:** Cryptographic signing utility in Node.js computes SHA-256 digest before writing `signature_digest`.
6. **Required Acceptance Tests:** Confirm signature digest byte-level matching and immutability verification test.

---

### 7. SERIAL / BIGSERIAL vs. MySQL AUTO_INCREMENT

1. **Original Implementation:** PostgreSQL `BIGSERIAL` creating an implicit sequence.
2. **MySQL Equivalent:** `BIGINT NOT NULL AUTO_INCREMENT PRIMARY KEY`.
3. **Compatibility Limitations:** Only one `AUTO_INCREMENT` column permitted per table and it must be indexed.
4. **Clinical Safety Implications:** `AUTO_INCREMENT` is utilized solely on append-only logs (`audit_events`). Core clinical entities use `CHAR(36)` UUIDs to prevent sequential ID guessing and multi-site ID clashes.
5. **Required Application Controls:** Ensure `innodb_autoinc_lock_mode = 2` (interleaved) for high-concurrency inserts.
6. **Required Acceptance Tests:** Verify high-concurrency multi-threaded insert stress test does not cause duplicate key exceptions or deadlocks on `audit_events`.

---

### 8. PostgreSQL Sequences vs. MySQL UUID / Auto-Increment

1. **Original Implementation:** Independent PostgreSQL `CREATE SEQUENCE` used for generating unique numbers across multiple tables.
2. **MySQL Equivalent:** Application-level UUID generation or centralized atomic counter tables via `sys_configs` / Valkey atomic increments.
3. **Compatibility Limitations:** MySQL has no standalone sequence objects (unlike MariaDB/PostgreSQL).
4. **Clinical Safety Implications:** Hospital operational numbers (AN, Order ID) must never duplicate or gap inappropriately.
5. **Required Application Controls:** AN numbers are generated by HIMPRO and ingested as immutable strings. Paperless internal order numbers use UUIDs with unique idempotency keys.
6. **Required Acceptance Tests:** Concurrency test generating 10,000 simultaneous order IDs with zero duplicates.

---

### 9. Multiple Schemas vs. Domain-Prefixed Tables

1. **Original Implementation:** PostgreSQL schemas: `identity.*`, `clinical.*`, `orders.*`, `audit.*`.
2. **MySQL Equivalent:** Domain-prefixed table names in a single database (`pdhipdnext_db`): `pat_*`, `enc_*`, `cln_*`, `ord_*`, `pha_*`, `audit_*`.
3. **Compatibility Limitations:** Cross-domain namespace isolation relies on naming conventions rather than database-level schema permissions.
4. **Clinical Safety Implications:** Clean organization allows clear categorization in SQL queries, DB management tools, and Prisma models.
5. **Required Application Controls:** Enforce prefix validation in linting and migration pipelines.
6. **Required Acceptance Tests:** Verify that every table in `pdhipdnext_db` conforms to the approved prefix catalog.

---

### 10. Partial Indexes vs. Generated Columns + Unique Index

1. **Original Implementation:** PostgreSQL `CREATE UNIQUE INDEX ... WHERE is_active = TRUE AND release_datetime IS NULL`.
2. **MySQL Equivalent:** `active_bed_key VARCHAR(64) GENERATED ALWAYS AS (CASE WHEN is_active = TRUE AND release_datetime IS NULL THEN bed_id ELSE NULL END) STORED`, with `UNIQUE KEY uq_active_bed (active_bed_key)`.
3. **Compatibility Limitations:** MySQL generated column requires table definition; cannot be added purely as a detached index.
4. **Clinical Safety Implications:** Critical for bed safety and principal diagnosis uniqueness. Ensures database engine rejects race-condition collisions.
5. **Required Application Controls:** Application sets `is_active = FALSE` and `release_datetime = CURRENT_TIMESTAMP(3)` in a single transaction when discharging/transferring.
6. **Required Acceptance Tests:** Concurrently attempt to assign two encounters to Bed 101. Verify one succeeds and the second fails with MySQL Error 1062 (Duplicate entry).

---

### 11. Expression Indexes vs. Functional Indexes / Generated Columns

1. **Original Implementation:** PostgreSQL `CREATE INDEX ON pat_patients (LOWER(first_name))`.
2. **MySQL Equivalent:** MySQL 8.0+ functional index: `CREATE INDEX idx_lower_name ON pat_patients ((LOWER(first_name)))` or stored generated columns.
3. **Compatibility Limitations:** Functional indexes require expressions to be deterministic and enclosed in double parentheses.
4. **Clinical Safety Implications:** Search by patient name in outpatient/inpatient triage must return instant results regardless of casing.
5. **Required Application Controls:** Standard collation `utf8mb4_0900_ai_ci` inherently handles accent and case-insensitive searches for standard queries.
6. **Required Acceptance Tests:** Verify `EXPLAIN SELECT ... WHERE LOWER(first_name) = 'somchai'` utilizes the functional index.

---

### 12. Exclusion Constraints vs. Locking & Application Boundaries

1. **Original Implementation:** PostgreSQL `EXCLUDE USING gist (bed_id WITH =, time_range WITH &&)`.
2. **MySQL Equivalent:** Explicit transaction isolation (`REPEATABLE READ`), `SELECT ... FOR UPDATE` row-level locks, and stored generated keys for active time slices.
3. **Compatibility Limitations:** MySQL lacks native spatio-temporal interval exclusion.
4. **Clinical Safety Implications:** Overlapping bed stays or overlapping doctor on-call shifts must be prevented.
5. **Required Application Controls:** Bed allocation transactions execute `SELECT * FROM adt_bed_assignments WHERE bed_id = ? AND is_active = TRUE FOR UPDATE` prior to creating an assignment.
6. **Required Acceptance Tests:** Parallel worker simulation attempting overlapping bed assignments; verify that lock wait and validation logic prevent any overlap.

---

### 13. Row-Level Security (RLS) vs. Application RBAC & Scoped Views

1. **Original Implementation:** PostgreSQL `ALTER TABLE ... ENABLE ROW LEVEL SECURITY; CREATE POLICY ...`.
2. **MySQL Equivalent:** Application-level tenancy and authorization middleware in Next.js / Prisma, combined with database views filtering by session parameters if required.
3. **Compatibility Limitations:** MySQL has no native declarative RLS engine.
4. **Clinical Safety Implications:** Nurses in Ward A must not inadvertently modify patient records assigned to Ward B unless authorized.
5. **Required Application Controls:** Next.js Server Actions automatically inject authenticated `user_id` and verified ward context into every Prisma `where` clause.
6. **Required Acceptance Tests:** Unit test verifying an unauthorized nurse context is rejected when querying clinical notes outside their ward scope.

---

### 14. Materialized Views vs. Asynchronous Summary Tables (BullMQ)

1. **Original Implementation:** PostgreSQL `CREATE MATERIALIZED VIEW ... REFRESH MATERIALIZED VIEW CONCURRENTLY`.
2. **MySQL Equivalent:** Dedicated summary reporting tables (e.g., `mr_medical_records`, `drg_calculations`) refreshed asynchronously via BullMQ scheduled workers.
3. **Compatibility Limitations:** Manual maintenance of summary tables required instead of a single SQL refresh statement.
4. **Clinical Safety Implications:** Prevents expensive reporting queries from blocking active clinical write transactions on `cln_clinical_notes` or `ord_orders`.
5. **Required Application Controls:** BullMQ worker job runs every 5 minutes or on encounter discharge events to calculate DRG and audit summary metrics.
6. **Required Acceptance Tests:** Verify that refreshing summary tables does not place read or write locks on active inpatient encounter tables.

---

### 15. PostgreSQL Triggers/Functions vs. MySQL Stored Routines & App Services

1. **Original Implementation:** PostgreSQL PL/pgSQL triggers (`BEFORE UPDATE ... SET updated_at = NOW()`).
2. **MySQL Equivalent:** MySQL native `ON UPDATE CURRENT_TIMESTAMP(3)` for timestamp columns; all complex business logic, validation, and audit trail generation are implemented in TypeScript application services.
3. **Compatibility Limitations:** MySQL triggers have limited debugging and error handling capabilities; triggers cannot make external network calls.
4. **Clinical Safety Implications:** Centralizing clinical logic in TypeScript ensures testability with Vitest and Playwright, full auditability, and clear version control.
5. **Required Application Controls:** Enforce `@updatedAt` in Prisma and use application transaction helpers for multi-table clinical commits.
6. **Required Acceptance Tests:** Verify `updated_at` timestamps update accurately upon every record modification.
