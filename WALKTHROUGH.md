# SGK Vizite setup and walkthrough

[English](WALKTHROUGH.md) · [Türkçe](WALKTHROUGH.tr.md) · [Home](README.md)

![SAP uses SM59 to talk to SGK Vizite over SOAP and HTTPS](docs/img/vizite-flow.png)

SAP calls Vizite over SOAP/HTTPS through the SM59 destination. You can list returned reports or use them to prepare an SAP HR absence. A separate action sends the employer notification to SGK. The reports use Turkish fields even when the SAP session language is English.

<a name="kurulum"></a>

## 1. Prepare the Vizite account

Obtain the Vizite username, short workplace code and workplace password from your authorized account administrator. The field expects the short code. Check your authorized account on the [SGK Vizite sign-in page](https://uyg.sgk.gov.tr/vizite/welcome.do). This project has not verified whether the e-Bildirge credentials work for the Vizite web service. No public Vizite test environment is known.

## 2. Install the programs you need

In SE38, create the objects in the order below, paste the corresponding source and activate each object. Choose the package and transport according to your development process.

| Object | Type | Title | When to install |
|---|---|---|---|
| [`ZCHE_VIZITE_CORE`](src/zche_vizite_core.prog.abap) | Include program | SGK Vizite: ortak çekirdek | Always. SOAP, sign-in, settings and masking. |
| [`ZCHE_VIZITE_SETUP`](src/zche_vizite_setup.prog.abap) | Executable report | SGK Vizite: kurulum ve ayarlar | Always. Settings, SM59 and logon test. |
| [`ZCHE_VIZITE`](src/zche_vizite.prog.abap) | Executable report | SGK Vizite: rapor listesi | Listing and optional read-and-close. |
| [`ZCHE_VIZITE_HR`](src/zche_vizite_hr.prog.abap) | Executable report | SGK Vizite: raporları PA2001'e yaz | SAP HR and PA2001 absence writes. |
| [`ZCHE_VIZITE_ONAY`](src/zche_vizite_onay.prog.abap) | Executable report | SGK Vizite: çalışmazlık bildirimi | Notification, not my employee and cancellation. |

If ADT shows “used in multiple master programs,” activate the include together with one report. In SE38, choose a report and run **Program → Execute → Unit Tests**. A4H passed 66 distinct tests across the four reports after counting shared tests once. [Validation](VALIDATION.md)

## 3. Set up certificate trust in STRUST

Have your Basis administrator verify the certificate chain for `uyg.sgk.gov.tr` and import its trusted root into the **SSL Client (Anonymous)** PSE in STRUST. The setup report recognizes trust errors as `NO_TRUST`. Certificate installation is a separate Basis step.

## 4. Set up the reports and destinations

Run `ZCHE_VIZITE_SETUP` in SA38.

| Turkish screen block | What to enter |
|---|---|
| **TC numarası nerede** | Where to find the Turkish national ID. Choose `PA0770-MERNI`, `PA0002-PERID` or another table and field. The report counts populated and valid IDs for available candidates. |
| **Vaka başına devamsızlık türü** | Absence type per case. Use F4 to look up SAP HR subtypes from `T554T`. |
| **İşyeri (SGK) ve personel alanları** | Workplace and personnel areas. Enter the short SGK code, Vizite user, masked password and a personnel area + subarea pattern such as `1000*`. |
| **Varsayılanlar** | Defaults for closing written reports, absence end date, overlap handling, notifications per run (1–50), full ID visibility and the SGK destination. Keep full ID visibility off. |

![Turkish setup fields in A4H](docs/img/S02-kurulum.png)

On an HR system, F4 lists the configured absence types. A4H has no HR, so F4 there only reports that `T554T` is missing. [F4 on A4H](docs/img/S02-f4.png)

1. **Ayarları, denetimleri göster** (show settings and checks) displays the effective values, their sources, workplace mappings and diagnostics. It masks the user code and reports whether a password exists.
2. **Kaydet (TVARVC ve SM59)** (save TVARVC and SM59) creates the missing SGK destination and keeps an existing correctly addressed one. The workplace mapping is saved after its credential destination succeeds. Saving requires STVARV change authorization for TVARVC and `S_RFC_ADM` for the destinations.
3. **SGK girişini dene** (test SGK logon) calls `wsLogin`. It performs no report reads or notification writes. Run it after confirming the authorized employer account.

![Effective settings on A4H showing KURULUM, VARSAYILAN and the missing HR check](docs/img/S03-goster.png)

On A4H, the setup report saved both destinations and the TVARVC settings using synthetic credentials. The SGK sign-in check returned 105 for those credentials. [Save result](docs/img/S04-kaydet.png) · [SM59 list](docs/img/S04-sm59.png) · [Sign-in result](docs/img/S05-giris.png)

### Manual SM59 setup

| Type G destination | Technical settings |
|---|---|
| `ZCHE_VIZITE` | `uyg.sgk.gov.tr` · `443` · SSL active, Anonymous PSE · `/Ws_Vizite/services/ViziteGonder` |
| `ZCHE_VIZITE_KEY_<code>` | `vizite-key.invalid` · path prefix `/<user>/<workplace code>/<password>` |

Keep separate destinations for SGK and the credential record. The program only reads the credential destination. Use **Connection Test** on the service destination. Verify workplace mappings in TVARVC after manual setup.

## 5. Where settings come from

Run screen (including the loaded variant) → TVARVC setup → built-in defaults. **Ayarları, denetimleri göster** reports `KURULUM` (setup) or `VARSAYILAN` (default). TVARVC is client-specific. Use **Taşı** (transport) in STVARV.

| TVARVC | Value |
|---|---|
| `ZCHE_VIZITE_DEST` | SGK destination, default `ZCHE_VIZITE` |
| `ZCHE_VIZITE_ID_TABLE` / `ZCHE_VIZITE_ID_FIELD` | ID table and field |
| `ZCHE_VIZITE_AWART_1` … `ZCHE_VIZITE_AWART_4` | Absence subtype per case |
| `ZCHE_VIZITE_END_RULE` | `END` (report end) / `KONTROL` (day before return-to-work check) |
| `ZCHE_VIZITE_OVERLAP` | `SKIP` (skip on overlap) / `HR` (apply HR rules) |
| `ZCHE_VIZITE_CLOSE` | `X` / blank |
| `ZCHE_VIZITE_MAX` | 1–50 |
| `ZCHE_VIZITE_FULL_TC` | `X` exposes the full ID option. |
| `ZCHE_VIZITE_WP` (`S`) | `LOW` workplace code · `HIGH` credential destination |
| `ZCHE_VIZITE_WP_<code>` (`S`) | `LOW` personnel area + subarea pattern (`WERKS` + `BTRTL`) |

Workplace entries use type `S`. The other settings use type `P`.

<a name="raporlar"></a>

## 6. List reports

In `ZCHE_VIZITE` choose **Açık raporlar** (open reports), **TC ile raporlar** (reports by national ID), or **Onaylı raporlar** (approved reports). Results appear in ALV. SGK returns up to 100 open reports per search, and the report warns at 100. Earlier open reports can keep later ones outside that first batch.

**SGK’da okundu kapat** (mark as read and close at SGK) requires separate authorization and confirmation. Closing is a foreground action. Closed reports disappear from date-based searches and the HR workflow. They remain discoverable by national ID. Leave reports open if HR still needs them.

![Open, national-ID and approved report options in SAP](docs/img/S06-liste.png)

<a name="sap-hr"></a>

## 7. Prepare absences in SAP HR

`ZCHE_VIZITE_HR` reads open reports, matches national IDs to personnel numbers, calculates the absence period and previews the results. Statuses include `ESLESTI` (matched), `BULUNAMADI` (not found), `ZATEN_VAR` (already exists) and `YAZILDI` (written). Live mode writes PA2001 through `HR_INFOTYPE_OPERATION`. If closing is enabled, it attempts SGK closure for successfully written entries.

- **Test, hiçbir şey yazma** (test, write nothing) previews the result.
- **Test: HR’de dene, geri al** (try in HR, roll back) attempts the write and rolls it back. Avoid this option if a customer PA BAdI commits work.
- In a multi-workplace setup, employees matched to a different workplace are skipped. If a workplace lacks a personnel area mapping, the report stops. Both `SKIP` and `HR` prevent a second absence of the same type and period.

![The HR selection screen opens with test mode selected](docs/img/S06-hr.png)

<a name="bildirim"></a>

## 8. Review the employer notification

> [!WARNING]
> The employer notification affects SGK’s temporary incapacity benefit process. Leave test mode selected while checking input. Confirm a live notification only on behalf of the authorized employer and with the verified report and work status. [SGK guide](https://e.sgk.gov.tr/Download/DownloadFile?d=bf271de4-fea9-4557-a460-957858589cf9&f=14efb1dd-412f-4571-bfa1-3bcdacf999b5.pdf)

In `ZCHE_VIZITE_ONAY` select **Çalışmazlık bildirimi** (employer notification), **Personelim değildir** (not my employee), or **Bildirimi iptal et** (cancel notification). Enter report IDs individually and check the run limit. **İstirahatte çalıştı mı** (worked during the leave) starts blank. Choose **0 ÇALIŞMADI** (did not work) or **1 ÇALIŞTI** (worked) as applicable.

- **Test, hiçbir şey gönderme** (test, send nothing) is selected by default. Results may show `HAZIR` (ready), `ATLANDI` (skipped), `REDDEDILDI` (rejected) or `GONDERILDI` (sent) for a live action.
- Live actions require the `S_ICF` key `ZCHE_VIZITE_ONAY`. Confirm each report separately. Cancel stops the remaining reports. Live sending is blocked in background jobs and batch input.
- The date cannot be after today (`801`), after the report end (`802`), or before the clinic date (`803`). Cancellation can return `905` after payment. When a report has multiple notices, enter the ID of the one to cancel.

![Notification in test mode with no preselected work status](docs/img/S06-onay.png)

## 9. Assign separate authorizations

| Action | Authorization |
|---|---|
| Read credentials and reports | `S_ICF` · `ICF_FIELD=DEST` · `ICF_VALUE` = credential destination |
| Close as read | `S_ICF` · `ICF_FIELD=DEST` · `ICF_VALUE=ZCHE_VIZITE_CLOSE` |
| Notification and cancellation | `S_ICF` · `ICF_FIELD=DEST` · `ICF_VALUE=ZCHE_VIZITE_ONAY` |
| Manage SM59 destinations | `S_RFC_ADM` |
| Save setup settings | STVARV/TVARVC change authorization |
| Write absences | Standard HR/infotype authorizations in your system |

## 10. Where the password is stored

SGK expects the password in the SOAP body. ABAP cannot read the SM59 password field, so the report reads the credential destination’s path prefix. That value is visible as plain text in RFCDES. Restrict SM59 and SE16 access to authorized administrators. Keep the credential path, SOAP payload and token out of screenshots, logs and source control. A password typed on screen is excluded from variants and background jobs.

The report sends the password only to `uyg.sgk.gov.tr` with SSL active on port `443`. It disables HTTP redirects.

## 11. Case and response codes

| Group | Values |
|---|---|
| Case | 1 work accident · 2 occupational disease · 3 illness · 4 maternity |
| `nitelikDurumu` | 0 did not work · 1 worked |
| SGK response | 0 success · 105 logon failed, no retry · 106 token expired, sign in once more · 905 already paid |

For other responses the report displays SGK’s message.

## 12. Personal data

Health information is special-category personal data under Türkiye’s data protection law. Lists mask national IDs by default, for example `100******46`. Vizite does not supply diagnosis data to this integration. Use synthetic data in examples and support material. [KVKK guidance](https://www.kvkk.gov.tr/Icerik/8184/Ozel-Nitelikli-Kisisel-Verilerin-Islenmesine-Iliskin-Rehber)

## 13. References

- [SGK WS_VİZİTE 4/A web-service guide (PDF)](https://e.sgk.gov.tr/Download/DownloadFile?d=bf271de4-fea9-4557-a460-957858589cf9&f=14efb1dd-412f-4571-bfa1-3bcdacf999b5.pdf)
- [C# reference client](https://github.com/oguzhanselamoglu/SgkViziteService)
- [A4H validation and limits](VALIDATION.md)
