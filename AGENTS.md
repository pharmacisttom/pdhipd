# AGENTS.md — PDH IPD Paperless Guidelines for AI Agents

> **Project:** PDH IPD Paperless (Pluakdaeng Hospital)  
> **Repository:** `pharmacisttom/pdhipd`  
> **Revision:** RC01 (PostgreSQL to MySQL 8.x Architecture Revision)  
> **Application Server:** `192.168.111.240`  
> **HIS Server:** `192.168.111.254` (HIMPRO Database)  
> **Development Team:** 4 Developers  

---

## 1. Prime Directives & Safety Restrictions

All AI agents interacting with this repository and codebase must strictly adhere to the following clinical and infrastructure safety directives:

1. **Phase Boundary — Offline Proposal Only:**
   - This phase is strictly offline architecture revision and database proposal.
   - **DO NOT** execute proposed DDL or migrations against any database.
   - **DO NOT** attempt to connect to Server 254 (HIMPRO) or execute queries on it.
   - **DO NOT** modify any existing databases or services on Server 240.
   - **DO NOT** install, uninstall, or restart database engines or OS services.
   - **DO NOT** trigger automated deployment pipelines.
   - Keep `HIMPRO_WRITE_ENABLED=false` at all times. HIS write-back is strictly forbidden in this phase.

2. **Information Security & Privacy Guardrails:**
   - **DO NOT** commit real patient identifiable data (HN, Citizen ID, Names, Addresses, Medical Histories). All test data must be synthetic.
   - **DO NOT** commit plaintext credentials, database passwords, API tokens, or SSH keys.
   - The remote GitHub repository is currently **PUBLIC**. Never push hospital internal metadata, network topologies, or private configurations to public branches.

3. **Approved Stack Enforcement:**
   - **Database:** MySQL 8.x (Preferred: MySQL 8.4 LTS), Engine: InnoDB, Collation: `utf8mb4_0900_ai_ci` (general) / `utf8mb4_bin` (identifiers).
   - **Application:** Next.js (App Router), React, TypeScript, Tailwind CSS, shadcn/ui.
   - **Data Access:** Prisma ORM for `pdhipdnext_db`; separate `mysql2` connection pool for read-only HIMPRO integration.
   - **Queue/Worker:** BullMQ with Valkey.
   - **Runtime & Proxy:** Node.js LTS, Nginx.
   - **Forbidden Backend Components:** Do NOT introduce NestJS or Python as mandatory backend runtimes.

---

## 2. Clinical Safety & Data Architecture Rules

1. **Canonical Patient and Encounter UUIDs:**
   - Maintain a single canonical `patient_id CHAR(36)` and `encounter_id CHAR(36)`.
   - Never assume HN, AN, or Citizen ID are globally unique across systems or time.
   - Never assume Person and Patient are 1:1.
   - Preserve all composite external identifiers with source provenance (`source_system`, `source_database`, `source_table`, `source_key`, `evidence_date`, `verification_status`).

2. **Hard Clinical Safety Safeguards:**
   - **Active Bed Uniqueness:** Prevent multiple active encounters in the same bed using MySQL stored generated columns (`active_bed_key`) and unique indexes.
   - **Principal Diagnosis Uniqueness:** Enforce exactly one principal diagnosis per encounter using stored generated columns (`principal_dx_key`) and unique indexes.
   - **Order Idempotency:** All medication and clinical orders must enforce unique `idempotency_key` headers.
   - **eMAR Deduplication:** Enforce deduplication keys on medication administrations to prevent double-dosing.
   - **Signed Document Immutability:** Clinical notes once signed (`is_signed = true`) must never be mutated; amendments must be recorded in `cln_document_versions`.
   - **Optimistic Concurrency:** All clinical records subject to multi-user edits must include `lock_version INT DEFAULT 0`.

---

## 3. Workflow & Git Operations

- All revisions must occur on dedicated feature branches (e.g., `feature/mysql8-architecture-rc01`).
- Never force-push (`git push --force`) to any branch.
- Inspect staged files thoroughly prior to commit.
- Open pull requests as **Draft** for human review and sign-off.
