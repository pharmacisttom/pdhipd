# Clinical Safety Constraints & Race-Condition Safeguards

> **Project:** PDH IPD Paperless (Pluakdaeng Hospital)  
> **Database:** `pdhipdnext_db`  
> **Author:** Clinical Safety Engineer & Healthcare Informatics Architect  
> **Status:** APPROVED STANDARD  

---

## 1. Overview of Clinical Constraints

In inpatient electronic healthcare systems, race conditions and data corruption directly impact patient life and safety. The PDH IPD Paperless database enforces rigorous multi-layered clinical safeguards at the engine, schema, and application transaction levels.

```mermaid
flowchart TD
    subgraph Safeguards ["Engine & Schema Clinical Safeguards"]
        BedLock["Active Bed Uniqueness\n(STORED Generated Column + UNIQUE Index)"]
        DxLock["Principal Diagnosis Uniqueness\n(STORED Generated Column + UNIQUE Index)"]
        eMARLock["eMAR Deduplication Key\n(Order ID + Scheduled Time Slot)"]
        DocLock["Signed Document Immutability\n(SHA-256 Digest + Version Snapshots)"]
        OptLock["Optimistic Concurrency\n(lock_version INT DEFAULT 0)"]
        AuditLock["Append-Only Audit Trail\n(Cryptographic SHA-256 Checksum)"]
    end

    subgraph HazardsPrevented ["Clinical Hazards Prevented"]
        DoubleBed["Two Patients Assigned to Same Physical Bed"]
        MultiDx["Conflicting Principal Diagnoses Disrupting DRG Billing"]
        DoubleDose["Double Administration of High-Alert Medication"]
        DocTamper["Unrecorded Alteration of Signed Medical Chart"]
        LostUpdate["Concurrent Nurse Updates Overwriting Critical Vitals"]
        AuditDelete["Malicious or Accidental Erasure of Malpractice Evidence"]
    end

    BedLock --> DoubleBed
    DxLock --> MultiDx
    eMARLock --> DoubleDose
    DocLock --> DocTamper
    OptLock --> LostUpdate
    AuditLock --> AuditDelete
```

---

## 2. Detailed Safeguard Specifications

### 2.1 Active Bed Assignment Uniqueness
- **Clinical Hazard:** If two nurses concurrently admit or transfer two patients into the same physical bed (e.g. Ward 3, Bed 12), physical confusion and wrong-patient drug administration occur.
- **Engine-Level Control:**
  ```sql
  active_bed_key VARCHAR(64) GENERATED ALWAYS AS (
      CASE WHEN is_active = TRUE AND release_datetime IS NULL THEN bed_id ELSE NULL END
  ) STORED,
  UNIQUE KEY uq_adt_active_bed (active_bed_key)
  ```
- **Race Condition Handling:**
  In MySQL InnoDB, when two transactions concurrently attempt to insert an active assignment for the same `bed_id`, the unique index creates an exclusive next-key lock. One transaction succeeds; the competing transaction immediately fails with:
  `ERROR 1062 (23000): Duplicate entry '<bed_id>' for key 'adt_bed_assignments.uq_adt_active_bed'`.

### 2.2 Principal Diagnosis Uniqueness per Encounter
- **Clinical & Financial Hazard:** A hospital stay can have only one Principal Diagnosis (responsible for the major portion of hospital resource consumption). Multiple principal diagnoses disrupt clinical pathways and lead to national claim rejections.
- **Engine-Level Control:**
  ```sql
  principal_dx_key VARCHAR(64) GENERATED ALWAYS AS (
      CASE WHEN is_principal = TRUE THEN encounter_id ELSE NULL END
  ) STORED,
  UNIQUE KEY uq_dx_principal (principal_dx_key)
  ```
- **Behavior:** Attempts to insert or update a second diagnosis with `is_principal = TRUE` for the same `encounter_id` are blocked unconditionally by MySQL InnoDB.

### 2.3 Medication Administration (eMAR) Duplicate Prevention
- **Clinical Hazard:** Under high ward workload, two nurses may inadvertently scan and record administration for the same scheduled intravenous dose within minutes of each other.
- **Engine-Level Control:**
  ```sql
  admin_dedup_key VARCHAR(128) GENERATED ALWAYS AS (
      CONCAT(med_order_id, '_', DATE_FORMAT(scheduled_datetime, '%Y%m%d%H%i'))
  ) STORED,
  UNIQUE KEY uq_emar_dedup (admin_dedup_key)
  ```
- **Behavior:** The database engine physically rejects duplicate administration logs for the identical scheduled minute slot of that order.

### 2.4 Signed Clinical Document Immutability
- **Clinical & Legal Hazard:** Modifying notes post-signature without audit visibility violates medical malpractice laws and clinical documentation standards.
- **Engine & Application Controls:**
  1. Once `is_signed = TRUE`, the row is locked in application code.
  2. Any requested modification forces the creation of an append-only snapshot in `cln_document_versions` containing `snapshot_content`, `snapshot_digest`, `modified_by`, and mandatory `edit_reason`.
  3. Digital signature is cryptographically anchored via `signature_digest VARCHAR(128)`.

### 2.5 Optimistic Concurrency Control
- **Clinical Hazard:** Nurse A and Nurse B open Patient 001's chart simultaneously. Nurse A updates allergies; Nurse B updates diet. Without concurrency control, Nurse B's submission overwrites Nurse A's allergy update (Lost Update Problem).
- **Engine-Level Control:**
  `lock_version INT NOT NULL DEFAULT 0` on `pat_patients`, `enc_encounters`, `cln_clinical_notes`, and `pha_medication_orders`.
- **Application Control:**
  ```typescript
  // Prisma Update Pattern
  const updated = await prisma.encEncounter.updateMany({
    where: {
      encounterId: id,
      lockVersion: currentVersion,
    },
    data: {
      dischargeStatus: newStatus,
      lockVersion: { increment: 1 },
    },
  });
  if (updated.count === 0) {
    throw new ConcurrencyConflictError("Patient record modified by another clinician. Please refresh.");
  }
  ```

---

## 3. Race-Condition Test Protocol

The following automated concurrency tests must pass in Vitest / Playwright before clinical commissioning:

1. **Test-RC-01 (Bed Assignment Collision):**
   - Spawn 10 concurrent async threads attempting to assign different patients to `BED-ICU-01`.
   - **Expected Outcome:** Exactly 1 thread receives `HTTP 200 (Success)`; exactly 9 threads receive `HTTP 409 (Conflict)` with message "Bed already occupied".
2. **Test-RC-02 (eMAR Double Admin):**
   - Simulate two bedside mobile scanners posting administration for `MED-ORD-999` at `10:00 AM` simultaneously.
   - **Expected Outcome:** Exactly 1 administration record created; second attempt triggers deduplication alert.
3. **Test-RC-03 (Concurrent Chart Edit):**
   - Client A and Client B read note at `lock_version = 1`. Client A submits edit. Client B submits edit.
   - **Expected Outcome:** Client A succeeds (`lock_version = 2`). Client B is rejected with a conflict prompt presenting the diff.
