# Backup and Disaster Recovery Policy — PDH IPD Paperless

> **Target Database:** `pdhipdnext_db`  
> **Server:** `192.168.111.240`  
> **Restore Verification DB:** `pdhipdnext_restore_db`  
> **Status:** APPROVED STANDARD  

---

## 1. Recovery Objectives (RPO & RTO)

In accordance with hospital clinical accreditation and patient safety standards:
- **Recovery Point Objective (RPO):** $\le 5\text{ minutes}$. (Maximum allowable data loss in the event of hardware failure).
- **Recovery Time Objective (RTO):** $\le 30\text{ minutes}$. (Maximum allowable downtime before clinical read-only access is restored).

---

## 2. Backup Architecture & Cadence

```mermaid
flowchart LR
    LiveDB[("pdhipdnext_db\n(Production)")]
    BinLog["Continuous Binary Logs\n(binlog_format=ROW)"]
    NightlyDump["Nightly Full Dump\n(--single-transaction)"]
    RestoreDB[("pdhipdnext_restore_db\n(Automated Verification)")]
    OffsiteNAS["Encrypted Offsite Storage\n(Hospital Backup NAS)"]

    LiveDB -->|Continuous Stream| BinLog
    LiveDB -->|Nightly at 01:00| NightlyDump
    NightlyDump -->|Automated Load| RestoreDB
    NightlyDump -->|Encrypted TLS Transfer| OffsiteNAS
    BinLog -->|Hourly Sync| OffsiteNAS
```

### 2.1 Continuous Binary Logging (PITR)
- **Engine Setting:**
  ```ini
  server-id = 24001
  log_bin = /var/log/mysql/mysql-bin.log
  binlog_format = ROW
  binlog_row_image = FULL
  expire_logs_days = 14
  sync_binlog = 1
  ```
- Binary logs are archived hourly to secondary storage, enabling point-in-time recovery (PITR) to any second within the past 14 days.

### 2.2 Nightly Logical Backup
- **Execution Schedule:** Daily at 01:00 AM (during minimal inpatient admissions).
- **Execution Command:**
  ```bash
  mysqldump \
    --defaults-file=/etc/mysql/backup.cnf \
    --user=pdhipd_backup \
    --single-transaction \
    --quick \
    --triggers \
    --routines \
    --events \
    --hex-blob \
    --databases pdhipdnext_db \
    | gzip -9 > /backups/mysql/pdhipdnext_db_$(date +%F_%H%M%S).sql.gz
  ```
- **Safety Mechanism:** `--single-transaction` guarantees consistent snapshot reads without locking tables or interrupting active nurse charting.

---

## 3. Automated Restore Verification (`pdhipdnext_restore_db`)

Backups that are not regularly restored cannot be trusted in a clinical emergency.
1. Every night at 03:00 AM, an automated cron worker de-compresses the latest backup archive.
2. The script drops and recreates the dedicated verification database:
   ```sql
   DROP DATABASE IF EXISTS pdhipdnext_restore_db;
   CREATE DATABASE pdhipdnext_restore_db CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci;
   ```
3. Imports the full SQL dump into `pdhipdnext_restore_db`.
4. Executes sanity assertion queries:
   - Verifies row count matching between production and restore DB.
   - Verifies table checksums across critical clinical tables (`pat_patients`, `cln_clinical_notes`, `pha_medication_orders`).
5. Dispatches an automated health notification to the DBA team.

---

## 4. Retention Policy

- **Daily Backups:** Retained for 30 days locally on Server 240.
- **Weekly Snapshots:** Retained for 12 weeks on Hospital NAS.
- **Monthly Snapshots:** Retained for 10 years (statutory Thai medical records retention mandate).
