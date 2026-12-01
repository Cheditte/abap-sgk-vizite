# Design

[Home](README.md) · [Türkçe kullanım rehberi](WALKTHROUGH.tr.md) · [Validation](VALIDATION.md)

## ABAP objects and integration

`ZCHE_VIZITE_CORE` is the shared include. It holds types, Turkish application text, configuration, ID masking, SOAP construction and response parsing. Four executable reports use it. `ZCHE_VIZITE_SETUP` reads or saves configuration, and the other three reports list data, write HR absences or submit employer notifications. Each report is separately installable after the include and setup.

The client sends SOAP 1.1 over HTTPS using `CL_HTTP_CLIENT`. The backend can be replaced with a test double. Parsing uses XML local names and tolerates different array/date shapes, including empty array items. The client reuses the session token and retries once on `106`. Error `105` ends the logon attempt. See [validation](VALIDATION.md) for live-service gaps.

## Configuration and credential handling

TVARVC holds client-specific defaults and workplace mappings. Execution inputs take priority, then saved defaults, then built-in defaults. `ZCHE_VIZITE_SETUP` uses separate SM59 destinations for the SGK HTTPS connection and each workplace’s credential record. It preserves existing SGK destination settings and only records a workplace mapping when the corresponding credential record is saved. The client checks the exact SGK host, SSL and port 443 before sending credentials and disables redirects.

SGK takes the credential in the SOAP body. The local credential destination's path prefix can be read as plain text from RFCDES. Limit access to that table and SM59. The credential record is separate from the web-service destination. See the [installation and authorization steps](WALKTHROUGH.md#kurulum).

## Report handling

- **Listing.** Distinguish open, national-ID, and approved-report queries. Closing a report is explicit and requires its own authorization. A closed report drops out of subsequent date-based searches.
- **HR.** Match ID to personnel, filter by the configured workplace, calculate an absence span and check duplicates before using `HR_INFOTYPE_OPERATION`. Test mode previews by default. The optional write-and-rollback test depends on customer exits respecting the transaction boundary.
- **Employer notifications.** Test mode stays on by default. The date and work status are checked and the user confirms one report at a time. Live calls are blocked in background and batch input. Ambiguous cancellation requires a notification ID. Turkish list codes distinguish readiness, skips, rejection and a successful send.

## Compatibility

The source targets SAP_BASIS 7.00 syntax and 72 columns. The ABAP layer requires no custom DDIC objects. SAP HR functionality requires the relevant standard tables and authorizations on the target system. Application labels, status codes and messages are Turkish. Technical SAP GUI titles may follow the language of the ABAP repository text elements or SAP session.
