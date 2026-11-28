# Archived PostgreSQL Database Design (Historical Baseline)

> **SUPERSEDED ARCHITECTURE NOTICE**
> 
> **Status:** SUPERSEDED / ARCHIVED  
> **Superseded By:** MySQL 8.x Architecture RC01 (`docs/decisions/ADR-001-DATABASE_ENGINE.md`)  
> **Decision Date:** Approved Architecture Decision (Phase RC01)  
> **Notice:** The files in this directory are preserved strictly as historical design evidence. They reflect the initial PostgreSQL-oriented schema design prior to the owner-approved architecture decision to adopt **MySQL 8.x (MySQL 8.4 LTS preferred)** for `pdhipdnext_db`.
>
> **Safety Directive:**  
> - DO NOT run migrations using these files.
> - DO NOT connect or execute these files against any database environment.
> - Retained for historical audit, traceability, and conversion review only.

## Archived Artifacts

1. `postgresql-schema-archived.sql`: The superseded PostgreSQL DDL proposal utilizing PostgreSQL-specific constructs (`UUID`, `JSONB`, `TIMESTAMPTZ`, enums, partial indexes, and schemas).
2. `schema-archived.prisma`: The superseded Prisma schema configured with `provider = "postgresql"`.

Refer to `docs/database/POSTGRESQL_TO_MYSQL_CONVERSION.md` for the comprehensive feature-by-feature conversion mapping to MySQL 8.x.
