# Database Security & Access Control Standard — PDH IPD Paperless

> **Database:** `pdhipdnext_db`  
> **Server:** `192.168.111.240`  
> **HIS Server:** `192.168.111.254`  
> **Status:** APPROVED STANDARD  

---

## 1. Principle of Least Privilege Database Accounts

The system mandates five distinct database user accounts with segregated privilege boundaries. Shared or administrative accounts (such as `root`) are strictly forbidden for application runtime connections.

```mermaid
flowchart TD
    subgraph Apps ["Application & Background Processes"]
        NextRuntime["Next.js Application Runtime"]
        PrismaCLI["Prisma Migration CLI (Deploy Time Only)"]
        BIReports["BI & Clinical Analytics Tool"]
        BackupCron["Automated Backup Agent (mysqldump)"]
        ETLWorker["BullMQ HIMPRO Ingestion Worker"]
    end

    subgraph DBAccounts ["Least-Privilege Database Accounts"]
        AppUser["pdhipd_app\n(SELECT, INSERT, UPDATE, DELETE)"]
        MigrateUser["pdhipd_migrator\n(DDL + DML)"]
        ROUser["pdhipd_readonly\n(SELECT only)"]
        BackupUser["pdhipd_backup\n(LOCK TABLES, SELECT, RELOAD)"]
        HimproRO["himpro_ro_user\n(SELECT only on Server 254)"]
    end

    subgraph Targets ["Database Instances"]
        PaperlessDB[("pdhipdnext_db\n(Server 240)")]
        HimproDB[("HIMPRO HIS\n(Server 254)")]
    end

    NextRuntime --> AppUser --> PaperlessDB
    PrismaCLI --> MigrateUser --> PaperlessDB
    BIReports --> ROUser --> PaperlessDB
    BackupCron --> BackupUser --> PaperlessDB
    ETLWorker --> HimproRO --> HimproDB
```

### Detailed Account Privilege Matrix

| Account Name | Assigned Component | Allowed Host | Granted MySQL Privileges | Prohibited Privileges |
| :--- | :--- | :--- | :--- | :--- |
| `pdhipd_app` | Next.js API & App Runtime | `127.0.0.1` / `localhost` | `SELECT, INSERT, UPDATE, DELETE` on `pdhipdnext_db.*` | `CREATE, DROP, ALTER, GRANT, SUPER, FILE` |
| `pdhipd_migrator` | Prisma Migration Pipeline | `127.0.0.1` / CI Runner | `SELECT, INSERT, UPDATE, DELETE, CREATE, ALTER, DROP, INDEX, REFERENCES, TRIGGER` on `pdhipdnext_db.*` | Direct access to any other database |
| `pdhipd_readonly` | Hospital Reporting & Analytics | `192.168.111.%` (VLAN) | `SELECT` on `pdhipdnext_db.*` | All DML (`INSERT, UPDATE, DELETE`) and all DDL |
| `pdhipd_backup` | Daily Logical Backup Script | `127.0.0.1` | `SELECT, LOCK TABLES, SHOW VIEW, RELOAD, REPLICATION CLIENT` | `DROP, ALTER, INSERT, UPDATE, DELETE` |
| `himpro_ro_user` | BullMQ HIMPRO Sync Worker | `192.168.111.240` | `SELECT` only on authorized HIMPRO tables on Server 254 | All writes (`INSERT, UPDATE, DELETE`), all DDL |

---

## 2. HIMPRO Integration Safety & Write Protection

1. **Global Configuration Safeguard:**
   ```env
   HIMPRO_WRITE_ENABLED=false
   ```
2. **Account-Level Hard Wall:**
   The `himpro_ro_user` account created on Server 254 is granted solely `SELECT` privileges. Even if application code were compromised, MySQL engine permissions on Server 254 will reject any modification with:
   `ERROR 1142 (42000): INSERT/UPDATE command denied to user 'himpro_ro_user'@'192.168.111.240'`.
3. **No Cross-Database Management:**
   Prisma configuration files must never contain connection strings pointing to Server 254.

---

## 3. Data Protection and Parameterized Queries

- **Zero Dynamic SQL Concatenation:** All queries in Prisma ORM and `mysql2` must strictly use parameterized inputs (`?` placeholders in mysql2, AST parameterization in Prisma).
- **TLS Transport Encryption:** All database connections traversing the local network between Server 240 and Server 254 must require TLS 1.3 (`ssl: { rejectUnauthorized: true }`).
- **Data at Rest:** Critical tables containing patient identification (`pat_patients`, `cln_clinical_notes`) should utilize InnoDB tablespace encryption (`ENCRYPTION='Y'`).

---

## 4. Critical Security Findings & Repository Privacy Notice

> [!CAUTION]
> **CRITICAL SECURITY AUDIT FINDING: PUBLIC REPOSITORY STATUS**
> 
> Inspection of the remote repository `https://github.com/pharmacisttom/pdhipd.git` confirms that the repository is currently **PUBLIC**.
> 
> **Immediate Mitigations:**
> 1. **Zero Secret Leakage:** No database passwords, private keys, or `.env` files are tracked in Git. `.gitignore` is strictly enforced.
> 2. **Zero Patient Identifiable Data:** No real patient names, Citizen IDs, HNs, or clinical histories may ever be committed. All mock data in tests must be generated synthetically.
> 3. **Hospital Privacy Protection:** Internal infrastructure secrets, firewall configurations, and proprietary hospital metadata are sanitized.
> 4. **Administrative Action Item:** Recommend to the project owner to switch the GitHub repository visibility to **PRIVATE** in repository settings.
