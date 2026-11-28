# Technology Stack Specification — PDH IPD Paperless

> **Project:** PDH IPD Paperless (Pluakdaeng Hospital)  
> **Architecture Revision:** RC01  
> **Status:** APPROVED  

---

## 1. Core Technology Inventory

| Layer | Technology | Approved Version / Flavor | Primary Function |
| :--- | :--- | :--- | :--- |
| **Frontend Framework** | Next.js | Current LTS (App Router) | Server-side rendering, API routes, layout management |
| **UI Library** | React | 19.x / 18.x LTS | Component tree, hooks, reactive UI state |
| **Language** | TypeScript | 5.x | Strict static typing across full stack |
| **Styling & Design** | Tailwind CSS | 3.4+ / 4.x | Utility-first responsive hospital interface |
| **Component Kit** | shadcn/ui | Latest accessible components | Accessible, customizable Radix-based UI |
| **Iconography** | Lucide Icons | Current | Clinical and standard system icons |
| **Brand Icons** | Simple Icons | Current | Healthcare and technology vendor badges |
| **Modals & Dialogs** | SweetAlert2 | Current | High-contrast clinical confirmation alerts |
| **Typography & Microcopy** | Impeccable | Latest | Thai and Latin healthcare typography tuning |
| **ORM (Paperless DB)** | Prisma ORM | 5.x / 6.x | Schema management, type-safe queries for `pdhipdnext_db` |
| **HIS Integration Driver** | mysql2 | 3.x | Lightweight, isolated read-only pool for HIMPRO |
| **API Contract** | OpenAPI | 3.1 | Standardized REST API schemas and client contracts |
| **Job Queue & Tasks** | BullMQ | 5.x | Reliable asynchronous processing and ETL jobs |
| **Cache & Queue Store** | Valkey | 7.2+ / 8.x | High-performance in-memory key-value store |
| **Unit & Integration Test**| Vitest | Current | Fast unit testing for clinical rules and constraints |
| **End-to-End Test** | Playwright | Current | Cross-browser e2e verification for nurse workflows |
| **Package Manager** | pnpm | 9.x+ | Deterministic workspace and dependency lockfile |
| **Web Server / Proxy** | Nginx | Stable Mainline | TLS termination, gzip/brotli compression, static caching |
| **Server Runtime** | Node.js | v20 LTS / v22 LTS | Primary server execution environment on Server 240 |
| **Database Engine** | MySQL | 8.4 LTS (or 8.0.36+) | ACID-compliant relational storage for `pdhipdnext_db` |

---

## 2. Mandatory Architectural Constraints

1. **No NestJS or Python:**
   - NestJS is strictly excluded to prevent duplicate framework overhead on Server 240. Next.js App Router provides both client UI and server API handling.
   - Python is strictly excluded as a mandatory backend component to minimize operational dependencies on the hospital server. All data transformation, ETL parsing, and DRG scoring routines must be implemented in TypeScript/Node.js.

2. **Package Manager Standardization:**
   - `pnpm` is the sole approved package manager. `npm` or `yarn` must not be used to prevent lockfile conflicts.

3. **Prisma Scope:**
   - Prisma is restricted exclusively to `pdhipdnext_db`.
   - Never configure Prisma against Server 254 (HIMPRO HIS).

4. **Engine Compatibility:**
   - MySQL 8.4 LTS is the preferred target. If Server 240 has an existing MySQL 8.0 instance that cannot be upgraded, all schema features must maintain full 8.0 compatibility (e.g., using standard stored generated columns and InnoDB utf8mb4_0900_ai_ci collation).
