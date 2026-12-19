# abap-sgk-vizite

[English](README.md) · [Türkçe](README.tr.md)

![SAP and SGK Vizite integration, reports and absence calendar](docs/img/vizite-cover.png)

Connect SAP to SGK Vizite to list incapacity reports, prepare absences in SAP HR, and manage employer notifications. SGK Vizite is the Turkish Social Security Institution’s service for 4/A incapacity reports and employer notifications.

[Read the project article on SAP Community](https://community.sap.com/t5/technology-blog-posts-by-members/connecting-sap-to-sgk-vizite-for-sick-leave-reports-and-employer/ba-p/14536561)

**Not tested with a live SGK employer account.** No SGK test account was available; the requests follow SGK's published WSDL.

SGK retired the direct national-ID report search. The List and Notification reports use one date-based open-report search per run and can filter the result locally by exact national ID. The cutoff is exclusive and the search covers at most the first 100 open reports. Closed reports are unavailable through this filter. SGK limits date searches to two per employer in a rolling 24 hours and enforces a minimum interval. Coordinate usage across the List, HR and Notification reports, including test runs. [SGK guide, pp. 1, 3, 7 and 14](https://e.sgk.gov.tr/Download/DownloadFile?d=bf271de4-fea9-4557-a460-957858589cf9&f=14efb1dd-412f-4571-bfa1-3bcdacf999b5.pdf).

Copy the `ZCHE_VIZITE_CORE` include into SE38, followed by `ZCHE_VIZITE_SETUP` and the reports you need. Activate each object. When upgrading an existing installation, coordinate activation of the changed include and both changed reports (`ZCHE_VIZITE` and `ZCHE_VIZITE_ONAY`) before running them. The project requires no custom Data Dictionary objects. The application text is Turkish. The English guide explains the Turkish screen labels.

## Where to start

| Your goal | Guide |
|---|---|
| Find out where the SGK user code and password come from | [Get the SGK credentials](WALKTHROUGH.md#kurulum) |
| Install and connect SAP | [Install the programs](WALKTHROUGH.md#2-install-the-programs-you-need) |
| List open reports, optionally filter them by national ID, or list approved reports | [List reports](WALKTHROUGH.md#raporlar) |
| Turn a report into an SAP HR absence | [Write to SAP HR](WALKTHROUGH.md#sap-hr) |
| Send or cancel an employer notification | [Employer notifications](WALKTHROUGH.md#bildirim) |
| See what was tested | [Validation](VALIDATION.md) |

## Setup screen

![Turkish setup fields and absence settings in A4H](docs/img/S02-kurulum.png)

For the earlier 0.1.1 source, all five objects were activated on A4H/001 and 68 distinct ABAP Unit tests passed on SAP_BASIS 816. The current change adds regression coverage, with SAP activation and ABAP Unit execution pending. The source targets SAP_BASIS 7.00 syntax and fits within 72 columns. SAP HR writes require a system with HR installed.

[Design](DESIGN.md) · [Changes](CHANGELOG.md) · [MIT](LICENSE)

The SAP and SGK names and logos belong to their respective owners. This independent project uses them to identify the two sides of the integration.
