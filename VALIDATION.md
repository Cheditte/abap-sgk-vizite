# Validation

[English](VALIDATION.md) · [Türkçe](VALIDATION.tr.md)

Test scope for the Turkish UI update (`e59386c`). The five objects were inspected and the four executable reports were tested on A4H/001 (SAP_BASIS 816).

| Check | Result |
|---|---|
| ABAP Unit | 66 distinct tests passed. SE38 processed 43 test methods for Setup, 40 for List, 44 for HR and 44 for Notifications. Each report includes 35 shared tests. |
| A4H activation | All five objects are active. An earlier activation recorded the POSIX regex warning for syntax kept for 7.00 compatibility. |
| Static checks | abaplint in v700 and `tools/chk700.py` reported zero findings. Source lines fit within 72 columns. |
| SM59 | The A4H review checked actions `I`/`M` of `RFC_MODIFY_HTTP_DEST_TO_EXT` and the SSL/port outputs of `RFC_READ_HTTP_DESTINATION`. Setup saved the project’s two type G destinations and TVARVC settings using synthetic credentials. |
| SAP HR in A4H | `T554S` was absent. `PA2001` writes and the `PA0770`/`T554T`/`PA0001` fields still need verification in an HR system. |
| SGK logon with synthetic credentials | The HTTPS call reached SGK and returned 105 (invalid credentials). The report displayed the error in Turkish and reported that it did not retry. |
| Live Vizite account | Live login, listing, read-and-close, notification and cancellation are untested. |
| SGK response format | Request and response shapes match SGK's WSDL (`ViziteGonder.wsdl`), including nillable array items. Date formats and time zones still need live verification. The parser accepts several forms. |
| `onaylIptal` | The SGK guide names only `medulaRaporId`; the WSDL also defines `bildirimId`. The request sends both. The live result is unverified. |
| SAP_BASIS 7.00 runtime | Static checks target 7.00 syntax. The reports were run on SAP_BASIS 816. |

The two independent reviews tracked closed findings in `b82e1e4`, `738e5cc` and `f69d7a9`.

## Screen evidence

| Evidence | Observation |
|---|---|
| [S01](docs/img/S01-se38.png) | SE38 shows all five objects active in $TMP. The image combines the relevant crops. |
| [S02](docs/img/S02-kurulum.png) | Turkish setup fields. A4H reported both ID sources as absent. |
| [S02 F4](docs/img/S02-f4.png) | F4 on the absence type returned `T554T ?` in the status bar. |
| [S03](docs/img/S03-goster.png) | Effective settings show `KURULUM` (setup) and `VARSAYILAN` (default). A4H reports that HR is absent. The synthetic username is masked. |
| [S04 Save](docs/img/S04-kaydet.png) · [SM59](docs/img/S04-sm59.png) | Setup confirms both destination records and TVARVC writes. SM59 shows only the two project destinations. |
| [S05](docs/img/S05-giris.png) | SGK rejects the synthetic sign-in with 105. |
| [S06 Liste](docs/img/S06-liste.png) · [HR](docs/img/S06-hr.png) · [Onay](docs/img/S06-onay.png) | Three selection screens. Test mode is selected for HR and notifications. The work-status dropdown starts blank and offers two options. |
| [S07](docs/img/S07-abap-unit.png) | SE38 status messages from the four ABAP Unit runs, combined from the relevant crops. |

Application fields and result text are in Turkish. Standard SAP GUI controls follow the logon language. The program titles in these A4H screenshots are still the English ones from the first install; the repository titles are Turkish.

[Back to the walkthrough](WALKTHROUGH.md)
