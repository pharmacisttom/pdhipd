# ADR-001: Selection of MySQL 8.x as Primary Application Database Engine

> **Document ID:** ADR-001  
> **Status:** APPROVED (Project Owner Decision)  
> **Date:** Approved Architecture Decision (Phase RC01)  
> **Author:** Principal Software Architect & Senior MySQL DBA  
> **Scope:** PDH IPD Paperless (`pdhipdnext_db`)  

---

## 1. Context and Problem Statement

In the initial design exploration for the PDH IPD Paperless system at Pluakdaeng Hospital, PostgreSQL was initially proposed as the relational backend for the application database. PostgreSQL provided advanced features including native partial indexes, transactional DDL, JSONB indexing, exclusion constraints, multiple database schemas, and native UUID data types.

However, the hospital's primary infrastructure environment consists of:
- **Server 240 (`192.168.111.240`):** Core application server hosting web applications, database instances, and background workers.
- **Server 254 (`192.168.111.254`):** Existing HIMPRO HIS database server (MySQL / MariaDB variant).
- **Hospital Operations & Maintenance Team:** The in-house IT team and database administrators have long-standing operational experience, monitoring scripts, replication workflows, and backup procedures optimized for MySQL environments.

Running both PostgreSQL and MySQL concurrently on Server 240 introduces unnecessary operational overhead, split DBA tooling, conflicting memory allocations (InnoDB buffer pool vs. PostgreSQL shared buffers), and divergent backup/restore pipelines.

The project owner formally approved transitioning the primary database engine from PostgreSQL to **MySQL 8.x** (with **MySQL 8.4 LTS** as the preferred version, subject to Server 240 infrastructure compatibility).

---

## 2. Decision

1. **Adopt MySQL 8.x as the Single Database Engine for `pdhipdnext_db`:**
   - Preferred version: **MySQL 8.4 LTS** (Long Term Support). If existing services on Server 240 mandate MySQL 8.0, 8.0.36+ will serve as the fallback baseline.
   - Storage Engine: **InnoDB** exclusively.
   - Character Set: **`utf8mb4`** with default collation **`utf8mb4_0900_ai_ci`** for general text, and **`utf8mb4_bin`** for case-sensitive identifiers (HN, AN, drug codes, idempotency keys, hashes).
   - Strict SQL Mode: `STRICT_TRANS_TABLES,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION`.

2. **Decoupled Data Architecture:**
   - **Paperless Database:** `pdhipdnext_db` managed strictly by Prisma ORM.
   - **HIMPRO Integration:** Read-only queries executed via a separate `mysql2` connection pool directly to Server 254 (`HIMPRO_WRITE_ENABLED=false`).
   - Prisma will **NEVER** manage or execute migrations against Server 254.

3. **Supersede PostgreSQL Proposal:**
   - Archive all previous PostgreSQL DDL proposals and Prisma configurations under `database/archive/postgresql/`.

---

## 3. Consequences & Mitigation Matrix

| PostgreSQL Feature | MySQL 8.x Reality / Challenge | Architectural Mitigation & Safety Control |
| :--- | :--- | :--- |
| **Partial Indexes** (`WHERE is_active = TRUE`) | MySQL does not support `CREATE INDEX ... WHERE` clauses. | Emulated using **STORED Generated Columns** that return NULL when inactive, combined with a `UNIQUE` index. (MySQL InnoDB indexes allow multiple NULLs in unique constraints). |
| **JSONB Binary Indexing** | MySQL `JSON` data type is stored in an internal binary format but lacks direct GIN indexing. | Specific searchable attributes are extracted into **Generated Columns** (virtual or stored) with secondary indexes, or normalized into relational tables. |
| **Exclusion Constraints** (`tsrange` overlap) | MySQL lacks GiST/SP-GiST exclusion constraints for time ranges. | Enforced via explicit transaction boundaries, `SELECT ... FOR UPDATE` row locks, and application-level overlap validators in BullMQ background queues. |
| **TIMESTAMPTZ** | MySQL `DATETIME` does not store timezones. `TIMESTAMP` has a 2038 limitation and auto-converts to session timezones. | Standardize on **`DATETIME(3)` stored strictly in UTC**. The application layer enforces UTC normalization upon ingestion and converts to `Asia/Bangkok` (+07:00) during presentation. |
| **Multiple Schemas** (`clinical.`, `identity.`) | In MySQL, `SCHEMA` is synonymous with `DATABASE`. | Use **domain-prefixed tables** (e.g., `pat_patients`, `cln_clinical_notes`, `enc_encounters`) within a single database (`pdhipdnext_db`). |
| **Native UUID Type** | MySQL does not have a native 128-bit `UUID` type. | Standardize on **`CHAR(36)`** for UUID representation. Optimizations to `BINARY(16)` can be evaluated in future phases if index size benchmarks demand it. |
| **Row Level Security (RLS)** | MySQL does not provide native RLS policies like PostgreSQL. | Implemented via Prisma middleware / application-level tenancy and authorization filters (`AuthUser` / `AuthRole`). |

---

## 4. Clinical Safety Implications

1. **Active Bed Safety:** The PostgreSQL partial index on active bed assignments is strictly replaced by a stored generated column `active_bed_key` with a `UNIQUE` index. This guarantees at the database engine level that two patients cannot be simultaneously assigned to the same bed.
2. **Principal Diagnosis Safeguard:** The single principal diagnosis constraint is enforced via `principal_dx_key` stored generated column with a `UNIQUE` index.
3. **Optimistic Locking:** Every clinical entity subject to concurrent edits (`pat_patients`, `enc_encounters`, `cln_clinical_notes`, `pha_medication_orders`) includes a `lock_version INT NOT NULL DEFAULT 0` column to prevent lost updates.

---

## 5. Compliance and Sign-off

- **Architecture Status:** DRAFT / PROPOSED (RC01)
- **Approved by:** Project Owner
- **Next Step:** Infrastructure assessment of Server 240 to confirm MySQL 8.4 LTS compatibility before scheduling staging environment provisioning.
