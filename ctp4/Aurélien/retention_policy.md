# ShopFast — Data Retention Policy (draft)

**Version:** 1.0 (proposed for DPO approval) · **Owner:** ShopFast Data Protection / Data Governance · **Approved by DPO on:** Pending · **Review:** every 12 months

## 1. Purpose and scope

Apply GDPR art. 5(1)(e) storage limitation and keep identifiable data only for a documented purpose and period. This schedule covers the ShopFast raw PostgreSQL schema, analytics/dbt and DuckDB outputs, support and email tools, local exports/OpenRefine projects, logs, and backups. These are proposed internal limits; the DPO and Legal must confirm statutory requirements, the applicable jurisdiction, and processor schedules before approval. A legal hold overrides routine deletion only for the records and period documented below.

## 2. Retention schedule
| Data category | Example tables | Retention period | Starts from | Legal or business reason | Action at the end (delete / anonymise / archive) |
|---|---|---|---|---|---|
| Customer account | raw.customers | Active account + 3 years | Account closure or last customer interaction, whichever is later | Contract administration and proportionate claims handling; revalidate with Legal | Delete direct identifiers; keep only a minimal suppression marker where required |
| Orders & invoices | raw.orders, raw.order_items, raw.payments | 10 years | Issue date of each invoice/accounting record | Statutory accounting evidence; retain only the minimum required fields and restrict access | Delete or irreversibly anonymise after expiry |
| Support tickets | raw.support_tickets | Case closure + 3 years | Date the case is closed | Resolve the request and handle proportionate claims; shorten where the case contains unnecessary sensitive details | Delete ticket text and attachments; retain only non-identifying metrics |
| Marketing lists | raw.marketing_campaign_export, email provider | Until consent withdrawal or 3 years after last interaction, whichever comes first | Consent withdrawal / last interaction | Direct marketing only with valid consent; honor objection immediately | Delete campaign row; keep minimal suppression evidence only as long as needed to prevent re-import |
| Analytics aggregates | marts, dbt models, DuckDB files | 24 months for pseudonymous row-level features; aggregate-only data may be retained after review | Creation date or last refresh | Defined analytics purpose and model lifecycle | Delete pseudonymous rows; retain only demonstrably anonymous aggregates (e.g. minimum group size 5) |
| Logs & backups | application/security logs; database backups | Logs: 12 months; rolling backups: 35 days | Log event / backup creation | Security investigation and recoverability; align with incident needs and restore design | Delete on expiry; on restore replay erasure/deletion tombstones before access |

## 3. Legal hold

Only the Legal lead with DPO review may authorize a hold, in writing, for a specific legal claim, audit, or binding authority request. Record the request reference, legal basis, exact systems/data categories, scope, approver, start date, review date and release condition in the restricted hold register; never place personal data in a general purge log. Reassess at least every 90 days and release promptly when the need ends. Suspend routine deletion only for the scoped records, then delete/anonymise them on release or ordinary expiry, whichever is later.

## 4. Roles (RACI)

| Activity | Data owner | DPO / Legal | Data steward | Database / platform custodian | Security / internal audit |
|---|---|---|---|---|---|
| Define purpose and retention period | A/R | C | C | I | I |
| Validate legal basis, holds and exceptions | C | A/R | I | I | C |
| Inventory copies and lineage | A | C | R | C | I |
| Run scheduled purge and propagate erasures | A | C | C | R | I |
| Verify row counts, copies and evidence | A | C | R | R | C |
| Review policy and control effectiveness | C | A | C | C | R |

R = Responsible; A = Accountable; C = Consulted; I = Informed.

## 5. Evidence

Keep the approved schedule/version, job run ID and timestamp, request reference, system/table, action, affected row count, execution identity, verification results and any exception/hold approval. Logs must not contain customer names, email, phone, account IDs, ticket text or other direct identifiers. Verify zero remaining customer-linked rows, confirm downstream/processor deletion, and record backup expiry or restore-tombstone replay. Restrict, protect and retain this evidence under the log schedule above.

Keep the original request and response only in a restricted DSAR case file for the DPO-approved accountability period (proposed: three years after case closure). Remove identity-verification details such as a postal address once they are no longer needed, and do not copy the request contents into the general erasure log.
