# MySQL 8.x Offline Validation Plan & Test Matrix

> **Project:** PDH IPD Paperless (Pluakdaeng Hospital)  
> **Database:** `pdhipdnext_db`  
> **Phase:** RC01 Offline Architecture Verification  
> **Status:** OFFLINE TESTS EVALUATED / LIVE DB TESTS MARKED AS NOT_RUN  

---

## 1. Validation Philosophy & Execution Boundary

Under the safety constraints of Phase RC01:
- Static analysis, schema consistency audits, syntax validations, and collation reviews are performed **offline**.
- All tests requiring an active database socket connection, table creation, query execution, or server ping are strictly marked as **`NOT_RUN`**.
- In strict adherence to clinical safety directives, **no database execution tests are claimed as passed without live execution evidence.**

---

## 2. Comprehensive Validation Matrix

| Test ID | Test Category | Target Component | Verification Scope | Status | Result / Observations |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **VAL-STATIC-01** | Model Mapping | `schema-proposed.prisma` vs `mysql-schema-proposed.sql` | 1-to-1 table name mapping across all 46 models | **PASSED (Offline)** | All 46 Prisma models map exactly to their respective SQL tables via `@@map("...")`. |
| **VAL-STATIC-02** | Primary Keys | All 46 Tables / Models | Explicit PK existence and data types | **PASSED (Offline)** | 44 models define `CHAR(36)` UUID PKs; `AuditEvent` defines `BigInt AUTO_INCREMENT`; `AuthUserRole` defines composite PK. |
| **VAL-STATIC-03** | Foreign Keys | All relational references | Explicit foreign keys and referential actions | **PASSED (Offline)** | All clinical relationships enforce `ON DELETE RESTRICT`. Cascading deletes limited to user-role junctions and orders. |
| **VAL-STATIC-04** | Identifier Collation | `hn`, `an`, `vn`, `icd10_code`, `drug_code` | `COLLATE utf8mb4_bin` assignment | **PASSED (Offline)** | All external hospital codes and keys enforce binary collation to preserve case-sensitivity and leading zeros. |
| **VAL-STATIC-05** | Key Length Safety | Unique & secondary indexes | Max InnoDB 3072-byte index prefix limit | **PASSED (Offline)** | Largest composite index (`source_system`, `source_table`, `source_key`, `id_type`) is $100+100+100+50 = 350$ chars $\approx 1400$ bytes $\le 3072$ bytes. |
| **VAL-STATIC-06** | Generated Columns | `active_bed_key`, `principal_dx_key`, `admin_dedup_key` | Emulation of PostgreSQL partial indexes | **PASSED (Offline)** | Stored generated column syntax and unique constraints properly defined in SQL DDL and mapped in Prisma. |
| **VAL-STATIC-07** | Concurrency Lock | `lock_version` | Optimistic locking on mutable clinical entities | **PASSED (Offline)** | Present on `pat_patients`, `enc_encounters`, `cln_clinical_notes`, `pha_medication_orders`, `dsc_discharge_summaries`. |
| **VAL-STATIC-08** | UTC Timestamp Policy | All `DATETIME(3)` columns | Default UTC timestamp and fractional seconds | **PASSED (Offline)** | Fractional precision `DATETIME(3)` standardized across all temporal fields. |
| **VAL-LIVE-01** | DDL Execution | `mysql-schema-proposed.sql` | Execution of proposed DDL on Server 240 MySQL engine | **NOT_RUN** | Live database execution disabled in Phase RC01. |
| **VAL-LIVE-02** | Prisma Migration | `prisma migrate dev` | Prisma migration generation against live shadow DB | **NOT_RUN** | Live database execution disabled in Phase RC01. |
| **VAL-LIVE-03** | Bed Collision Race | `adt_bed_assignments` | Concurrent 10-thread insert collision test on same bed | **NOT_RUN** | Live database execution disabled in Phase RC01. |
| **VAL-LIVE-04** | Principal Dx Race | `dx_diagnoses` | Concurrent insert of two principal diagnoses for one encounter | **NOT_RUN** | Live database execution disabled in Phase RC01. |
| **VAL-LIVE-05** | eMAR Dedup Race | `emar_administrations` | Concurrent double administration insert test | **NOT_RUN** | Live database execution disabled in Phase RC01. |
| **VAL-LIVE-06** | HIMPRO Read Query | `mysql2` connection to Server 254 | Read-only query execution against HIMPRO views | **NOT_RUN** | Server 254 connection forbidden in Phase RC01. |
| **VAL-LIVE-07** | Backup Restore Run | `pdhipdnext_restore_db` | Full dump and restore cycle verification | **NOT_RUN** | Live database execution disabled in Phase RC01. |

---

## 3. Summary of Offline Consistency Findings

1. **Model and Table Parity:**
   - SQL Table Count: **46**
   - Prisma Model Count: **46**
   - Discrepancies: **0**
2. **Clinical Safety Constraints:**
   - Active bed assignment uniqueness, principal diagnosis uniqueness, and eMAR deduplication are verified via stored generated column logic.
3. **Collation and Character Set:**
   - General collation `utf8mb4_0900_ai_ci` and identifier collation `utf8mb4_bin` eliminate silent truncation and case folding risks.
4. **Prerequisites for Live Testing (Next Phase):**
   - Staging MySQL 8.4 LTS instance provisioning on isolated development environment.
   - Execution of `VAL-LIVE-01` through `VAL-LIVE-07` in an automated CI/CD pipeline using synthetic fixtures.
