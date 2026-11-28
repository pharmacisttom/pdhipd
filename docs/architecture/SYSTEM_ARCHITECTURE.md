# System Architecture — PDH IPD Paperless

> **Document Version:** RC01  
> **Status:** APPROVED PROPOSAL  
> **Target Environment:** Server 240 (`192.168.111.240`)  
> **HIS Environment:** Server 254 (`192.168.111.254`)  

---

## 1. Architectural Topology

The PDH IPD Paperless architecture is structured as a resilient, decoupled healthcare application system comprising four distinct tiers:
1. **Presentation Tier:** Next.js App Router (React, Tailwind CSS, shadcn/ui) serving clinical ward tablets, nurse station workstations, and doctor mobile dashboards.
2. **Application & Business Tier:** Next.js server actions, API routes, and BullMQ background workers executed under Node.js LTS on Server 240, reverse-proxied by Nginx.
3. **Primary Persistence Tier (`pdhipdnext_db`):** Dedicated MySQL 8.x database managed exclusively via Prisma ORM for inpatient clinical workflows, nursing notes, orders, and audit logs.
4. **Integration Tier (HIMPRO HIS):** An isolated, read-only `mysql2` connection pool directly querying Server 254 (`192.168.111.254`). All write-back capabilities are permanently disabled (`HIMPRO_WRITE_ENABLED=false`).

```mermaid
flowchart TD
    subgraph ClientLayer ["Client Presentation Tier"]
        Wards["Nurse Station Workstations (Chrome / Edge)"]
        Tablets["Doctor / Nurse Bedside Tablets (iPad / Android)"]
    end

    subgraph Server240 ["Application Server (192.168.111.240)"]
        Nginx["Nginx Reverse Proxy & TLS Termination"]
        NextApp["Next.js App Router (Node.js LTS)"]
        BullWorker["BullMQ Worker (Background Sync & Tasks)"]
        ValkeyInstance["Valkey Cache & Job Queue Broker"]
        
        subgraph PrismaLayer ["Data Access Layer"]
            Prisma["Prisma ORM Client"]
            Mysql2Client["mysql2 Read-Only Pool (HIS Reader)"]
        end

        subgraph MySQLServer ["Local MySQL 8.x Engine"]
            PaperlessDB[("pdhipdnext_db\n(MySQL 8.4 LTS / InnoDB)\nutf8mb4 / UTC")]
        end
    end

    subgraph Server254 ["Existing HIS Server (192.168.111.254)"]
        HimproDB[("HIMPRO Database\n(Read-Only Replica / Access)\nHIMPRO_WRITE_ENABLED=false")]
    end

    Wards -->|HTTPS / WSS| Nginx
    Tablets -->|HTTPS / WSS| Nginx
    Nginx --> NextApp
    NextApp --> Prisma
    NextApp --> BullWorker
    BullWorker --> ValkeyInstance
    Prisma -->|Read / Write (Transactions)| PaperlessDB
    BullWorker -->|Read-Only Ingestion| Mysql2Client
    Mysql2Client -.->|Isolated SQL Selects| HimproDB
```

---

## 2. Component Architecture & Responsibilities

### 2.1 Next.js App Router (Fullstack Application)
- **Clinical User Interface:** Server-rendered and client-hydrated clinical charts, vital sign flowsheets, eMAR schedules, barcode medication administration (BCMA) interfaces.
- **REST & OpenAPI 3.1 Endpoints:** Contract-driven API routes for external devices (vitals monitors) and mobile clients.
- **Authorization & Context Enforcement:** Session verification against `auth_users` and `auth_sessions`, injecting user ID, ward context, and professional license number into every database transaction.

### 2.2 Prisma ORM (Paperless Database Engine)
- Serves as the sole data access object for `pdhipdnext_db`.
- Enforces relational consistency, foreign key cascades, and connection pooling.
- Manages transactional boundaries for clinical workflows (e.g., admitting a patient, signing a note, administering medication).

### 2.3 BullMQ & Valkey (Async Worker Subsystem)
- **ETL Synchronization:** Periodically queries HIMPRO via `mysql2` to fetch newly admitted inpatients, laboratory updates, and outpatient referrals without blocking UI threads.
- **Audit Log Ingestion:** Asynchronously writes tamper-evident audit records to `audit_events`.
- **Scheduled Notifications:** Triggers medication due reminders and alert dispatches for high-alert drugs.

### 2.4 HIMPRO Isolated Read-Only Adapter
- Completely separated from Prisma to prevent schema pollutions or accidental DDL execution against the hospital core HIS.
- Uses dedicated read-only database credentials (`himpro_ro_user`).
- Governed by the strict environment variable:
  ```env
  HIMPRO_WRITE_ENABLED=false
  ```
- If any routine attempts an `INSERT`, `UPDATE`, or `DELETE` against the HIMPRO connection, the adapter throws an immediate unrecoverable exception and alerts the security log.

---

## 3. High Availability and Disaster Recovery Footprint

- **Database Engine:** MySQL 8.4 LTS configured with InnoDB crash recovery (`innodb_flush_log_at_trx_commit = 1`), `sync_binlog = 1`, and binary logging enabled (`binlog_format = ROW`).
- **Backup Architecture:** Daily logical backups via `mysqldump` / `mysqlpump`, hourly incremental binary log shipping, and automated verification into `pdhipdnext_restore_db`.
- **Network Isolation:** Communication between Server 240 and Server 254 is restricted to internal hospital VLANs via firewall rules on port 3306.
