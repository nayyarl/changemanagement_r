# Contact Center Change & Activity Management — Solution Requirements

## 1. Document purpose

This document converts the workbook **`Upcoming Planned Activity Contact Center.xlsx`** into requirements for a local web-based application backed by SQLite. The application will maintain existing and upcoming technical changes, provide activity history, show a high-level calendar, support list/search views, and issue operational alerts—including certificate and password-expiry alerts.

The application is intended for contact-center infrastructure and application operations teams. It should be usable on an internal network or a single local workstation without requiring a cloud database.

## 2. Source workbook findings

The workbook contains two worksheets:

### 2.1 Planned Activity

The sheet contains 24 activity rows with these fields:

| Workbook field | Application meaning |
|---|---|
| S.No | Source reference number; not the system's permanent identifier |
| Planned/Tendative Date | Planned or tentative start date |
| Duration (Average) | Free-text expected duration, such as `7 Hours`, `2 Weeks Time`, or `2 Days` |
| Status | Current lifecycle state, currently `Scheduled` or `Planned` |
| Activity Details | Activity/change title and scope |
| Severity | Business/operational severity, including `Critical` and `High` |
| Impact | Service impact, customer impact, and implementation notes |

The activities include analytics and Oceana certificate renewal, Avaya/Aura server patching, Windows security patching, chat certificate renewal, Aura/Vcenter/widget/NOL certificate renewals, and a DR drill. Some rows are child activities with blank dates and statuses; the application should either link them to a parent activity or retain them as components/tasks under the parent.

Important data-quality observations:

- Dates are incomplete for some server patching rows.
- Duration is stored as text and contains inconsistent wording and spacing.
- The workbook uses both `Planned` and `Scheduled` without a documented definition.
- Some impact notes are multi-line and contain spelling/wording inconsistencies; original text must be preserved during import.
- The date `2026-08-08` is earlier than the current working date in this environment (`2026-08-10`) and should be shown as past/overdue if imported now.

### 2.2 Project Upgrade Status

The sheet contains 31 rows describing applications/components and environments. It tracks:

- Component group, such as AURA, WFO, Analytics, or Widget Application.
- Application or server/service name.
- Environment, such as Production, DR, or Production and DR.
- Change status, currently `Completed` or `Pending`.
- Optional notes, such as the Oceana staging completion note.

The application should treat these as upgrade-status records linked to an application/component catalog, not as calendar activities by default. A user may optionally create an activity from a pending upgrade record.

### 2.3 Server lists

The workbook **`Server lists.xlsx`** is an infrastructure inventory/reference source. It contains 11 worksheets with overlapping views of the same estate:

- Summary/pivot views: `Overall`.
- Physical/storage inventory: `Physical Storage Servers`.
- Product-oriented server lists: `Windows Servers`, `UEDC Product Wise`, `MDC Product Wise`, and `UAT Servers`.
- Virtualization/VMware-style exports: `UEDC 65`, `UEDC 78`, `MDC 65`, `MDC 78`, and `UAT 49`.

The server-level data includes hostname/VM name, IP/DNS name, datacenter/site, OS, product/application grouping, power state, connection/guest/heartbeat status, VMware/vCenter identifiers, datastore/path information, and other operational fields. The product-wise lists contain logical groupings such as Oceana, WFO, Widget, IVR, KM, POM, Unified Reporting, Nuance, DHCP, Chat, SIEM, and database/application servers across UEDC, MDC, DMZ, UAT, Production, and DR contexts.

The same server may appear in multiple worksheets or views, and some group/site values are blank because they are visually inherited from a preceding row. Import therefore requires normalization, deduplication, source-view tracking, and an explicit `Unknown/Unassigned` value rather than treating blank cells as meaningful data.

The inventory shall be used as a selectable configuration-item catalog when creating a change request. A single change request must support selecting multiple servers, VMs, applications, storage items, network devices, or logical components, including items across more than one environment or site when the change scope requires it.

## 3. Goals and success measures

### Goals

1. Provide one reliable register for completed, planned, scheduled, in-progress, and cancelled technical activities.
2. Make upcoming operational work visible at year, month, day, and list level.
3. Preserve an auditable history of every important change to an activity.
4. Alert responsible users before high-impact activities, certificate expiry, and password expiry.
5. Retain the original workbook information while improving structure, searchability, and data quality.

### Success measures

- A user can locate an activity by title, component, environment, date, status, severity, or keyword in under 10 seconds.
- A user can see all activities for a selected day and open their full impact and implementation details.
- Every create, update, status transition, import, and alert acknowledgement is auditable.
- No certificate or password record reaches its expiry date without an active alert or an explicit acknowledgement/suppression reason.
- The workbook can be imported without losing source text or creating duplicate activities.

## 4. Scope

### In scope

- Activity/change entry and maintenance.
- Existing and upcoming activity register.
- Parent activity and child task/component relationship.
- Upgrade-status tracking.
- Year, month, day, and list views.
- Activity history/audit trail.
- Search, filter, sorting, and export.
- Operational alerts and notification rules.
- Certificate inventory and expiry alerts.
- Password/account expiry tracking and alerts.
- Local SQLite persistence and backup/export.
- Initial import from the supplied workbook.

### Out of scope for the first release

- Automated execution of server patching or certificate renewal.
- Direct integration with ITSM/RFC tools, Active Directory, certificate authorities, monitoring tools, or email gateways.
- Multi-site cloud hosting and external customer access.
- Storing private keys, certificate contents, or user passwords.

## 5. Users and permissions

| Role | Capabilities |
|---|---|
| Administrator | Manage users, lookup values, alert policies, backups, imports, and all records |
| Change Manager | Create/edit activities, approve/schedule changes, update status, review history and reports |
| Operations User | View activities, update execution status/results, acknowledge alerts, maintain assigned certificates/accounts |
| Read-only User | View calendar, list, details, upgrade status, alerts, and history; no edits |

The application should use local authentication. Passwords must be stored as salted one-way hashes; plaintext passwords must never be stored or displayed.

## 6. Functional requirements

### FR-01 — Activity entry screen

The system shall provide a form to create and edit an activity with:

- Title/activity details.
- Activity type: certificate renewal, patching, upgrade, DR drill, maintenance, security fix, or other.
- Parent activity and child activity/task links.
- Planned start date/time and end date/time, with a tentative-date flag.
- Duration, stored as a normalized numeric value and unit while displaying a readable duration.
- Status: Draft, Planned, Scheduled, In Progress, Completed, Failed, Cancelled, or Deferred.
- Severity: Low, Medium, High, Critical.
- Component/application and environment.
- One or more selectable configuration items from the server/component catalog. Selection must support search, filters by site/datacenter, environment, OS, product, and item type; multi-select; select-all-from-filtered-results; and removal of individual selections.
- Per-selected-item scope details, where needed, such as action, sequence, outage relevance, dependency, and implementation responsibility.
- Business/service impact.
- Implementation plan, validation plan, rollback plan, and change/RFC reference.
- Owner, technical contact, reviewer/approver, and affected teams.
- Dependencies, prerequisites, attachments/links, and comments.
- Reminder rules and notification recipients.

Required fields for a Scheduled activity: title, activity type, planned start, expected duration or end time, status, severity, owner, environment, and impact summary.

The form shall warn when a new activity overlaps another High/Critical activity in the same environment, site, selected server, or component. The warning may be overridden only with a reason.

When a change includes multiple servers/components, the detail page shall show the complete selected-item set and summarize scope by site, environment, product, OS, and item type. A user shall be able to add or remove selected items during Draft/Planned status; changes after approval shall create a new history entry and may require re-approval.

### FR-02 — Existing activity and upgrade-status management

The system shall support importing and maintaining historical/completed activities and project upgrade status. Upgrade records shall include component group, application, environment, status, notes, source reference, and last updated date.

Pending upgrade records shall have an action to create a linked activity. Completing the activity must not automatically mark an upgrade complete unless the user confirms the status transition.

### FR-03 — Calendar views

The system shall provide:

- **Year view:** a high-level activity density/heatmap across months, with counts by status or severity.
- **Month view:** calendar grid with activity bars/cards, severity color, status, and parent/child indicators.
- **Day view:** time-ordered activities with start/end time, owner, environment, impact, and alert state.

Calendar controls shall include previous/next period, today, date picker, filters, and a toggle for planned versus completed activities. Selecting an activity shall open its detail view without losing the current calendar position.

### FR-04 — List view

The list view shall support:

- Search across title, impact, application, component, environment, owner, and reference number.
- Filters for date range, status, severity, activity type, environment, component, owner, and alert state.
- Sort by date, severity, status, owner, and last updated.
- Saved filters/views for common operational queries.
- Bulk export to CSV and printable report view.
- Clear visual markers for overdue, tentative, high-risk, and conflicting activities.

### FR-05 — Activity details and history

Each activity shall have a detail page containing current information, linked upgrade records, linked certificate/account records, attachments/links, alert state, and a chronological activity history.

History shall record:

- Timestamp.
- User or system actor.
- Action type: created, imported, edited, status changed, scheduled, started, completed, cancelled, alert generated, alert acknowledged, or comment added.
- Changed field(s), previous value, new value, and reason/comment where applicable.
- Source/import batch for imported records.

History records shall be append-only for normal users. Administrators may correct data through a new compensating entry, not by silently deleting history.

### FR-06 — Alerts and notifications

The system shall generate an alert when:

- A High/Critical activity is approaching its planned start.
- An activity is overdue or remains In Progress beyond its planned end.
- A scheduled activity has missing owner, impact, implementation, or rollback information.
- Activities conflict in the same environment/component.
- A certificate or password/account is approaching expiry.

Alert fields shall include rule type, severity, target record, due/expiry date, trigger date, recipients, status (`Open`, `Acknowledged`, `Resolved`, `Suppressed`), acknowledgement user/time, resolution note, and optional suppression end date.

The first release shall support in-app alerts and a notification-log/outbox. Email or messaging delivery may be added through a configurable adapter when an SMTP or messaging service is available locally.

Default reminder windows should be configurable, with suggested defaults of 90, 60, 30, 14, 7, 3, and 1 day before expiry/start. The system must avoid creating duplicate alerts for the same rule and target window.

### FR-07 — Certificate tracking

The system shall provide a certificate register with:

- Certificate name/alias.
- Application/service and environment.
- Subject/common name and optional SAN summary.
- Issuer.
- Expiry date/time.
- Renewal owner and support contact.
- Renewal status: Not Started, Planned, In Progress, Renewed, Failed, or Retired.
- Linked activity/change record.
- Notes and safe reference to certificate location.

The system shall not store private keys or sensitive certificate bundles. It shall alert based on expiry date and show affected activities/services. A renewed certificate should close or supersede the prior certificate record while preserving history.

### FR-08 — Password and account expiry tracking

The system shall track non-secret credential metadata only:

- Account/service identity (not the password).
- System/application and environment.
- Credential owner/custodian.
- Password last changed date, expiry date, and rotation policy in days.
- Renewal status and linked activity.
- Alert recipients and escalation contact.

The system shall never store, retrieve, or reveal passwords. It shall support alerts at configurable days-before-expiry thresholds and flag missing/unknown expiry dates for review. If a password vault is adopted later, the record may store a vault item reference or URL, subject to access controls.

### FR-09 — Import and data quality

The system shall provide an administrator-only workbook import function that:

- Previews detected sheets and column mappings before commit.
- Preserves original text, including multi-line impact notes.
- Normalizes dates, status, severity, duration, component, application, and environment.
- Creates an import batch and source row reference for traceability.
- Detects likely duplicates using source reference, title, date, component, and environment.
- Reports missing/invalid values and allows the user to skip or correct rows.
- Does not overwrite existing records silently.

The initial import shall map `Planned Activity` to activities and `Project Upgrade Status` to upgrade-status records. Blank child rows should be reviewed during import and linked to the preceding dated parent where the title and sequence indicate a shared activity.

### FR-10 — Server/component catalog and multi-item change scope

The system shall import the server inventory into a configuration-item catalog with normalized records for:

- Host/VM name, hostname, DNS name, IP address, item type, and source worksheet.
- Site/datacenter and environment.
- Product/application/service grouping.
- OS and version where available.
- VMware/vCenter identifiers and operational state where available.
- Active/inactive/retired state and last inventory refresh date.

The catalog shall deduplicate records using a controlled matching strategy based on stable identifiers first, then normalized hostname/DNS/IP with administrator review for ambiguous matches. Summary/pivot sheets shall not be imported as duplicate configuration items; they may be retained as source evidence or used to validate counts.

The activity form shall provide a multi-select scope picker with type-ahead search, filter chips, result counts, selected-item count, and an expandable selected-items table. A change may include any number of configuration items, including a mixture of logical applications and physical/virtual servers. The system shall support bulk selection by filtered result and capture an optional per-item note.

### FR-11 — Chat enquiry and guided search (future feature)

The system shall provide a conversational enquiry interface in a later release. Users should be able to ask questions such as:

- “What changes are planned for UEDC this month?”
- “Which servers are affected by the Windows patch activity?”
- “Show certificates expiring within 30 days.”
- “What is the latest status of Analytics in Production and DR?”

Chat responses shall be grounded only in authorized application data and shall return links to the underlying activities, servers/components, alerts, or reports. The assistant must display the filters/date range it used, identify when data is missing or ambiguous, and never invent a change status or approval. Write actions—creating, editing, approving, or acknowledging—must require an explicit confirmation step and must be logged.

The first implementation may use a structured query layer behind chat rather than unrestricted natural-language-to-SQL. SQL must remain parameterized and authorization filters must be applied before results are returned.

### FR-12 — Reporting and analytics

The system shall provide an extensive reporting workspace with reusable report definitions, filter panels, saved views, scheduled generation, and export formats. Minimum report families shall include:

- Change calendar and upcoming activity forecast.
- Change volume by month, quarter, year, status, severity, type, owner, site, environment, product, and customer.
- Completed, pending, deferred, failed, and cancelled change analysis.
- Multi-component impact report showing each change and all selected servers/components.
- Server/component change history by hostname, IP, product, OS, environment, and site.
- High-risk and conflicting change report.
- Outage and service-impact report.
- Approval turnaround and pending-approval ageing report.
- Implementation success, failure, rollback, and post-change review report.
- Certificate expiry, renewal status, and alert-escalation report.
- Password/account expiry and unresolved-alert report without secret values.
- Upgrade-status matrix and pending-upgrade report.
- Audit/history report for a selected record, user, date range, or field.

Reports shall support date range, relative date, status, severity, activity type, owner, client/customer, site, environment, component, server, product, OS, approval state, and alert state filters. Users shall be able to choose columns, group and aggregate rows, sort, save a report definition, export CSV/XLSX/PDF, and generate a print-friendly view. Reports must show generated time, data-through time, applied filters, record count, and report owner.

### FR-13 — Client approval document in Word format

The application shall generate a client-ready Request for Change (RFC) document in `.docx` format using the existing **`Request for Change Form.docx`** as the reference layout and field structure. The generated document shall be a populated copy of the approved template, not an unformatted data dump.

The Word output shall support:

- RFC number, requester, contact information, agency/sector, department, and RFC date.
- Change classification, description, urgency, impact, affected applications, sites, infrastructure, and integrated services.
- A complete multi-server/component scope section with hostname/VM, IP/DNS, site, environment, product, OS, and per-item notes.
- Impact details, risks, hardware/software, staff, vendors, and outage requirement.
- Start/end dates and times, duration, outage details, and service-impact narrative.
- Detailed implementation/action plan with sequence number, action, responsibility, start time, and end time.
- Rollback plan with sequence number, rollback action, responsibility, and timing.
- Validation/test plan, communications plan, approval decision, approver name, approval date, and approval comments.
- Attachments or linked evidence references.

The system shall provide Preview, Generate DOCX, Download, and Regenerate actions. The generated document must preserve the reference template's headings, tables, check areas, spacing, and client-facing terminology as far as technically possible. Every generated document shall record template version, generated timestamp, source activity version, and generator user. If a change's scope or content changes after a document is generated, the document shall be marked as superseded and a new version shall be generated.

The application shall not send the document automatically without an explicit user action. Optional future integrations may send the document through email or an approval portal, but the first release shall provide a secure download and an approval-status tracking field.

### FR-14 — CRUD operations across change-management records

The application shall provide create, read, update, and controlled delete/archive operations for all business records used by change management:

- Activities and parent/child tasks.
- Selected configuration-item scope and per-item implementation notes.
- Upgrade-status records.
- Comments, attachments, dependencies, action-plan steps, validation steps, and rollback steps.
- Certificate records and credential-expiry metadata.
- Alerts, acknowledgement/resolution notes, and notification records where operationally appropriate.
- Reports, saved filters, schedules, and report definitions.
- RFC template metadata, generated-document versions, and approval records.

Read, create, and update permissions shall be role-controlled. Hard deletion shall be disabled for activities, tasks, history, approvals, alerts, certificates, credentials, and generated documents once referenced by another record. The user interface shall use archive, retire, cancel, supersede, or deactivate actions instead, preserving relationships and audit history. Administrators may perform controlled data correction only with a mandatory reason and an audit entry.

Each CRUD form shall validate required fields, foreign-key relationships, date/time consistency, duplicate risk, and allowed status transitions. API authorization shall be enforced independently of UI controls.

### FR-15 — User authentication, sessions, and action attribution

The system shall require an authenticated user session for all non-public application functions. The dashboard, calendar, activity list, activity details, imports, reports, chat, document generation, alerts, and administration screens shall not be anonymously accessible unless a future deployment explicitly enables a read-only public mode.

Every create, read-sensitive, update, status transition, approval, import, export, document generation, alert action, login, logout, failed-login, and archive/deactivate event shall record the authenticated user/session context where applicable. At minimum, the audit record shall include user id, username/display name snapshot, session id, timestamp, source IP or local client identifier when available, user agent when available, action, target record, result, and reason/error details where relevant.

Sessions shall have idle timeout, absolute lifetime, logout/revocation, secure cookie or token handling, concurrent-session visibility, and administrator revocation. Session identifiers must be random, non-guessable, stored securely, and never exposed in normal UI output. Sensitive operations such as approval, import, bulk changes, user management, and document generation should support re-authentication or step-up confirmation.

### FR-16 — Initial administrator provisioning

The first local installation shall create one bootstrap administrator account:

- Username: `admin`
- Initial password: `Avaya123$$`
- Role: Administrator

The bootstrap password shall be used only for first-time setup, shall not be displayed after provisioning, and shall be forced to change on the first successful login. The implementation must allow the installer to override the bootstrap password through a secure setup value/environment variable and should generate a setup warning until the password is changed. The password must never be committed to source control, stored in plaintext, written to logs, or included in generated reports/documents.

After the first login, the Administrator shall create named user accounts for Change Managers, Operations Users, and Read-only Users. Shared user accounts should be disabled after named accounts are provisioned. User creation, role changes, password resets, account activation/deactivation, and session revocation shall be audited.

## 7. Proposed data model (SQLite)

Use integer primary keys and ISO-8601 timestamps. Store all timestamps in UTC and render them in the user's configured local timezone. Use foreign keys and indexes; enable SQLite foreign-key enforcement.

### Core tables

- `users`: id, username, display_name, email, password_hash, role, must_change_password, last_login_at, is_active, created_at, updated_at.
- `user_sessions`: id, user_id, session_token_hash, created_at, last_seen_at, expires_at, revoked_at, source_ip, user_agent, is_active.
- `activities`: id, source_import_id, source_row_no, parent_activity_id, title, type, start_at, end_at, is_tentative, duration_minutes, status, severity, impact_summary, implementation_plan, validation_plan, rollback_plan, change_reference, owner_user_id, created_by, updated_by, created_at, updated_at, completed_at.
- `configuration_items`: id, item_type, display_name, host_name, vm_name, dns_name, ip_address, site_id, environment_id, product_name, application_name, os_name, os_version, vcenter_id, source_last_seen_at, lifecycle_status, is_active, created_at, updated_at.
- `activity_scope`: activity_id, configuration_item_id, scope_order, per_item_action, per_item_note, responsibility, outage_relevant, added_by, added_at, removed_by, removed_at; composite key over active activity/item membership.
- `components`: id, group_name, application_name, service_name, normalized_name, is_active.
- `environments`: id, name; seed values Production, DR, Production and DR, UAT, Staging, and Other.
- `activity_comments`: id, activity_id, comment, created_by, created_at.
- `activity_attachments`: id, activity_id, file_name, storage_path or external_url, mime_type, checksum, uploaded_by, created_at.
- `upgrade_status`: id, component_id, environment_id, status, notes, source_import_id, source_row_no, last_updated_at, updated_by.
- `activity_history`: id, activity_id, actor_user_id, session_id, action_type, field_name, old_value, new_value, reason, source_import_id, created_at.
- `audit_events`: id, user_id, session_id, action_type, target_type, target_id, result, reason, source_ip, user_agent, metadata_json, created_at.
- `activity_approvals`: id, activity_id, approval_stage, approver_name, approver_contact, decision, decision_at, comments, document_version, created_at.
- `document_templates`: id, template_name, document_type, file_path, version, is_active, checksum, created_at, created_by.
- `generated_documents`: id, activity_id, template_id, activity_version, file_path, checksum, generated_by, generated_at, status, superseded_by.
- `report_definitions`: id, name, report_type, filter_json, columns_json, grouping_json, schedule_json, owner_user_id, is_shared, created_at, updated_at.
- `chat_sessions`: id, user_id, started_at, ended_at, data_scope_json.
- `chat_messages`: id, session_id, actor_type, message_text, structured_query_json, response_text, source_record_ids_json, created_at.

### Alert and expiry tables

- `alert_rules`: id, rule_type, days_before, severity, is_enabled, recipient_config, created_by, updated_at.
- `alerts`: id, rule_id, activity_id, certificate_id, credential_id, alert_key, due_at, status, acknowledged_by, acknowledged_at, resolved_by, resolved_at, resolution_note, suppressed_until, created_at.
- `certificates`: id, name, alias, component_id, environment_id, subject_name, issuer, expires_at, owner_user_id, renewal_status, linked_activity_id, notes, created_at, updated_at.
- `credential_expiries`: id, account_name, component_id, environment_id, owner_user_id, last_changed_at, expires_at, rotation_days, renewal_status, vault_reference, linked_activity_id, notes, created_at, updated_at.
- `notification_log`: id, alert_id, channel, recipient, sent_at, delivery_status, failure_reason.

### Supporting tables

- `import_batches`: id, file_name, file_checksum, imported_by, imported_at, status, row_count, error_count.
- `lookup_values`: id, lookup_type, value, display_order, is_active.
- `app_settings`: key, value, updated_by, updated_at.

Recommended indexes: `activities(start_at)`, `activities(status)`, `activities(severity)`, `activities(owner_user_id)`, `configuration_items(host_name)`, `configuration_items(ip_address)`, `configuration_items(site_id, environment_id)`, `activity_scope(configuration_item_id, activity_id)`, `certificates(expires_at)`, `credential_expiries(expires_at)`, `alerts(status, due_at)`, and `activity_history(activity_id, created_at)`.

## 8. Suggested application architecture

### Docker-based local deployment

- The application shall be packaged and run as Docker containers. The preferred first-release shape is a single application container containing the web UI/API and a scheduler process, with an optional separate worker container if background jobs need independent scaling.
- The container shall listen on an internal configurable port, while the host port shall be supplied at startup or allocated dynamically from an available-port range. The application must not assume a fixed host port.
- Startup output and a health/status endpoint shall expose the actual published URL/host port so users and local automation can discover it.
- Browser-based responsive UI.
- Local API service with server-side validation and authorization.
- SQLite database file stored on a named Docker volume or explicitly mounted host directory outside the container image and public/static web directory.
- Local attachment directory stored on a persistent named volume or host mount with generated opaque file names.
- Scheduled background job for alert generation, with restart-safe idempotency.
- Backup command/container job that copies the SQLite database consistently and optionally exports CSV/JSON.
- Docker Compose or an equivalent local orchestration file shall support environment configuration, persistent volumes, health checks, logs, and clean start/stop/restart.

### Port and runtime configuration

- `APP_HOST`, internal container port, host port range, database path, attachment path, timezone, session settings, and alert settings shall be configurable through environment variables or a local `.env` file that is excluded from source control.
- If no host port is supplied, the launcher shall select an unused port from a configured range, bind it, and print the final URL. Port selection must handle concurrent launches without assuming that a prior availability check remains valid.
- The application shall generate no hard-coded client links using a static port; links should use the detected configured base URL.
- Health checks shall distinguish startup, ready, degraded, and database/volume failure states.
- The runtime must fail clearly if the selected port cannot be bound, if the SQLite volume is not writable, or if required bootstrap configuration is missing.
- Container data must remain persistent across recreation; rebuilding the image must not delete the database, attachments, templates, audit history, or generated documents.

A pragmatic implementation is a small monolith: React or server-rendered HTML for the UI, a REST API, SQLite via a parameterized ORM/query layer, and a local scheduler. The exact framework is an implementation choice; the requirements do not depend on a specific language.

### Security requirements

- Parameterized SQL only; no string-built SQL from user input.
- Password hashing with Argon2id or bcrypt.
- Session expiry and logout.
- Idle and absolute session timeouts, session revocation, and forced first-login password change for the bootstrap administrator.
- Role-based authorization enforced in the API, not only hidden in the UI.
- CSRF protection if cookie sessions are used.
- File type/size validation and safe download authorization.
- Mask sensitive metadata where appropriate and never log passwords or private keys.
- Audit security-sensitive actions such as login failure, user changes, import, suppression, and deletion attempts.
- Never store plaintext passwords; hash with a modern password-hashing algorithm and redact credentials from logs, exports, chat, and DOCX output.

## 9. Main screens

1. **Dashboard:** upcoming activities, overdue items, open alerts, certificates expiring soon, password/account expiries, pending upgrades, and high-risk conflicts.
2. **Calendar:** year/month/day modes with filters and click-through details.
3. **Activity list:** searchable/filterable register with bulk export.
4. **Activity form:** create/edit with validation, conflict check, and reminder configuration.
5. **Activity details:** full record, linked items, comments, attachments, and history timeline.
6. **Upgrade status:** component/application/environment matrix showing Completed, Pending, and other statuses.
7. **Certificates:** expiry dashboard and certificate register.
8. **Password/account alerts:** expiry metadata register, alerts, and vault-reference links.
9. **Alerts center:** open, acknowledged, resolved, and suppressed alerts.
10. **Server/component catalog:** searchable inventory with site, environment, product, OS, operational state, source, and refresh history.
11. **Reports:** report builder, saved reports, exports, scheduled reports, and report history.
12. **Client approval:** RFC preview, DOCX generation, version history, approval status, and download.
13. **Chat enquiry:** conversational search with source links and confirmation for any write action.
14. **Administration:** users, roles, password resets, active sessions, lookup values, alert rules, imports, templates, backups, and settings.

## 10. Business rules

- An activity cannot be marked Scheduled without the minimum required fields.
- Completed activities require completion time and result/remarks.
- Failed, Cancelled, or Deferred activities require a reason.
- Critical severity requires an owner and rollback plan before scheduling.
- Tentative activities may appear on the calendar but must be visually differentiated.
- Child activities inherit the parent activity context but may have their own dates, owners, and status.
- A change may have zero or many active configuration-item scope records while in Draft; a Scheduled or Approved change must have at least one scope record unless explicitly classified as a process-only change.
- Configuration items removed from the inventory must remain visible on historical changes as archived/superseded records.
- Approval documents are generated from a versioned activity snapshot so later inventory edits do not alter previously approved scope.
- An alert remains open until acknowledged/resolved; acknowledgement alone does not remove the underlying risk.
- Expiry alerts continue to escalate according to configured policy until renewed, retired, or explicitly suppressed with a reason.
- Deletion should be restricted. Prefer archive/retire actions so audit history and links remain intact.
- All CRUD and session-attributed actions must be performed by a named authenticated user; the bootstrap administrator is temporary and must change its initial password.

## 11. Reporting and export

The system should provide:

- Upcoming activities by date range.
- Activities by severity, status, environment, and component.
- Completed versus pending upgrades.
- Certificate expiries by threshold and owner.
- Password/account expiries by threshold and owner.
- Overdue and unresolved alerts.
- Change history for a selected activity.

Exports should include generated timestamp, filters applied, and source/reference identifiers. Exported password/account reports must exclude passwords and should be permission-controlled.

Report delivery should initially be local download/print and optionally a local notification outbox. Scheduled reports may be generated daily, weekly, monthly, or on demand. Each report execution shall be auditable and reproducible from its saved filters and data-through timestamp.

## 12A. Client approval workflow

The recommended approval flow is:

1. User creates a Draft change and selects all affected configuration items.
2. System validates scope, timing, impact, risk, outage, implementation, rollback, and approval fields.
3. User previews the RFC using the Word template and corrects any missing or overflowing content.
4. User generates a versioned `.docx` snapshot and submits the change for approval.
5. Approver reviews/downloads the document, records Approve, Reject, Request Changes, or Withdraw, and adds comments.
6. Any material change to an approved scope or plan creates a new activity version and requires a new RFC document/approval decision.
7. The final approved document remains linked to the change and is available from the detail page and audit history.

The existing `Request for Change Form.docx` should be treated as the baseline template. Before implementation, the business owner should confirm whether its branding, checkboxes, approval sections, and client terminology are fixed or may be modernized. The application should support template versioning so a future approved Word template can replace it without changing the activity data model.

## 12. Non-functional requirements

- Responsive layout for desktop and tablet; optimized for desktop operations use.
- Page load target under 2 seconds for normal local datasets.
- Search/list response target under 1 second for up to 50,000 activities.
- Reliable database backup and restore procedure documented for administrators.
- Import and alert jobs must be restartable without duplicate records or duplicate alert notifications.
- Application errors must be user-friendly and written to a local diagnostic log without secrets.
- Date/time, language, and notification settings should be configurable.
- All important workflows must be keyboard-accessible and meet practical WCAG 2.1 AA expectations.

## 13. Acceptance criteria

### Activity and calendar

- A user can create a tentative future activity, save it, and see it in year, month, day, and list views.
- A user can convert a tentative activity to Scheduled and the system validates required fields.
- A user can open an activity from the calendar and see impact, owner, environment, and history.
- Overlapping High/Critical activities are highlighted and require an override reason.

### History

- Every material change creates a history entry showing actor, time, field, old value, and new value.
- History cannot be silently edited or removed by ordinary users.

### Alerts

- Configured reminders generate one alert per activity/rule/window.
- Users can acknowledge, resolve, or suppress an alert with the required metadata.
- Overdue activities and long-running activities are visible on the dashboard.

### Certificates and passwords

- A certificate with an expiry date generates alerts at configured thresholds and links to its renewal activity.
- A credential-expiry record can be maintained without storing a password.
- Password-expiry alerts show the account/system/owner and expiry date, never the secret.

### Import and data integrity

- The supplied workbook can be previewed and imported into activities and upgrade-status records.
- Multi-line impact notes are preserved.
- Source workbook row numbers and import batch are retained.
- Duplicate detection and row-level validation results are visible before commit.

### Server scope

- A user can search the server/component catalog and select multiple items for one change.
- Selected items can be filtered by site, environment, product, OS, and item type.
- The change detail page and generated report show the full selected-item scope.
- Inventory duplicates and inherited blank group/site cells are normalized with source traceability.

### Reporting and Word approval

- A user can build, save, filter, export, and rerun reports using multiple dimensions.
- A user can generate a populated `.docx` RFC based on the approved Word template.
- The document includes all selected servers/components, action plan, rollback plan, impact, outage, and approval fields.
- The generated document has a version and remains linked to the activity snapshot that produced it.

### Chat enquiry

- A user can ask a supported natural-language question and receive an answer with source-record links and applied filters.
- Unauthorized records are excluded from chat answers.
- Any write action requires confirmation and is recorded in history.

### CRUD and user sessions

- Authorized users can create, view, edit, archive, and restore applicable change-management records according to role.
- Referenced records cannot be hard-deleted; archive/supersede actions preserve links and history.
- Anonymous users cannot access change-management screens or APIs.
- Every material CRUD action shows the acting named user and timestamp in history/audit views.
- An administrator can view and revoke active sessions and can deactivate a user without deleting historical attribution.
- The first login using the bootstrap administrator account requires a password change before normal use.

### Docker deployment

- The application starts successfully from the Docker Compose/equivalent deployment definition with persistent database and file volumes.
- The application can run using a supplied host port or select an available port from the configured range.
- Startup output exposes the actual application URL and port; no static-port assumption is required by the UI or local launcher.
- Restarting or recreating containers does not remove activities, history, users, attachments, templates, or generated documents.
- Health checks report ready only after the database and required persistent paths are usable.

## 14. Delivery phases

### Phase 1 — Foundation

Docker packaging, dynamic-port launcher, persistent volumes, health checks, SQLite schema, authentication, user sessions, roles, bootstrap-admin provisioning, lookup values, import framework, activity/task CRUD, upgrade-status CRUD, and audit history.

### Phase 2 — Operational views

Dashboard, list view, year/month/day calendar, filters, search, server/component catalog, multi-item scope selection, conflict detection, comments, and export.

### Phase 3 — Risk alerts

Alert engine, in-app alert center, acknowledgement/resolution, overdue detection, and notification outbox.

### Phase 4 — Certificate and password controls

Certificate register, credential-expiry metadata, alert thresholds, renewal linkage, and secure reporting.

### Phase 5 — Hardening

Backup/restore, import re-runs, performance testing, security review, accessibility review, document-template QA, report reproducibility, and operational documentation.

### Phase 6 — Advanced engagement

Guided chat enquiry, saved/scheduled reporting, approval portal/email integration, and additional inventory refresh integrations.

## 15. Open decisions before implementation

1. Which local users/teams should receive alerts, and is an SMTP relay available?
2. Should the application use a single-user workstation mode or multiple authenticated users on an internal network?
3. What timezone and working-hours rules should drive calendar and reminders?
4. Should planned activities have separate start/end times, or is date-only planning sufficient initially?
5. Where should attachments be stored, and what file-size/type limits are acceptable?
6. What is the authoritative source for certificate and account expiry dates after initial import?
7. Should `Scheduled` mean formally approved, or simply assigned a date?
8. Are there retention requirements for history, alerts, attachments, or completed activities?
9. Which fields in the current `Request for Change Form.docx` are mandatory for client approval, and which are optional?
10. Is the client approval signature/decision expected inside the Word document, in the web application, or both?
11. Are IP addresses and VMware operational fields allowed in client-facing documents, or should the Word output show a reduced/sanitized scope?
12. How frequently will `Server lists.xlsx` be refreshed, and which workbook view is authoritative when records disagree?
13. Should the bootstrap admin password be entered during installation instead of using the documented initial value?
14. What are the required idle timeout, absolute session lifetime, and password-complexity rules?

## 16. Recommended first implementation slice

Build the smallest usable vertical slice around: activity entry → SQLite persistence → list view → month/day calendar → audit history → in-app alerts. Seed it with the supplied workbook, then add certificate and password-expiry records as separate secure metadata workflows. This validates the operational workflow early and avoids overloading the initial activity table with unrelated credential or certificate secrets.
