*&---------------------------------------------------------------------*
*& ZCHE_VIZITE: SGK Vizite raporlarini listeler
*& abap-sgk-vizite 0.1.0, https://github.com/Cheditte/abap-sgk-vizite
*& MIT License, Copyright (c) 2026 Ali Emre Altuntas
*&---------------------------------------------------------------------*
*& Kurulum: once include ZCHE_VIZITE_CORE, sonra SE38'de yeni bir
*& calistirilabilir program ZCHE_VIZITE; yapistirin, aktive edin.
*&
*& Acik raporlar: SGK, verilen tarihten once poliklinige gidilmis ilk
*& 100 acik raporu doner. Okunan rapor "okundu" diye kapatilmadikca
*& sonrakiler gorunmez. Kapatilan rapor tarih aramasinda (HR modulu
*& dahil) bir daha cikmaz; TC ile aramada cikar.
*& TC ile: bir calisanin raporlari.
*& Onayli raporlar: iki tarih arasinda bildirim yapilmis raporlar,
*& istenirse bildirim ayrintisiyla.
*& TC numaralari listede maskelidir; tam TC istege baglidir.
*&---------------------------------------------------------------------*
REPORT ZCHE_VIZITE LINE-SIZE 255.

TYPE-POOLS: ABAP, SLIS.

INCLUDE ZCHE_VIZITE_CORE.

SELECTION-SCREEN BEGIN OF BLOCK B_ACT WITH FRAME TITLE T_ACT.
PARAMETERS: R_OPEN RADIOBUTTON GROUP ACT DEFAULT 'X'
                   USER-COMMAND ACT,
            R_TCKN RADIOBUTTON GROUP ACT,
            R_APPR RADIOBUTTON GROUP ACT.
SELECTION-SCREEN END OF BLOCK B_ACT.

SELECTION-SCREEN BEGIN OF BLOCK B_SEL WITH FRAME TITLE T_SEL.
PARAMETERS: P_CUT TYPE D MODIF ID OPN.
SELECT-OPTIONS: S_POL FOR SY-DATUM MODIF ID OPN.
PARAMETERS: P_TCKN TYPE C LENGTH 11 MODIF ID TCK,
            P_AFROM TYPE D MODIF ID APR,
            P_ATO TYPE D MODIF ID APR,
            P_DET AS CHECKBOX MODIF ID APR.
SELECTION-SCREEN END OF BLOCK B_SEL.

SELECTION-SCREEN BEGIN OF BLOCK B_OUT WITH FRAME TITLE T_OUT.
PARAMETERS: P_FULL AS CHECKBOX,
            P_CLOSE AS CHECKBOX MODIF ID CLS.
SELECTION-SCREEN END OF BLOCK B_OUT.

SELECTION-SCREEN BEGIN OF BLOCK B_CON WITH FRAME TITLE T_CON.
PARAMETERS: P_DEST TYPE RFCDEST OBLIGATORY,
            P_KEY TYPE RFCDEST OBLIGATORY,
            P_USER TYPE C LENGTH 11,
            P_ISY TYPE C LENGTH 10,
            P_PASS TYPE C LENGTH 40 LOWER CASE.
SELECTION-SCREEN END OF BLOCK B_CON.

*----------------------------------------------------------------------*
* Liste mantigi (SGK'ya gitmez, test edilir)
*----------------------------------------------------------------------*
CLASS LCL_VIZITE_LIST DEFINITION FINAL.

  PUBLIC SECTION.

    TYPES: TY_DATES TYPE RANGE OF D.

    TYPES: BEGIN OF TY_LINE,
             TCKN        TYPE C LENGTH 11,
             NAME        TYPE C LENGTH 60,
             MEDULA_ID   TYPE C LENGTH 20,
             TAKIP_NO    TYPE C LENGTH 20,
             VAKA        TYPE C LENGTH 1,
             VAKA_TEXT   TYPE C LENGTH 30,
             POL_DATE    TYPE D,
             AYK_BEGIN   TYPE D,
             AYK_END     TYPE D,
             YAT_BEGIN   TYPE D,
             YAT_END     TYPE D,
             KONTROL     TYPE D,
             STATUS      TYPE C LENGTH 3,
             STATUS_TEXT TYPE C LENGTH 50,
             TESIS       TYPE C LENGTH 60,
             BILDIRIM_ID TYPE C LENGTH 20,
             CALISTI     TYPE C LENGTH 10,
             ODEME       TYPE C LENGTH 10,
             RESULT      TYPE C LENGTH 80,
           END OF TY_LINE,
           TY_LINES TYPE STANDARD TABLE OF TY_LINE
                    WITH DEFAULT KEY.

    CLASS-METHODS FILTER
      IMPORTING
        !IT_REPORTS       TYPE LIF_VIZITE=>TY_REPORTS
        !IT_POL           TYPE TY_DATES
      RETURNING
        VALUE(RT_REPORTS) TYPE LIF_VIZITE=>TY_REPORTS .
    CLASS-METHODS TO_LINES
      IMPORTING
        !IT_REPORTS     TYPE LIF_VIZITE=>TY_REPORTS
        !IV_FULL        TYPE ABAP_BOOL
      RETURNING
        VALUE(RT_LINES) TYPE TY_LINES .
    CLASS-METHODS LIMIT_HIT
      IMPORTING
        !IT_REPORTS   TYPE LIF_VIZITE=>TY_REPORTS
      RETURNING
        VALUE(RV_YES) TYPE ABAP_BOOL .
    " bos donerse kapatilabilir, dolu donerse neden kapatilamadigi
    CLASS-METHODS CLOSE_BLOCKER
      IMPORTING
        !IV_BATCH      TYPE ABAP_BOOL
        !IV_BINPT      TYPE ABAP_BOOL DEFAULT ABAP_FALSE
        !IV_AUTH       TYPE ABAP_BOOL
      RETURNING
        VALUE(RV_TEXT) TYPE STRING .
    CLASS-METHODS ADD_DETAIL
      IMPORTING
        !IT_DETAILS TYPE LIF_VIZITE=>TY_DETAILS
      CHANGING
        !CS_LINE    TYPE TY_LINE .

ENDCLASS.

CLASS LCL_VIZITE_LIST IMPLEMENTATION.

  METHOD FILTER.

    DATA: LS_REPORT TYPE LIF_VIZITE=>TY_REPORT.

    IF IT_POL IS INITIAL.

      RT_REPORTS = IT_REPORTS.
      RETURN.

    ENDIF.

    LOOP AT IT_REPORTS INTO LS_REPORT.

      IF LS_REPORT-POL_DATE IN IT_POL.

        APPEND LS_REPORT TO RT_REPORTS.

      ENDIF.

      CLEAR: LS_REPORT.

    ENDLOOP.

  ENDMETHOD.

  METHOD TO_LINES.

    DATA: LS_REPORT TYPE LIF_VIZITE=>TY_REPORT,
          LS_LINE   TYPE TY_LINE.

    DATA: LV_TEXT TYPE STRING.

    LOOP AT IT_REPORTS INTO LS_REPORT.

      CLEAR LS_LINE.

      IF IV_FULL EQ ABAP_TRUE.

        LS_LINE-TCKN = LS_REPORT-TCKN.

      ELSE.

        LV_TEXT = LCL_VIZITE_UTIL=>MASK_TCKN( LS_REPORT-TCKN ).
        LS_LINE-TCKN = LV_TEXT.

      ENDIF.

      CONCATENATE LS_REPORT-AD LS_REPORT-SOYAD INTO LS_LINE-NAME
                  SEPARATED BY SPACE.
      LS_LINE-MEDULA_ID = LS_REPORT-MEDULA_ID.
      LS_LINE-TAKIP_NO = LS_REPORT-TAKIP_NO.
      LS_LINE-VAKA = LS_REPORT-VAKA.
      LS_LINE-VAKA_TEXT = LS_REPORT-VAKA_TEXT.
      LS_LINE-POL_DATE = LS_REPORT-POL_DATE.
      LS_LINE-AYK_BEGIN = LS_REPORT-AYK_BEGIN.
      LS_LINE-AYK_END = LS_REPORT-AYK_END.
      LS_LINE-YAT_BEGIN = LS_REPORT-YAT_BEGIN.
      LS_LINE-YAT_END = LS_REPORT-YAT_END.
      LS_LINE-KONTROL = LS_REPORT-KONTROL_DATE.
      LS_LINE-STATUS = LS_REPORT-STATUS.
      LV_TEXT = LCL_VIZITE_UTIL=>STATUS_TEXT( LS_REPORT-STATUS ).
      LS_LINE-STATUS_TEXT = LV_TEXT.
      LS_LINE-TESIS = LS_REPORT-TESIS.

      APPEND LS_LINE TO RT_LINES.

      CLEAR: LS_REPORT.

    ENDLOOP.

    CLEAR: LS_REPORT, LS_LINE.

  ENDMETHOD.

  METHOD LIMIT_HIT.

    IF LINES( IT_REPORTS ) GE LIF_VIZITE=>MAX_ROWS.

      RV_YES = ABAP_TRUE.

    ENDIF.

  ENDMETHOD.

  METHOD CLOSE_BLOCKER.

    IF IV_AUTH EQ ABAP_FALSE.

      RV_TEXT = LCL_VIZITE_TEXT=>GET( IV_KEY = 'NO_AUTH'
                                      IV_1   = LIF_VIZITE=>AUTH_CLOSE ).

    ELSEIF IV_BATCH EQ ABAP_TRUE OR IV_BINPT EQ ABAP_TRUE.

      RV_TEXT = LCL_VIZITE_TEXT=>PICK(
        IV_EN = `Closing needs a confirmation; not in a job`
        IV_TR = `Kapatma onay ister; arka planda yapılmaz` ).

    ENDIF.

  ENDMETHOD.

  METHOD ADD_DETAIL.

    DATA: LS_DETAIL TYPE LIF_VIZITE=>TY_DETAIL.

    DATA: LV_LINES TYPE I.

    " son bildirim gosterilir
    LV_LINES = LINES( IT_DETAILS ).

    IF LV_LINES EQ 0.

      RETURN.

    ENDIF.

    CLEAR LS_DETAIL.

    READ TABLE IT_DETAILS
         INTO LS_DETAIL
         INDEX LV_LINES.

    CS_LINE-BILDIRIM_ID = LS_DETAIL-BILDIRIM_ID.
    CS_LINE-CALISTI = LS_DETAIL-CALISTI.
    CS_LINE-ODEME = LS_DETAIL-ODEME.

  ENDMETHOD.

ENDCLASS.

DATA: GT_LINES TYPE LCL_VIZITE_LIST=>TY_LINES.

DATA: GV_CONF    TYPE STRING,
      GV_KEY_INI TYPE RFCDEST.

INITIALIZATION.

  " kurulumdaki (ZCHE_VIZITE_SETUP) degerler; ekran ve varyant ezer
  GV_CONF = LCL_VIZITE_CONFIG=>GET( LCL_VIZITE_CONFIG=>NAME-LANGU ).
  LCL_VIZITE_TEXT=>SET_LANGU( GV_CONF ).
  GV_CONF = LCL_VIZITE_CONFIG=>GET(
              IV_NAME    = LCL_VIZITE_CONFIG=>NAME-DEST
              IV_DEFAULT = LIF_VIZITE=>DEFAULT_DESTINATION ).
  P_DEST = GV_CONF.
  P_KEY = LCL_VIZITE_CONFIG=>KEY_DEST( ).
  GV_KEY_INI = P_KEY.

  PERFORM SET_TEXTS.
  P_CUT = SY-DATUM + 1.
  P_ATO = SY-DATUM.
  P_AFROM = SY-DATUM - 30.

AT SELECTION-SCREEN OUTPUT.

  PERFORM SET_SCREEN.

AT SELECTION-SCREEN.

  PERFORM CHECK_SCREEN.

START-OF-SELECTION.

  PERFORM MAIN.

*&---------------------------------------------------------------------*
*&      Form  MAIN
*&---------------------------------------------------------------------*
FORM MAIN.

  DATA: LO_CLIENT TYPE REF TO LCL_VIZITE_CLIENT,
        LO_ERROR  TYPE REF TO LCX_VIZITE.

  DATA: LT_REPORTS TYPE LIF_VIZITE=>TY_REPORTS,
        LT_ALL     TYPE LIF_VIZITE=>TY_REPORTS,
        LT_POL     TYPE LCL_VIZITE_LIST=>TY_DATES,
        LT_DETAILS TYPE LIF_VIZITE=>TY_DETAILS.

  DATA: LS_SCREEN TYPE LIF_VIZITE=>TY_CREDENTIALS,
        LS_POL    LIKE LINE OF LT_POL.

  DATA: LV_TEXT  TYPE STRING,
        LV_TCKN  TYPE STRING,
        LV_FULL  TYPE ABAP_BOOL,
        LV_LIMIT TYPE ABAP_BOOL.

  FIELD-SYMBOLS: <LS_LINE> TYPE LCL_VIZITE_LIST=>TY_LINE.

  LS_SCREEN-USER = P_USER.
  LS_SCREEN-WORKPLACE = P_ISY.
  " arka planda ekran sifresi kullanilmaz, yalniz SM59
  IF SY-BATCH EQ ABAP_FALSE.

    LS_SCREEN-PASSWORD = P_PASS.

  ENDIF.

  CONDENSE: LS_SCREEN-USER, LS_SCREEN-WORKPLACE.

  " isyeri yazildiysa ve kasa hedefi elle degismediyse kurulumdaki
  " isyerinin kasa hedefi
  IF P_ISY IS NOT INITIAL AND P_KEY EQ GV_KEY_INI.

    P_KEY = LCL_VIZITE_CONFIG=>KEY_DEST( P_ISY ).

  ENDIF.

  " kurulumda olmayan isyeri: baska isyerinin sifresi kullanilmaz
  IF P_KEY IS INITIAL.

    LV_TEXT = LCL_VIZITE_TEXT=>PICK(
      IV_EN = `Workplace not in ZCHE_VIZITE_SETUP; enter it there`
      IV_TR = `İşyeri ZCHE_VIZITE_SETUP'ta yok; önce orada girin` ).
    MESSAGE LV_TEXT TYPE 'S' DISPLAY LIKE 'E'.
    RETURN.

  ENDIF.

  CREATE OBJECT LO_CLIENT
    EXPORTING
      IV_DESTINATION     = P_DEST
      IV_KEY_DESTINATION = P_KEY
      IS_SCREEN          = LS_SCREEN.

  CLEAR: LS_SCREEN, P_PASS.

  LOOP AT S_POL INTO LS_POL.

    APPEND LS_POL TO LT_POL.

  ENDLOOP.

  CLEAR: LS_POL.

  TRY.

      IF R_OPEN EQ ABAP_TRUE.

        LT_ALL = LO_CLIENT->SEARCH_BY_DATE( P_CUT ).
        LV_LIMIT = LCL_VIZITE_LIST=>LIMIT_HIT( LT_ALL ).
        LT_REPORTS = LCL_VIZITE_LIST=>FILTER( IT_REPORTS = LT_ALL
                                              IT_POL     = LT_POL ).

      ELSEIF R_TCKN EQ ABAP_TRUE.

        LV_TCKN = P_TCKN.
        LT_REPORTS = LO_CLIENT->SEARCH_BY_TCKN( LV_TCKN ).

      ELSE.

        LT_REPORTS = LO_CLIENT->APPROVED( IV_FROM = P_AFROM
                                          IV_TO   = P_ATO ).

      ENDIF.

    CATCH LCX_VIZITE INTO LO_ERROR.

      LV_TEXT = LO_ERROR->GET_TEXT( ).
      MESSAGE LV_TEXT TYPE 'S' DISPLAY LIKE 'E'.
      RETURN.

  ENDTRY.

  " tam TC yalniz kurulum izin verdiyse
  GV_CONF = LCL_VIZITE_CONFIG=>GET( LCL_VIZITE_CONFIG=>NAME-FULL_TC ).

  IF GV_CONF EQ 'X'.

    LV_FULL = P_FULL.

  ENDIF.

  GT_LINES = LCL_VIZITE_LIST=>TO_LINES( IT_REPORTS = LT_REPORTS
                                        IV_FULL    = LV_FULL ).

  IF R_APPR EQ ABAP_TRUE AND P_DET EQ ABAP_TRUE.

    LOOP AT GT_LINES ASSIGNING <LS_LINE>.

      TRY.

          LT_DETAILS = LO_CLIENT->APPROVED_DETAIL(
                         <LS_LINE>-MEDULA_ID ).

          CALL METHOD LCL_VIZITE_LIST=>ADD_DETAIL
            EXPORTING
              IT_DETAILS = LT_DETAILS
            CHANGING
              CS_LINE    = <LS_LINE>.

        CATCH LCX_VIZITE INTO LO_ERROR.

          <LS_LINE>-RESULT = LO_ERROR->GET_TEXT( ).

      ENDTRY.

    ENDLOOP.

    UNASSIGN <LS_LINE>.

  ENDIF.

  IF P_CLOSE EQ ABAP_TRUE AND R_APPR EQ ABAP_FALSE.

    PERFORM CLOSE_REPORTS USING LO_CLIENT.

  ENDIF.

  IF LV_LIMIT EQ ABAP_TRUE.

    LV_TEXT = LCL_VIZITE_TEXT=>PICK(
      IV_EN = `SGK returns at most 100 reports; close the read ones`
      IV_TR = `SGK en çok 100 rapor döndürür; okunanları kapatın` ).
    MESSAGE LV_TEXT TYPE 'I'.

  ENDIF.

  PERFORM SHOW.

ENDFORM.

*&---------------------------------------------------------------------*
*&      Form  CHECK_SCREEN
*&---------------------------------------------------------------------*
FORM CHECK_SCREEN.

  DATA: LV_TEXT TYPE STRING,
        LV_YES  TYPE ABAP_BOOL.

  " sifre varyanta yazilmasin
  IF SY-UCOMM EQ 'SPOS'.

    CLEAR P_PASS.
    RETURN.

  ENDIF.

  " ekrandan sifre arka plan isinin varyantina yazilmasin
  IF SY-UCOMM EQ 'SJOB' AND P_PASS IS NOT INITIAL.

    LV_TEXT = LCL_VIZITE_TEXT=>PICK(
      IV_EN = `Background jobs read the password from SM59 only`
      IV_TR = `Arka plan işi şifreyi yalnız SM59'dan okur` ).
    MESSAGE LV_TEXT TYPE 'E'.

  ENDIF.

  IF SY-UCOMM NE 'ONLI' AND SY-UCOMM NE 'PRIN'
     AND SY-UCOMM NE 'SJOB'.

    RETURN.

  ENDIF.

  IF R_OPEN EQ ABAP_TRUE AND P_CUT IS INITIAL.

    MESSAGE E055(00).

  ENDIF.

  IF R_APPR EQ ABAP_TRUE AND ( P_AFROM IS INITIAL OR P_ATO IS INITIAL ).

    MESSAGE E055(00).

  ENDIF.

  IF R_TCKN EQ ABAP_TRUE.

    LV_YES = LCL_VIZITE_UTIL=>IS_VALID_TCKN( P_TCKN ).

    IF LV_YES EQ ABAP_FALSE.

      LV_TEXT = LCL_VIZITE_TEXT=>PICK(
        IV_EN = `Not a valid TC identity number`
        IV_TR = `Geçerli bir TC kimlik numarası değil` ).
      MESSAGE LV_TEXT TYPE 'E'.

    ENDIF.

  ENDIF.

  IF R_APPR EQ ABAP_TRUE AND P_AFROM GT P_ATO.

    LV_TEXT = LCL_VIZITE_TEXT=>PICK(
      IV_EN = `The start date is after the end date`
      IV_TR = `Başlangıç tarihi bitişten sonra` ).
    MESSAGE LV_TEXT TYPE 'E'.

  ENDIF.

ENDFORM.

*&---------------------------------------------------------------------*
*&      Form  CLOSE_REPORTS
*&---------------------------------------------------------------------*
FORM CLOSE_REPORTS USING IO_CLIENT TYPE REF TO LCL_VIZITE_CLIENT.

  DATA: LO_ERROR TYPE REF TO LCX_VIZITE.

  DATA: LS_ANSWER TYPE LIF_VIZITE=>TY_ANSWER.

  DATA: LV_TEXT   TYPE STRING,
        LV_PART   TYPE STRING,
        LV_IDS    TYPE STRING,
        LV_BATCH  TYPE ABAP_BOOL,
        LV_BINPT  TYPE ABAP_BOOL,
        LV_AUTH   TYPE ABAP_BOOL,
        LV_COUNT  TYPE STRING,
        LV_ANSWER TYPE C LENGTH 1,
        LV_QUEST  TYPE C LENGTH 400.

  FIELD-SYMBOLS: <LS_LINE> TYPE LCL_VIZITE_LIST=>TY_LINE.

  IF GT_LINES IS INITIAL.

    RETURN.

  ENDIF.

  LV_BATCH = SY-BATCH.
  LV_AUTH = IO_CLIENT->HAS_AUTHORITY( LIF_VIZITE=>AUTH_CLOSE ).
  LV_BINPT = SY-BINPT.
  LV_TEXT = LCL_VIZITE_LIST=>CLOSE_BLOCKER( IV_BATCH = LV_BATCH
                                            IV_BINPT = LV_BINPT
                                            IV_AUTH  = LV_AUTH ).

  IF LV_TEXT IS NOT INITIAL.

    MESSAGE LV_TEXT TYPE 'S' DISPLAY LIKE 'E'.
    RETURN.

  ENDIF.

  LV_COUNT = LINES( GT_LINES ).
  CONDENSE LV_COUNT.

  LV_TEXT = LCL_VIZITE_TEXT=>PICK(
    IV_EN = `&1 reports will be marked as read at SGK. A closed report`
    IV_TR = `&1 rapor SGK'da okundu olarak kapatılacak. Kapatılan` ).
  LV_PART = LCL_VIZITE_TEXT=>PICK(
    IV_EN = ` no longer appears in the date search, also`
    IV_TR = ` rapor tarih aramasında, HR modülünde de,` ).
  CONCATENATE LV_TEXT LV_PART INTO LV_TEXT.
  REPLACE '&1' IN LV_TEXT WITH LV_COUNT.
  LV_QUEST = LV_TEXT.

  LV_TEXT = LCL_VIZITE_TEXT=>PICK(
    IV_EN = ` not in the HR module. Close them?`
    IV_TR = ` bir daha görünmez. Kapatılsın mı?` ).

  " kapatilacak raporlar: ilk 8 rapor id, sonra ALV'de hepsi
  LOOP AT GT_LINES ASSIGNING <LS_LINE> TO 8.

    CONCATENATE LV_IDS <LS_LINE>-MEDULA_ID INTO LV_IDS
                SEPARATED BY SPACE.

  ENDLOOP.

  UNASSIGN <LS_LINE>.

  IF LINES( GT_LINES ) GT 8.

    CONCATENATE LV_IDS ` ...` INTO LV_IDS.

  ENDIF.

  CONCATENATE LV_QUEST ` (` LV_IDS `)` LV_TEXT INTO LV_QUEST.

  CALL FUNCTION 'POPUP_TO_CONFIRM'
    EXPORTING
      TITLEBAR              = 'Vizite'
      TEXT_QUESTION         = LV_QUEST
      DEFAULT_BUTTON        = '2'
      DISPLAY_CANCEL_BUTTON = SPACE
    IMPORTING
      ANSWER                = LV_ANSWER
    EXCEPTIONS
      TEXT_NOT_FOUND        = 1
      OTHERS                = 2.
  IF SY-SUBRC NE 0 OR LV_ANSWER NE '1'.

    RETURN.

  ENDIF.

  LOOP AT GT_LINES ASSIGNING <LS_LINE>.

    TRY.

        LS_ANSWER = IO_CLIENT->CLOSE_REPORT( <LS_LINE>-MEDULA_ID ).
        CONCATENATE 'SGK' LS_ANSWER-CODE LS_ANSWER-MESSAGE
                    INTO <LS_LINE>-RESULT SEPARATED BY SPACE.

      CATCH LCX_VIZITE INTO LO_ERROR.

        <LS_LINE>-RESULT = LO_ERROR->GET_TEXT( ).

    ENDTRY.

    CLEAR: LS_ANSWER.

  ENDLOOP.

  UNASSIGN <LS_LINE>.

ENDFORM.

*&---------------------------------------------------------------------*
*&      Form  SHOW
*&---------------------------------------------------------------------*
FORM SHOW.

  DATA: LT_FIELDCAT TYPE SLIS_T_FIELDCAT_ALV.

  DATA: LS_LAYOUT TYPE SLIS_LAYOUT_ALV.

  PERFORM ADD_FIELD USING: 'TCKN' 'TC' 'TC kimlik no'
                           CHANGING LT_FIELDCAT,
                           'NAME' 'Name' 'Ad soyad'
                           CHANGING LT_FIELDCAT,
                           'MEDULA_ID' 'Report ID' 'Rapor id'
                           CHANGING LT_FIELDCAT,
                           'TAKIP_NO' 'Tracking no' 'Takip no'
                           CHANGING LT_FIELDCAT,
                           'VAKA' 'Case' 'Vaka'
                           CHANGING LT_FIELDCAT,
                           'VAKA_TEXT' 'Case name' 'Vaka adı'
                           CHANGING LT_FIELDCAT,
                           'POL_DATE' 'Clinic date' 'Poliklinik'
                           CHANGING LT_FIELDCAT,
                           'AYK_BEGIN' 'Outpatient from'
                           'Ayakta başlama'
                           CHANGING LT_FIELDCAT,
                           'AYK_END' 'Outpatient to' 'Ayakta bitiş'
                           CHANGING LT_FIELDCAT,
                           'YAT_BEGIN' 'Inpatient from'
                           'Yatarak başlama'
                           CHANGING LT_FIELDCAT,
                           'YAT_END' 'Inpatient to' 'Yatarak bitiş'
                           CHANGING LT_FIELDCAT,
                           'KONTROL' 'Back to work check'
                           'İş başı kontrol'
                           CHANGING LT_FIELDCAT,
                           'STATUS' 'Status' 'Durum'
                           CHANGING LT_FIELDCAT,
                           'STATUS_TEXT' 'Status text' 'Durum adı'
                           CHANGING LT_FIELDCAT,
                           'TESIS' 'Facility' 'Tesis'
                           CHANGING LT_FIELDCAT.

  IF R_APPR EQ ABAP_TRUE AND P_DET EQ ABAP_TRUE.

    PERFORM ADD_FIELD USING: 'BILDIRIM_ID' 'Notice ID' 'Bildirim id'
                             CHANGING LT_FIELDCAT,
                             'CALISTI' 'Worked' 'Çalıştı mı'
                             CHANGING LT_FIELDCAT,
                             'ODEME' 'Paid' 'Ödeme çıktı mı'
                             CHANGING LT_FIELDCAT.

  ENDIF.

  PERFORM ADD_FIELD USING 'RESULT' 'Result' 'Sonuç'
                    CHANGING LT_FIELDCAT.

  LS_LAYOUT-COLWIDTH_OPTIMIZE = ABAP_TRUE.
  LS_LAYOUT-ZEBRA = ABAP_TRUE.

  CALL FUNCTION 'REUSE_ALV_GRID_DISPLAY'
    EXPORTING
      I_CALLBACK_PROGRAM = SY-REPID
      IS_LAYOUT          = LS_LAYOUT
      IT_FIELDCAT        = LT_FIELDCAT
    TABLES
      T_OUTTAB           = GT_LINES
    EXCEPTIONS
      PROGRAM_ERROR      = 1
      OTHERS             = 2.
  IF SY-SUBRC NE 0.

    MESSAGE ID SY-MSGID TYPE 'S' NUMBER SY-MSGNO
            WITH SY-MSGV1 SY-MSGV2 SY-MSGV3 SY-MSGV4
            DISPLAY LIKE 'E'.

  ENDIF.

ENDFORM.

*&---------------------------------------------------------------------*
*&      Form  ADD_FIELD
*&---------------------------------------------------------------------*
FORM ADD_FIELD USING IV_NAME TYPE CSEQUENCE
                     IV_EN   TYPE CSEQUENCE
                     IV_TR   TYPE CSEQUENCE
               CHANGING CT_FIELDCAT TYPE SLIS_T_FIELDCAT_ALV.

  DATA: LS_FIELD TYPE SLIS_FIELDCAT_ALV.

  DATA: LV_TEXT TYPE STRING.

  LV_TEXT = LCL_VIZITE_TEXT=>PICK( IV_EN = IV_EN
                                   IV_TR = IV_TR ).

  LS_FIELD-FIELDNAME = IV_NAME.
  LS_FIELD-TABNAME = 'GT_LINES'.
  LS_FIELD-SELTEXT_S = LV_TEXT.
  LS_FIELD-SELTEXT_M = LV_TEXT.
  LS_FIELD-SELTEXT_L = LV_TEXT.
  LS_FIELD-REPTEXT_DDIC = LV_TEXT.

  CASE IV_NAME.

    WHEN 'POL_DATE' OR 'AYK_BEGIN' OR 'AYK_END' OR 'YAT_BEGIN'
         OR 'YAT_END' OR 'KONTROL'.

      LS_FIELD-INTTYPE = 'D'.
      LS_FIELD-DATATYPE = 'DATS'.
      LS_FIELD-OUTPUTLEN = 10.

    WHEN OTHERS.

      LS_FIELD-INTTYPE = 'C'.

  ENDCASE.

  APPEND LS_FIELD TO CT_FIELDCAT.

ENDFORM.

*&---------------------------------------------------------------------*
*&      Form  SET_SCREEN
*&---------------------------------------------------------------------*
FORM SET_SCREEN.

  DATA: LV_FULLOK TYPE STRING.

  LV_FULLOK = LCL_VIZITE_CONFIG=>GET( LCL_VIZITE_CONFIG=>NAME-FULL_TC ).

  LOOP AT SCREEN.

    CASE SCREEN-GROUP1.

      WHEN 'OPN'.

        IF R_OPEN EQ ABAP_FALSE.

          SCREEN-ACTIVE = '0'.

        ENDIF.

      WHEN 'TCK'.

        IF R_TCKN EQ ABAP_FALSE.

          SCREEN-ACTIVE = '0'.

        ENDIF.

      WHEN 'APR'.

        IF R_APPR EQ ABAP_FALSE.

          SCREEN-ACTIVE = '0'.

        ENDIF.

      WHEN 'CLS'.

        IF R_APPR EQ ABAP_TRUE.

          SCREEN-ACTIVE = '0'.

        ENDIF.

      WHEN OTHERS.

    ENDCASE.

    IF SCREEN-NAME EQ 'P_PASS'.

      SCREEN-INVISIBLE = '1'.

    ENDIF.

    IF SCREEN-NAME CS 'P_FULL' AND LV_FULLOK NE 'X'.

      SCREEN-ACTIVE = '0'.

    ENDIF.

    MODIFY SCREEN.

  ENDLOOP.

ENDFORM.

*&---------------------------------------------------------------------*
*&      Form  SET_TEXTS
*&---------------------------------------------------------------------*
FORM SET_TEXTS.

  DATA: LT_TEXTS TYPE STANDARD TABLE OF RSSELTEXTS.

  T_ACT = LCL_VIZITE_TEXT=>PICK( IV_EN = 'What to list'
                                 IV_TR = 'Ne listelensin' ).
  T_SEL = LCL_VIZITE_TEXT=>PICK( IV_EN = 'Selection'
                                 IV_TR = 'Seçim' ).
  T_OUT = LCL_VIZITE_TEXT=>PICK( IV_EN = 'Output'
                                 IV_TR = 'Çıktı' ).
  T_CON = LCL_VIZITE_TEXT=>PICK(
            IV_EN = 'SGK connection (SM59 or typed here)'
            IV_TR = 'SGK bağlantısı (SM59 ya da buradan)' ).

  PERFORM ADD_TEXT USING:
    'R_OPEN' 'P' 'Open reports' 'Açık raporlar' CHANGING LT_TEXTS,
    'R_TCKN' 'P' 'Reports of one employee' 'TC ile raporlar'
             CHANGING LT_TEXTS,
    'R_APPR' 'P' 'Approved reports' 'Onaylı raporlar'
             CHANGING LT_TEXTS,
    'P_CUT' 'P' 'Clinic date before' 'Poliklinik tarihi şundan önce'
            CHANGING LT_TEXTS,
    'S_POL' 'S' 'Clinic date' 'Poliklinik tarihi' CHANGING LT_TEXTS,
    'P_TCKN' 'P' 'TC identity number' 'TC kimlik no'
             CHANGING LT_TEXTS,
    'P_AFROM' 'P' 'Approved from' 'Onay tarihi başlangıç'
              CHANGING LT_TEXTS,
    'P_ATO' 'P' 'Approved to' 'Onay tarihi bitiş' CHANGING LT_TEXTS,
    'P_DET' 'P' 'With notice details' 'Bildirim ayrıntısıyla'
            CHANGING LT_TEXTS,
    'P_FULL' 'P' 'Show full TC numbers' 'Tam TC göster'
             CHANGING LT_TEXTS,
    'P_CLOSE' 'P' 'Mark as read at SGK' 'SGK''da okundu kapat'
              CHANGING LT_TEXTS,
    'P_DEST' 'P' 'SM59 SGK destination' 'SM59 SGK hedefi'
             CHANGING LT_TEXTS,
    'P_KEY' 'P' 'SM59 key destination' 'SM59 kasa hedefi'
            CHANGING LT_TEXTS,
    'P_USER' 'P' 'User (else from key)' 'Kullanıcı (boşsa kasadan)'
             CHANGING LT_TEXTS,
    'P_ISY' 'P' 'Workplace code (else key)'
            'İşyeri kodu (boşsa kasadan)' CHANGING LT_TEXTS,
    'P_PASS' 'P' 'Password (else from key)' 'Şifre (boşsa kasadan)'
             CHANGING LT_TEXTS.

  CALL FUNCTION 'SELECTION_TEXTS_MODIFY'
    EXPORTING
      PROGRAM  = SY-REPID
    TABLES
      SELTEXTS = LT_TEXTS
    EXCEPTIONS
      OTHERS   = 1.
  IF SY-SUBRC NE 0.

    " olmazsa ekranda alan adlari gorunur, baska bir sey degismez
    RETURN.

  ENDIF.

ENDFORM.

*&---------------------------------------------------------------------*
*&      Form  ADD_TEXT
*&---------------------------------------------------------------------*
FORM ADD_TEXT USING IV_NAME TYPE CSEQUENCE
                    IV_KIND TYPE CSEQUENCE
                    IV_EN   TYPE CSEQUENCE
                    IV_TR   TYPE CSEQUENCE
              CHANGING CT_TEXTS TYPE STANDARD TABLE.

  DATA: LS_TEXT TYPE RSSELTEXTS.

  LS_TEXT-NAME = IV_NAME.
  LS_TEXT-KIND = IV_KIND.
  LS_TEXT-TEXT = LCL_VIZITE_TEXT=>PICK( IV_EN = IV_EN
                                        IV_TR = IV_TR ).
  APPEND LS_TEXT TO CT_TEXTS.

ENDFORM.

*----------------------------------------------------------------------*
* Testler
*----------------------------------------------------------------------*
CLASS LTC_LIST DEFINITION FINAL FOR TESTING.
  "#AU Risk_Level Harmless
  "#AU Duration Short

  PRIVATE SECTION.

    METHODS FILTERS_BY_CLINIC_DATE FOR TESTING.
    METHODS MASKS_UNLESS_FULL FOR TESTING.
    METHODS LIMIT_AT_100 FOR TESTING.
    METHODS CLOSE_NEEDS_AUTH_AND_GUI FOR TESTING.
    METHODS LAST_DETAIL FOR TESTING.

    METHODS REPORTS
      RETURNING
        VALUE(RT_REPORTS) TYPE LIF_VIZITE=>TY_REPORTS .

ENDCLASS.

CLASS LTC_LIST IMPLEMENTATION.

  METHOD REPORTS.

    DATA: LS_REPORT TYPE LIF_VIZITE=>TY_REPORT.

    LS_REPORT-TCKN = '10000000146'.
    LS_REPORT-AD = 'AYSE'.
    LS_REPORT-SOYAD = 'DENEME'.
    LS_REPORT-POL_DATE = '20261101'.
    LS_REPORT-STATUS = '1'.
    APPEND LS_REPORT TO RT_REPORTS.

    LS_REPORT-TCKN = '22222222220'.
    LS_REPORT-POL_DATE = '20261115'.
    APPEND LS_REPORT TO RT_REPORTS.

    LS_REPORT-TCKN = '11111111110'.
    LS_REPORT-POL_DATE = '20261020'.
    APPEND LS_REPORT TO RT_REPORTS.

  ENDMETHOD.

  METHOD FILTERS_BY_CLINIC_DATE.

    DATA: LT_REPORTS TYPE LIF_VIZITE=>TY_REPORTS,
          LT_ALL     TYPE LIF_VIZITE=>TY_REPORTS,
          LT_POL     TYPE LCL_VIZITE_LIST=>TY_DATES.

    DATA: LS_POL LIKE LINE OF LT_POL.

    DATA: LV_LINES TYPE I.

    LT_ALL = REPORTS( ).

    LS_POL-SIGN = 'I'.
    LS_POL-OPTION = 'BT'.
    LS_POL-LOW = '20261101'.
    LS_POL-HIGH = '20261130'.
    APPEND LS_POL TO LT_POL.

    LT_REPORTS = LCL_VIZITE_LIST=>FILTER( IT_REPORTS = LT_ALL
                                          IT_POL     = LT_POL ).

    LV_LINES = LINES( LT_REPORTS ).
    CL_AUNIT_ASSERT=>ASSERT_EQUALS( ACT = LV_LINES
                                    EXP = 2 ).

    CLEAR LT_POL.

    LT_REPORTS = LCL_VIZITE_LIST=>FILTER( IT_REPORTS = LT_ALL
                                          IT_POL     = LT_POL ).

    LV_LINES = LINES( LT_REPORTS ).
    CL_AUNIT_ASSERT=>ASSERT_EQUALS( ACT = LV_LINES
                                    EXP = 3 ).

  ENDMETHOD.

  METHOD MASKS_UNLESS_FULL.

    DATA: LT_ALL   TYPE LIF_VIZITE=>TY_REPORTS,
          LT_LINES TYPE LCL_VIZITE_LIST=>TY_LINES.

    DATA: LS_LINE TYPE LCL_VIZITE_LIST=>TY_LINE.

    LT_ALL = REPORTS( ).

    LT_LINES = LCL_VIZITE_LIST=>TO_LINES( IT_REPORTS = LT_ALL
                                          IV_FULL    = ABAP_FALSE ).

    READ TABLE LT_LINES
         INTO LS_LINE
         INDEX 1.

    CL_AUNIT_ASSERT=>ASSERT_EQUALS( ACT = LS_LINE-TCKN
                                    EXP = '100******46' ).
    CL_AUNIT_ASSERT=>ASSERT_EQUALS( ACT = LS_LINE-NAME
                                    EXP = 'AYSE DENEME' ).

    LT_LINES = LCL_VIZITE_LIST=>TO_LINES( IT_REPORTS = LT_ALL
                                          IV_FULL    = ABAP_TRUE ).

    CLEAR LS_LINE.

    READ TABLE LT_LINES
         INTO LS_LINE
         INDEX 1.

    CL_AUNIT_ASSERT=>ASSERT_EQUALS( ACT = LS_LINE-TCKN
                                    EXP = '10000000146' ).

  ENDMETHOD.

  METHOD LIMIT_AT_100.

    DATA: LT_ALL TYPE LIF_VIZITE=>TY_REPORTS.

    DATA: LS_REPORT TYPE LIF_VIZITE=>TY_REPORT.

    DATA: LV_YES TYPE ABAP_BOOL.

    DO 99 TIMES.

      APPEND LS_REPORT TO LT_ALL.

    ENDDO.

    LV_YES = LCL_VIZITE_LIST=>LIMIT_HIT( LT_ALL ).
    CL_AUNIT_ASSERT=>ASSERT_EQUALS( ACT = LV_YES
                                    EXP = ABAP_FALSE ).

    APPEND LS_REPORT TO LT_ALL.

    LV_YES = LCL_VIZITE_LIST=>LIMIT_HIT( LT_ALL ).
    CL_AUNIT_ASSERT=>ASSERT_EQUALS( ACT = LV_YES
                                    EXP = ABAP_TRUE ).

  ENDMETHOD.

  METHOD CLOSE_NEEDS_AUTH_AND_GUI.

    DATA: LV_TEXT TYPE STRING.

    LV_TEXT = LCL_VIZITE_LIST=>CLOSE_BLOCKER( IV_BATCH = ABAP_FALSE
                                              IV_AUTH  = ABAP_FALSE ).
    CL_AUNIT_ASSERT=>ASSERT_CHAR_CP( ACT = LV_TEXT
                                     EXP = '*ZCHE_VIZITE_CLOSE*' ).

    LV_TEXT = LCL_VIZITE_LIST=>CLOSE_BLOCKER( IV_BATCH = ABAP_TRUE
                                              IV_AUTH  = ABAP_TRUE ).
    IF LV_TEXT IS INITIAL.

      CL_AUNIT_ASSERT=>FAIL( MSG = 'batch must not close' ).

    ENDIF.

    LV_TEXT = LCL_VIZITE_LIST=>CLOSE_BLOCKER( IV_BATCH = ABAP_FALSE
                                              IV_BINPT = ABAP_TRUE
                                              IV_AUTH  = ABAP_TRUE ).
    IF LV_TEXT IS INITIAL.

      CL_AUNIT_ASSERT=>FAIL( MSG = 'batch input must not close' ).

    ENDIF.

    LV_TEXT = LCL_VIZITE_LIST=>CLOSE_BLOCKER( IV_BATCH = ABAP_FALSE
                                              IV_AUTH  = ABAP_TRUE ).
    CL_AUNIT_ASSERT=>ASSERT_INITIAL( LV_TEXT ).

  ENDMETHOD.

  METHOD LAST_DETAIL.

    DATA: LT_DETAILS TYPE LIF_VIZITE=>TY_DETAILS.

    DATA: LS_DETAIL TYPE LIF_VIZITE=>TY_DETAIL,
          LS_LINE   TYPE LCL_VIZITE_LIST=>TY_LINE.

    LS_DETAIL-BILDIRIM_ID = '11'.
    APPEND LS_DETAIL TO LT_DETAILS.
    LS_DETAIL-BILDIRIM_ID = '12'.
    LS_DETAIL-ODEME = 'H'.
    APPEND LS_DETAIL TO LT_DETAILS.

    CALL METHOD LCL_VIZITE_LIST=>ADD_DETAIL
      EXPORTING
        IT_DETAILS = LT_DETAILS
      CHANGING
        CS_LINE    = LS_LINE.

    CL_AUNIT_ASSERT=>ASSERT_EQUALS( ACT = LS_LINE-BILDIRIM_ID
                                    EXP = '12' ).
    CL_AUNIT_ASSERT=>ASSERT_EQUALS( ACT = LS_LINE-ODEME
                                    EXP = 'H' ).

  ENDMETHOD.

ENDCLASS.
