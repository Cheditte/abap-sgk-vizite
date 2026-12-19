# Changelog

## 0.1.2 - 2026-12-20

- Remove SGK's retired direct national-ID report search. List and Notification use a clinic cutoff and an exact local national-ID filter on open reports. The List variant option `R_TCKN` remains available.
- Require a valid cutoff and validate any supplied ID before login. Warn when SGK returns 100 open reports, including when the local filter returns no match. Propagate quota errors without additional searches. See the [SGK guide](https://e.sgk.gov.tr/Download/DownloadFile?d=bf271de4-fea9-4557-a460-957858589cf9&f=14efb1dd-412f-4571-bfa1-3bcdacf999b5.pdf).
- Update the installation and operating guides for the limited search and coordinated activation of the shared include and both changed reports.

## 0.1.1 - 2026-12-02

- Setup separates the **workplace name** (SAP-side label, used in SM59 and TVARVC names) from the **SGK workplace code**. Two SGK workplace files with the same code (for example `0`) no longer share one credential destination. Existing setups keep working: a numeric name is still used as the code.
- Reports: **İşyeri adı (kurulumdaki)** picks the workplace, **İşyeri kodu (boşsa kasadan)** overrides the SGK code.
- Walkthrough explains where the SGK credentials come from.

## 0.1.0 - 2026-12-02

Initial release.

- `ZCHE_VIZITE_CORE` provides SOAP requests, session handling, settings and masking.
- `ZCHE_VIZITE_SETUP` shows checks, saves TVARVC/SM59 settings and tests Vizite logon.
- `ZCHE_VIZITE` lists open, ID-specific and approved reports with optional read-and-close.
- `ZCHE_VIZITE_HR` previews and writes absences in PA2001, with workplace and duplicate checks.
- `ZCHE_VIZITE_ONAY` previews employer notifications, “not my employee” and cancellations. Live actions require per-report confirmation.
- Application labels and results are Turkish. The [English](WALKTHROUGH.md) and [Turkish](WALKTHROUGH.tr.md) walkthroughs describe setup and operation.
- [Validation](VALIDATION.md) records the A4H tests and the remaining live SGK and SAP HR checks.
