# SGK Vizite setup and walkthrough

[English](WALKTHROUGH.md) · [Türkçe](WALKTHROUGH.tr.md) · [Home](README.md)

![SAP uses SM59 to talk to SGK Vizite over SOAP and HTTPS](docs/img/vizite-flow.png)

SAP calls Vizite over SOAP/HTTPS through the SM59 destination. You can list returned reports or use them to prepare an SAP HR absence. A separate action sends the employer notification to SGK. The reports use Turkish fields even when the SAP session language is English.

<a name="kurulum"></a>

## 1. Get the SGK credentials

This section is for someone who knows nothing about the SGK side yet. The program has no account of its own. It signs in with the same details the workplace already uses to approve reports in Vizite.

### What you need

According to [SGK's web-service guide](https://e.sgk.gov.tr/Download/DownloadFile?d=bf271de4-fea9-4557-a460-957858589cf9&f=14efb1dd-412f-4571-bfa1-3bcdacf999b5.pdf), the sign-in method (`wsLogin`) takes three values. They are the same as on the Vizite web page.

| Value | SGK name | Format | Setup screen field |
|---|---|---|---|
| User code | Kullanıcı Kodu (user name) | Up to 11 characters | **Vizite kullanıcısı** |
| Workplace code | İşyeri Kodu | Up to 4 digits. Usually `0` for the main employer, the subcontractor number for a subcontractor | **SGK işyeri kodu** |
| Workplace password | İşyeri Şifresi | Up to 36 characters | **Şifre (boşsa korunur)** |

Three things people mix up:

- **The workplace code is not the workplace registration number (sicil).** Do not enter the long number.
- **The e-Devlet and e-SGK passwords do not work.** You need the workplace's e-Bildirge (SGK employer system) details.
- **The e-Bildirge "system password" (sistem şifresi) is not used.** The web service takes only the **workplace password** (işyeri şifresi). They are two different passwords.

### Who has them

Try in this order:

1. **Ask inside the company.** Whoever approves reports in Vizite today already uses these details. That is usually HR, payroll or the external accountant (mali müşavir).
2. **e-Devlet.** If nobody knows, the employer or an authorised employer representative can view the workplace's user code and workplace password in SGK's employer password service on e-Devlet (e-SGK Şifre).
3. **Apply to SGK.** If e-Devlet does not show them, or a new password is needed, apply for employer credentials at the SGK provincial office or social security centre that the workplace belongs to. A representative may need a notarised power of attorney.

A company with several SGK workplace files has separate credentials for each file. Enter each file as a separate workplace on the setup screen and give each one its own **workplace name** (İşyeri adı), for example `IST` and `ANK`. The name only labels the workplace inside SAP. The SGK workplace code goes into its own field, so two files can both use code `0`.

Do not pass the credentials around by e-mail or chat. Let the authorised person type them into the setup screen.

### Try them on SGK's own page first

1. Open the [SGK Vizite sign-in page](https://uyg.sgk.gov.tr/vizite/welcome.do) and choose the employer sign-in.
2. Enter the user code, workplace code and workplace password. The page may also ask for a verification code sent to the phone registered with SGK.
3. If the reports page opens, the details are correct. Continue with the SAP setup.

Whether the web service also asks for SMS verification has not been tested with a live account. `wsLogin` in the guide takes only the three values above.

### Run the sign-in test in SAP

Save the details on the setup screen in [section 4](#4-set-up-the-reports-and-destinations) and press **SGK girişini dene** (test SGK sign-in). It only signs in. It reads no reports and sends no notices.

| Result | Meaning | What to do |
|---|---|---|
| `0` | Signed in | Setup is ready. |
| `105` | SGK rejected the user, workplace code or password | The program does not retry. Try the same details on the web page again. If they work there but not here, ask the workplace's SGK office about Vizite web-service access. Do not retry with wrong details again and again. |
| `NO_TRUST` | SAP does not trust SGK's certificate | Have the Basis administrator do [section 3](#3-set-up-certificate-trust-in-strust). |
| SSL or port warning | The SM59 destination has no SSL or is not on port 443 | Fix `ZCHE_VIZITE` as in the [manual SM59 table](#manual-sm59-setup). The program does not send the password in this case. |
| `SGK HTTP …` or connection error | The SAP server cannot reach SGK | Have the Basis administrator check that the server can reach `uyg.sgk.gov.tr:443` (firewall, proxy). |

### How the connection works

On each run:

1. The report reads the user code, workplace code and password from the workplace's credential destination (`ZCHE_VIZITE_KEY_<workplace name>`). On the report screens, **İşyeri adı (kurulumdaki)** picks the workplace by its setup name and **İşyeri kodu (boşsa kasadan)** overrides the SGK code for one run. The user needs `S_ICF` authorization for that destination ([section 9](#9-assign-separate-authorizations)).
2. If the SGK destination (`ZCHE_VIZITE`) is not `uyg.sgk.gov.tr` with SSL on port 443, the password is not sent.
3. `wsLogin` signs in. SGK returns a token valid for 30 minutes. The program uses it for 25 minutes, then signs in again.
4. Report queries, read-and-close and notices use that token. If the token has expired (`106`), the program signs in once more. On a password error (`105`) it stops.
5. Each open-report query returns at most the first 100 open reports with clinic dates strictly before the cutoff. SGK permits two date queries per employer in a rolling 24 hours and enforces an interval between them. Plan the quota jointly across reports and test runs ([section 6](#raporlar)).

## 2. Install the programs you need

In SE38, create the objects in the order below, paste the corresponding source and activate each object. Choose the package and transport according to your development process.

| Object | Type | Title | When to install |
|---|---|---|---|
| [`ZCHE_VIZITE_CORE`](src/zche_vizite_core.prog.abap) | Include program | SGK Vizite: ortak çekirdek | Always. SOAP, sign-in, settings and masking. |
| [`ZCHE_VIZITE_SETUP`](src/zche_vizite_setup.prog.abap) | Executable report | SGK Vizite: kurulum ve ayarlar | Always. Settings, SM59 and logon test. |
| [`ZCHE_VIZITE`](src/zche_vizite.prog.abap) | Executable report | SGK Vizite: rapor listesi | Listing and optional read-and-close. |
| [`ZCHE_VIZITE_HR`](src/zche_vizite_hr.prog.abap) | Executable report | SGK Vizite: raporları PA2001'e yaz | SAP HR and PA2001 absence writes. |
| [`ZCHE_VIZITE_ONAY`](src/zche_vizite_onay.prog.abap) | Executable report | SGK Vizite: çalışmazlık bildirimi | Notification, not my employee and cancellation. |

If ADT shows “used in multiple master programs,” activate the include together with one report. In SE38, choose a report and run **Program → Execute → Unit Tests**. For the previous 0.1.1 source, A4H passed 68 distinct tests across the four reports after counting shared tests once. Upgrade the include, List and Notification reports together, then activate and run the tests on the target SAP system before use. [Validation](VALIDATION.md)

## 3. Set up certificate trust in STRUST

Have your Basis administrator verify the certificate chain for `uyg.sgk.gov.tr` and import its trusted root into the **SSL Client (Anonymous)** PSE in STRUST. The setup report recognizes trust errors as `NO_TRUST`. Certificate installation is a separate Basis step.

## 4. Set up the reports and destinations

Run `ZCHE_VIZITE_SETUP` in SA38.

| Turkish screen block | What to enter |
|---|---|
| **TC numarası nerede** | Where to find the Turkish national ID. Choose `PA0770-MERNI`, `PA0002-PERID` or another table and field. The report counts populated and valid IDs for available candidates. |
| **Vaka başına devamsızlık türü** | Absence type per case. Use F4 to look up SAP HR subtypes from `T554T`. |
| **İşyeri (SGK) ve personel alanları** | Workplace and personnel areas. **İşyeri adı**: your own short name for the workplace (A-Z, 0-9, `_`, up to 10 characters, for example `IST`). **SGK işyeri kodu**: the code from [section 1](#1-get-the-sgk-credentials); left blank, the saved one is kept, and for a new workplace a numeric name is used as the code. Then the Vizite user, the password and a personnel area + subarea pattern such as `1000*`. |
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
| `ZCHE_VIZITE_KEY_<name>` | `vizite-key.invalid` · path prefix `/<user>/<SGK workplace code>/<password>` |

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
| `ZCHE_VIZITE_WP` (`S`) | `LOW` workplace name · `HIGH` credential destination |
| `ZCHE_VIZITE_WP_<name>` (`S`) | `LOW` personnel area + subarea pattern (`WERKS` + `BTRTL`) |

Workplace entries use type `S`. The other settings use type `P`.

<a name="raporlar"></a>

## 6. List reports

In `ZCHE_VIZITE` choose **Açık raporlar** (open reports), **Açık raporlar (yerel TC filtresi)** (open reports with a local national-ID filter), or **Onaylı raporlar** (approved reports). Results appear in ALV.

For both open-report options enter **Poliklinik tarihi şundan önce** (`P_CUT`). SGK returns records with clinic dates strictly before that date. The national-ID option also requires a valid 11-digit ID. It makes one `raporAramaTarihile` search and filters the first 100 returned open reports in SAP by the exact ID. It retains the `R_TCKN` variant parameter. The separate direct national-ID operation was retired by SGK. [SGK guide](https://e.sgk.gov.tr/Download/DownloadFile?d=bf271de4-fea9-4557-a460-957858589cf9&f=14efb1dd-412f-4571-bfa1-3bcdacf999b5.pdf).

The program warns when the SGK response contains 100 records, even if the local ID filter returns none. A missing result can mean the report lies outside that batch or is already closed. SGK enforces its two-per-employer rolling 24-hour quota and minimum query interval (codes `1010` and `1011`). The application stops on these codes. Plan searches and test runs with the HR and Notification workflows to avoid using the quota unnecessarily.

**SGK’da okundu kapat** (mark as read and close at SGK) requires separate authorization and confirmation. Closing is a foreground action. Closed reports disappear from date-based searches and the HR workflow. They also disappear from the local national-ID search. Leave reports open if HR or Notification still needs them. A full batch or missing result never triggers another automatic search or closure.

Previous version selection screen (the national-ID label and cutoff visibility have since changed).

![Previous List selection screen](docs/img/S06-liste.png)

<a name="sap-hr"></a>

## 7. Prepare absences in SAP HR

`ZCHE_VIZITE_HR` reads open reports, matches national IDs to personnel numbers, calculates the absence period and previews the results. Statuses include `ESLESTI` (matched), `BULUNAMADI` (not found), `ZATEN_VAR` (already exists) and `YAZILDI` (written). Live mode writes PA2001 through `HR_INFOTYPE_OPERATION`. If closing is enabled, it attempts SGK closure for successfully written entries.

- **Test, hiçbir şey yazma** (test, write nothing) previews the result.
- **Test: HR’de dene, geri al** (try in HR, roll back) attempts the write and rolls it back. Avoid this option if a customer PA BAdI commits work.
- In a multi-workplace setup, employees matched to a different workplace are skipped. If a workplace lacks a personnel area mapping, the report stops. Both `SKIP` and `HR` prevent a second absence of the same type and period.

Previous version HR screen.

![The HR selection screen opens with test mode selected](docs/img/S06-hr.png)

<a name="bildirim"></a>

## 8. Review the employer notification

> [!WARNING]
> The employer notification affects SGK’s temporary incapacity benefit process. Leave test mode selected while checking input. Confirm a live notification only on behalf of the authorized employer and with the verified report and work status. [SGK guide](https://e.sgk.gov.tr/Download/DownloadFile?d=bf271de4-fea9-4557-a460-957858589cf9&f=14efb1dd-412f-4571-bfa1-3bcdacf999b5.pdf)

In `ZCHE_VIZITE_ONAY`, enter each report ID separately. The program rejects IDs longer than 18 digits before contacting SGK.

- For **Çalışmazlık bildirimi** (employer notification) and **Personelim değildir** (not my employee), enter the exclusive clinic cutoff in **Poliklinik tarihi şundan önce**. **Yerel TC filtresi (isteğe bağlı)** optionally narrows the first 100 open reports by exact national ID. The program checks the requested report IDs against that list. If any ID is missing, nothing is sent. Check the cutoff, the filter and any 100-row warning.
- For **Çalışmazlık bildirimi**, **İstirahatte çalıştı mı** (worked during leave) starts blank. Choose **0 ÇALIŞMADI** (did not work) or **1 ÇALIŞTI** (worked) as applicable.
- For **Bildirimi iptal et** (cancel notification), use the approved-report date range.

- **Test, hiçbir şey gönderme** (test, send nothing) is selected by default. Results may show `HAZIR` (ready), `ATLANDI` (skipped), `REDDEDILDI` (rejected) or `GONDERILDI` (sent) for a live action.
- Live actions require the `S_ICF` key `ZCHE_VIZITE_ONAY`. Confirm each report separately. Cancel stops the remaining reports. Live sending is blocked in background jobs and batch input.
- The date cannot be after today (`801`), after the report end (`802`), or before the clinic date (`803`). Cancellation can return `905` after payment. When a report has multiple notices, enter the ID of the one to cancel.

Previous version Notification selection screen (the cutoff and ID labels have since changed).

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
