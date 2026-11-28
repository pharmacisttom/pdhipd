# Server 240 Read-Only Readiness & Assessment Plan

> **Target Host:** Application Server (`192.168.111.240`)  
> **Status:** PLANNING & READ-ONLY ASSESSMENT PROTOCOL (NO CHANGES EXECUTED IN THIS PHASE)  
> **Target Components:** MySQL 8.4 LTS, Node.js LTS, Nginx, Valkey  

---

## 1. Safety Directives & Assessment Scope

> [!IMPORTANT]
> **READ-ONLY DIRECTIVE:**
> This plan defines the command execution protocol for a future maintenance window.
> **DO NOT** execute installation, service restart, package removal, or configuration modifications on Server 240 during Phase RC01.

---

## 2. Infrastructure Assessment Checklist

When authorized to assess Server 240, execute the following passive, non-disruptive commands:

### 2.1 Operating System & Hardware Resources
```bash
# OS and Kernel Version
uname -a && cat /etc/os-release

# CPU Architecture and Core Count
lscpu | grep -E 'Model name|Socket|Thread|NUMA|CPU\(s\)'

# RAM Capacity and Swap Sizing
free -h

# Storage Capacity and Filesystem Mounts
df -hT / /var/lib/mysql /opt /backups
```
- **Requirements for MySQL 8.4 LTS + Next.js + Valkey:**
  - Minimum 8 vCPU cores
  - Minimum 32 GB RAM (with at least 16 GB allocatable to `innodb_buffer_pool_size`)
  - Fast SSD/NVMe storage with at least 200 GB available for tablespaces, binary logs, and WAL.

### 2.2 Existing Database Engines & Co-location Assessment
```bash
# Check running MySQL / MariaDB processes
ps aux | grep -E 'mysqld|mariadbd'

# Check running PostgreSQL processes
ps aux | grep -E 'postgres|postmaster'

# Check installed package versions
dpkg -l | grep -E 'mysql|mariadb|postgres' || rpm -qa | grep -E 'mysql|mariadb|postgres'

# Inspect default listening ports
ss -tulpn | grep -E ':3306|:5432|:6379|:80|:443|:3000'
```

#### Assessment Logic for Existing MySQL Instances:
1. **If MySQL 8.4 LTS already exists on Server 240:**
   - Verify whether existing buffer pool and connection limits can accommodate `pdhipdnext_db`.
   - Ensure `pdhipdnext_db` uses its own database user (`pdhipd_app`) and tablespace.
2. **If MySQL 8.0.x exists on Server 240:**
   - Evaluate whether co-hosting `pdhipdnext_db` on 8.0 is acceptable (fallback plan) without forcing an in-place upgrade that could disrupt existing hospital services.
   - If co-hosting is safe: provision `pdhipdnext_db` on the existing 8.0 instance using `utf8mb4_0900_ai_ci`.
   - If co-hosting is unsafe or version is 5.7 / MariaDB: deploy MySQL 8.4 LTS as an isolated containerized service (Docker / Podman) bound to a dedicated internal port (e.g., `3307`).
3. **If PostgreSQL is running on Server 240:**
   - Document all existing PostgreSQL databases and active connections.
   - Do not stop or alter PostgreSQL services; ensure no port conflicts exist.

### 2.3 Application Runtime and Cache Readiness
```bash
# Node.js and Package Manager
node -v && pnpm -v

# Nginx Installation and Configuration
nginx -v && nginx -t

# Valkey / Redis Service
valkey-server --version || redis-server --version
```
- **Node.js LTS Requirement:** Minimum Node.js v20.x or v22.x LTS.
- **Nginx:** Validated configuration for HTTP/2, TLS 1.3, and WebSocket proxying (`Upgrade` header pass-through) for Next.js App Router.
- **Valkey:** In-memory instance running on port 6379 or local UNIX socket, configured with `maxmemory-policy noeviction` for BullMQ job queue durability.

---

## 3. Decision Tree for Database Hosting on Server 240

```mermaid
flowchart TD
    Assess["Assess Server 240 State"] --> CheckDB{"Is MySQL running?"}
    
    CheckDB -- Yes: 8.4 LTS --> CheckCapacity{"Buffer pool & RAM sufficient?"}
    CheckCapacity -- Yes --> CoHost["Provision pdhipdnext_db on existing MySQL 8.4"]
    CheckCapacity -- No --> TuneRAM["Tune RAM allocation or Add Physical RAM"]
    
    CheckDB -- Yes: 8.0.x --> EvalCompatibility{"Can existing apps tolerate 8.0 fallback?"}
    EvalCompatibility -- Yes --> Fallback80["Host pdhipdnext_db on MySQL 8.0 with fallback configs"]
    EvalCompatibility -- No --> Container84["Deploy MySQL 8.4 in isolated container on port 3307"]
    
    CheckDB -- Yes: MySQL 5.7 / MariaDB --> Container84
    CheckDB -- No DB Running --> Install84["Fresh Installation of MySQL 8.4 LTS on port 3306"]
```
