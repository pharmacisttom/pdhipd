# PDH IPD Paperless — Pluakdaeng Hospital

[![Architecture Status](https://img.shields.io/badge/Architecture-Draft_RC01-orange.svg)]()
[![Database Engine](https://img.shields.io/badge/Database-MySQL_8.x_(8.4_LTS)-blue.svg)]()
[![Prisma Provider](https://img.shields.io/badge/Prisma-mysql-informational.svg)]()
[![HIMPRO Integration](https://img.shields.io/badge/HIMPRO_Write--Back-DISABLED-red.svg)]()

## 1. Project Overview

The **PDH IPD Paperless** project is a modern, high-reliability clinical information system designed for **Pluakdaeng Hospital (PDH)**. The system transitions inpatient care processes—including nursing assessments, physician documentation, medication reconciliation, computerized provider order entry (CPOE), electronic medication administration records (eMAR/BCMA), and clinical discharge summaries—from paper charts to an integrated electronic paperless workflow.

### Architecture Revision RC01: PostgreSQL to MySQL 8.x

Under the approved architecture decision by the project owner:
- **Database Engine:** Replaced PostgreSQL with **MySQL 8.x** (preferred: **MySQL 8.4 LTS**).
- **Production Database Name:** `pdhipdnext_db`.
- **Prisma Provider:** Updated from `postgresql` to `mysql`.
- **HIMPRO HIS Integration:** Maintained via an isolated, read-only `mysql2` connection pool to Server `192.168.111.254` (`HIMPRO_WRITE_ENABLED=false`).
- **Application Server:** `192.168.111.240`.

---

## 2. Approved Technology Stack

- **Frontend & App Framework:** Next.js (App Router), React, TypeScript
- **Component & Styling:** Tailwind CSS, shadcn/ui, Lucide Icons, Simple Icons, SweetAlert2, Impeccable
- **ORM & Data Layer:** Prisma ORM (`provider = "mysql"` for Paperless DB), `mysql2` (read-only for HIMPRO)
- **Background Jobs & Cache:** BullMQ, Valkey
- **Testing & Quality Assurance:** Vitest, Playwright
- **Package Manager & Runtimes:** pnpm, Node.js LTS, Nginx
- **Mandatory Constraint:** No NestJS or Python mandatory backend components.

---

## 3. Directory Structure

```text
├── AGENTS.md                          # AI agent guidelines and safety directives
├── README.md                          # Repository documentation and project overview
├── database/
│   ├── archive/postgresql/            # Superseded historical PostgreSQL design baseline
│   │   ├── README.md
│   │   ├── postgresql-schema-archived.sql
│   │   └── schema-archived.prisma
│   └── proposals/                     # Proposed MySQL 8.x database artifacts (RC01)
│       ├── mysql-schema-proposed.sql
│       ├── schema-proposed.prisma
│       └── proposal_model_manifest.json
└── docs/
    ├── architecture/                  # Core architectural blueprints & technology stack
    │   ├── DATA_OWNERSHIP.md
    │   ├── SYSTEM_ARCHITECTURE.md
    │   └── TECHNOLOGY_STACK.md
    ├── database/                      # MySQL standards, security, conversion & clinical constraints
    │   ├── BACKUP_RESTORE_POLICY.md
    │   ├── CLINICAL_CONSTRAINTS.md
    │   ├── DATABASE_ENVIRONMENTS.md
    │   ├── DATABASE_SECURITY.md
    │   ├── MYSQL_ARCHITECTURE.md
    │   ├── MYSQL_DATA_DICTIONARY.md
    │   ├── POSTGRESQL_TO_MYSQL_CONVERSION.md
    │   ├── SQL_PRISMA_CONSISTENCY_REVIEW.md
    │   └── TABLE_NAMING_STANDARD.md
    ├── database-mapping/              # HIMPRO to Paperless source-to-target mapping
    │   └── SOURCE_TO_TARGET_MAPPING.csv
    ├── decisions/                     # Architecture Decision Records (ADRs)
    │   └── ADR-001-DATABASE_ENGINE.md
    ├── infrastructure/                # Server 240 readiness & installation plan
    │   └── SERVER240_INSTALLATION_PLAN.md
    └── testing/                       # Offline validation & race-condition test plans
        └── MYSQL_VALIDATION_PLAN.md
```

---

## 4. Current Status & Safety Notice

```text
DATABASE ENGINE:       MYSQL 8.x (MySQL 8.4 LTS Preferred)
DATABASE NAME:         pdhipdnext_db
ARCHITECTURE:          DRAFT (RC01)
HIS CONNECTION:        NOT PERFORMED (Offline Phase)
MIGRATION:             NOT PERFORMED
DEPLOYMENT:            NOT PERFORMED
HIS WRITE-BACK:        DISABLED (HIMPRO_WRITE_ENABLED=false)
```

> **CLINICAL SAFETY WARNING:** All database designs in this repository are currently in proposal status. No DDL commands have been executed on Server 240 or Server 254. Live database connections, schema migrations, and write-back capabilities are strictly disabled during this phase.
