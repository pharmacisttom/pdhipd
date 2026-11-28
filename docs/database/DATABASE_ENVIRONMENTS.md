# Database Environment Standards — PDH IPD Paperless

> **Project:** PDH IPD Paperless (Pluakdaeng Hospital)  
> **Architecture Revision:** RC01  
> **Status:** PROPOSED ALLOCATION ONLY (DO NOT CREATE DATABASES DURING THIS PHASE)  

---

## 1. Environment Allocation Matrix

To guarantee safe deployment cycles, clinical user acceptance, and disaster recovery verifications, the following standardized database environments are designated:

| Environment | Database Name | Hosting Host | Purpose & Lifecycle | Collation | Isolation & Refresh Policy |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **Production** | `pdhipdnext_db` | Server 240 (`192.168.111.240`) | Live clinical operations for Pluakdaeng Hospital inpatients | `utf8mb4_0900_ai_ci` | Strictly isolated. Point-in-time recovery enabled. Only `pdhipd_app` and `pdhipd_migrator` access. |
| **Clinical UAT** | `pdhipdnext_uat_db` | Staging / Server 240 (Segregated port/instance) | User acceptance testing by hospital nurses, doctors, and pharmacists | `utf8mb4_0900_ai_ci` | Refreshed on demand with sanitized synthetic data. No real patient data. |
| **Testing / CI** | `pdhipdnext_test_db` | Local dev machine / CI runner | Automated unit, integration, and Vitest suite execution | `utf8mb4_0900_ai_ci` | Ephemeral or reset per test run. Populated with deterministic mock fixtures. |
| **Development**| `pdhipdnext_dev_db` | Developer local machines | Active developer feature prototyping and debugging | `utf8mb4_0900_ai_ci` | Managed by developers locally using local Docker / MySQL 8.4 instances. |
| **Prisma Shadow**| `pdhipdnext_shadow_db`| Local / CI runner | Temporary database utilized by Prisma Migrate to detect schema drift | `utf8mb4_0900_ai_ci` | Ephemeral. Automatically created and destroyed by Prisma CLI during `migrate dev`. |
| **Restore Verify**| `pdhipdnext_restore_db`| Dedicated recovery verification node | Automated daily restore testing of production backup files | `utf8mb4_0900_ai_ci` | Overwritten nightly by automated restore verification script to validate backup integrity. |

---

## 2. Safety Directive & Execution Boundary

> [!IMPORTANT]
> **PHASE SAFETY BOUNDARY:**
> These database names represent **proposed architectural environment allocations**.
> Under the rules of Phase RC01:
> - **DO NOT** execute `CREATE DATABASE` statements on Server 240 or Server 254.
> - **DO NOT** create user accounts or grant privileges on any live server.
> - Schema provisioning will only take place in a subsequent phase after complete human architectural review and Server 240 hardware verification.
