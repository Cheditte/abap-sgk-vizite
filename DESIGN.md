# Design

[Home](README.md) · [Türkçe kullanım rehberi](WALKTHROUGH.tr.md) · [Validation](VALIDATION.md)

## ABAP objects and integration

`ZCHE_VIZITE_CORE` is the shared include. It holds types, Turkish application text, configuration, ID masking, SOAP construction and response parsing. Four executable reports use it. `ZCHE_VIZITE_SETUP` reads or saves configuration, and the other three reports list data, write HR absences or submit employer notifications. Each report is separately installable after the include and setup. The shared include and the installed List and Notification reports must be updated and activated together for the retired-search change.

The client sends SOAP 1.1 over HTTPS using `CL_HTTP_CLIENT`. The backend can be replaced with a test double. Parsing uses XML local names and tolerates different array/date shapes, including empty array items. The client reuses the session token and retries once on `106`. Error `105` ends the logon attempt. See [validation](VALIDATION.md) for live-service gaps.

## Configuration and credential handling

TVARVC holds client-specific defaults and workplace mappings. Execution inputs take priority, then saved defaults, then built-in defaults. `ZCHE_VIZITE_SETUP` uses separate SM59 destinations for the SGK HTTPS connection and each workplace’s credential record. It preserves existing SGK destination settings and only records a workplace mapping when the corresponding credential record is saved. The client checks the exact SGK host, SSL and port 443 before sending credentials and disables redirects.

SGK takes the credential in the SOAP body. The local credential destination's path prefix can be read as plain text from RFCDES. Limit access to that table and SM59. The credential record is separate from the web-service destination. See the [installation and authorization steps](WALKTHROUGH.md#kurulum).

## Report handling

- **Listing.** Use the open-date query with optional local ID filtering, or the approved-date query. The `R_TCKN` variant parameter selects an open-date query with a mandatory ID. Closing a report is explicit and requires its own authorization. A closed report drops out of subsequent open-date searches including the local ID filter.
- **HR.** Match ID to personnel, filter by the configured workplace, calculate an absence span and check duplicates before using `HR_INFOTYPE_OPERATION`. Test mode previews by default. The optional write-and-rollback test depends on customer exits respecting the transaction boundary.
- **Employer notifications.** Test mode stays on by default. The date and work status are checked and the user confirms one report at a time. Live calls are blocked in background and batch input. Ambiguous cancellation requires a notification ID. Turkish list codes distinguish readiness, skips, rejection and a successful send.

### Open-report search

The [SGK portal](https://e.sgk.gov.tr/Uygulamalar/Detay/Calisilmadigina-Dair-Bildirim-Girisi-4A-2025-12-19-11-26-07) links the current [WS Vizite guide](https://e.sgk.gov.tr/Download/DownloadFile?d=bf271de4-fea9-4557-a460-957858589cf9&f=14efb1dd-412f-4571-bfa1-3bcdacf999b5.pdf). The direct national-ID report search is retired (pp. 1, 3 and 7). `SEARCH_BY_DATE` accepts an exclusive clinic cutoff and an optional exact ID. It validates the date and any supplied ID before login, sends only the date as search criteria and removes nonmatching unmasked IDs from the returned reports. The caller explicitly omits the optional ID when no filter is requested. Listing and Notification consume the filtered result before masking, closure or report-ID selection. The shared client exposes the raw 100-row limit flag for the latest date search before local filtering.

Search coverage is limited to the first 100 open reports before the specified cutoff. SGK limits date queries to two per employer in a rolling 24 hours and enforces an inter-query interval (p. 14). Quota responses `1010` and `1011` propagate as errors. Full batches and filter misses trigger no additional queries or automatic closure. Coordinate List, HR and Notification runs, including tests, for the employer's quota.

## Compatibility

The source targets SAP_BASIS 7.00 syntax and 72 columns. The ABAP layer requires no custom DDIC objects. SAP HR functionality requires the relevant standard tables and authorizations on the target system. Application labels, status codes and messages are Turkish. Technical SAP GUI titles may follow the language of the ABAP repository text elements or SAP session.
