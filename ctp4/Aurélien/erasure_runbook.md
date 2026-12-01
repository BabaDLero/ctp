# Erasure runbook — public-safe copy

**Request received:** 1 Dec 2026<br>
**Response deadline:** One month from receipt<br>
**Decision owner:** Customer Operations data owner<br>
**DPO:** Informed; final review of external copies and retention exceptions pending<br>
**Custodian:** ShopFast database administrator<br>
**Inventory steward:** Data Governance steward<br>

## 1. Identify the person

All matching account records were identified using the verified request details. Direct account identifiers are withheld from this public copy and retained only in the restricted case materials.

## 2. Data inventory and action

| Location | Action | Status / reason |
|---|---|---|
| Raw customer profiles | Delete matched profiles | Done in the training database and local source copies |
| Orders and payments | Remove account links and nonessential payment fragments | Done; minimum accounting facts retained under the applicable 10-year requirement |
| Support tickets | Delete message and internal-note rows | Done in the database and local source copies |
| Marketing audiences | Delete recipient rows | Done in local/database copies; external email-provider confirmation pending |
| Analytics and exports | Delete customer rows; de-link retained order features; remove ticket references | Done in verified PostgreSQL, DuckDB and local CSV copies |
| Backups, logs and processors | Apply erasure tombstone on restore; expire backups under schedule; confirm processor suppression | Pending external verification |
| Restricted DSAR case record | Keep minimal request/response evidence; remove unnecessary identity-verification details | Retain only for the DPO-approved accountability period |

## 3. Execution

The local training database transaction and local-copy cleanup were executed and committed. The audit log records actions and affected-row counts without account identifiers. The public SQL template accepts target identifiers at execution time; those values are not stored here.

## 4. Verification

PostgreSQL and DuckDB checks found no remaining customer rows or linked order records in the verified targets. The post-erasure support scan processed the remaining ticket set; ticket text and stable references are omitted from this public copy. Backup/restore and email-provider confirmations remain pending.

## 5. Customer response (five lines)

Nous avons supprimé les comptes, les tickets et les entrées de campagne des systèmes vérifiés.<br>
Les données de commande conservées pour la comptabilité ont été dissociées des comptes; les fragments de paiement non nécessaires ont été supprimés.<br>
Les éléments comptables minimaux sont conservés dix ans à compter de la date de chaque pièce.<br>
Un dossier restreint de demande et de réponse est conservé pendant la durée approuvée par le DPO.<br>
La purge des sauvegardes et la confirmation du prestataire e-mail restent à vérifier.
