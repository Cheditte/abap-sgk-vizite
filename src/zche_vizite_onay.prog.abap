*&---------------------------------------------------------------------*
*& ZCHE_VIZITE_ONAY: SGK Vizite calismazlik bildirimi
*& abap-sgk-vizite 0.1.0, https://github.com/Cheditte/abap-sgk-vizite
*& MIT License, Copyright (c) 2026 Ali Emre Altuntas
*&---------------------------------------------------------------------*
*& Kurulum: once include ZCHE_VIZITE_CORE, sonra SE38'de yeni bir
*& calistirilabilir program ZCHE_VIZITE_ONAY. SAP HR gerekmez.
*&
*& DIKKAT: SGK isciye gecici is goremezlik odenegini bu bildirime gore
*& oder. Bu yuzden:
*&   - test calistirmasi varsayilandir; SGK'ya yalniz okuma gider,
*&     gonderilecek istek maskeli gosterilir;
*&   - rapor id'leri tek tek girilir, en cok P_MAX rapor;
*&   - canli calistirmada her rapor icin ayri onay penceresi acilir,
*&     toplu gonderim yoktur; Iptal kalanlarin hepsini durdurur;
*&   - arka planda canli gonderim yapilmaz;
*&   - "calismadi / calisti" icin varsayilan yoktur;
*&   - gondermek icin S_ICF, DEST, ZCHE_VIZITE_ONAY yetkisi gerekir.
*& Islemler: raporOnay (bildirim), personelimDegildir, onaylIptal.
*& Iptal her zaman mumkun degildir: SGK odemeyi yaptiysa 905 doner.
*&---------------------------------------------------------------------*
REPORT ZCHE_VIZITE_ONAY LINE-SIZE 255.

TYPE-POOLS: ABAP, SLIS, VRM.

INCLUDE ZCHE_VIZITE_CORE.

DATA: GV_MEDULA TYPE C LENGTH 20.

SELECTION-SCREEN BEGIN OF BLOCK B_ACT WITH FRAME TITLE T_ACT.
PARAMETERS: R_ONAY RADIOBUTTON GROUP ACT DEFAULT 'X'
                   USER-COMMAND ACT,
            R_PERS RADIOBUTTON GROUP ACT,
            R_IPTL RADIOBUTTON GROUP ACT.
SELECTION-SCREEN END OF BLOCK B_ACT.

SELECTION-SCREEN BEGIN OF BLOCK B_REP WITH FRAME TITLE T_REP.
SELECT-OPTIONS: S_MED FOR GV_MEDULA NO INTERVALS.
PARAMETERS: P_TCKN TYPE C LENGTH 11 MODIF ID OPN,
            P_CUT TYPE D MODIF ID OPN,
            P_AFROM TYPE D MODIF ID APR,
            P_ATO TYPE D MODIF ID APR,
            P_BILD TYPE C LENGTH 20 MODIF ID APR.
SELECTION-SCREEN END OF BLOCK B_REP.

SELECTION-SCREEN BEGIN OF BLOCK B_NOT WITH FRAME TITLE T_NOT.
PARAMETERS: P_NIT TYPE C LENGTH 1 AS LISTBOX VISIBLE LENGTH 30
                  MODIF ID ONY,
            P_DATE TYPE D MODIF ID ONY.
SELECTION-SCREEN END OF BLOCK B_NOT.

SELECTION-SCREEN BEGIN OF BLOCK B_RUN WITH FRAME TITLE T_RUN.
PARAMETERS: P_TEST AS CHECKBOX DEFAULT 'X',
            P_MAX TYPE I.
SELECTION-SCREEN END OF BLOCK B_RUN.

SELECTION-SCREEN BEGIN OF BLOCK B_CON WITH FRAME TITLE T_CON.
PARAMETERS: P_DEST TYPE RFCDEST OBLIGATORY,
            P_KEY TYPE RFCDEST OBLIGATORY,
            P_USER TYPE C LENGTH 11,
            P_ISY TYPE C LENGTH 10,
            P_PASS TYPE C LENGTH 40 LOWER CASE.
SELECTION-SCREEN END OF BLOCK B_CON.

*----------------------------------------------------------------------*
* Bildirim mantigi. SGK'ya yazma burada yok; yalniz okuma ve
* maskeli onizleme. Yazma FORM SEND_ITEMS'ta, tek tek onayla.
*----------------------------------------------------------------------*
CLASS LCL_VIZITE_ONAY DEFINITION FINAL.

  PUBLIC SECTION.

    TYPES: TY_IDS TYPE RANGE OF CHAR20.

    TYPES: BEGIN OF TY_PARAMS,
             ACTION  TYPE C LENGTH 4,
             NITELIK TYPE C LENGTH 1,
             DATE    TYPE D,
             TODAY   TYPE D,
             MAX     TYPE I,
             BILD    TYPE C LENGTH 20,
           END OF TY_PARAMS.

    TYPES: BEGIN OF TY_ITEM,
             TCKN         TYPE C LENGTH 11,
             MASKED       TYPE C LENGTH 11,
             NAME         TYPE C LENGTH 60,
             MEDULA_ID    TYPE C LENGTH 20,
             VAKA         TYPE C LENGTH 1,
             VAKA_TEXT    TYPE C LENGTH 30,
             BEGIN        TYPE D,
             END          TYPE D,
             DATE         TYPE D,
             NITELIK      TYPE C LENGTH 1,
             NITELIK_TEXT TYPE C LENGTH 20,
             BILDIRIM_ID  TYPE C LENGTH 20,
             STATUS       TYPE C LENGTH 10,
             CODE         TYPE C LENGTH 10,
             MESSAGE      TYPE C LENGTH 200,
             REQUEST      TYPE C LENGTH 255,
           END OF TY_ITEM,
           TY_ITEMS TYPE STANDARD TABLE OF TY_ITEM WITH DEFAULT KEY.

    CONSTANTS: BEGIN OF ACTION,
                 ONAY TYPE C LENGTH 4 VALUE 'ONAY',
                 PERS TYPE C LENGTH 4 VALUE 'PERS',
                 IPTL TYPE C LENGTH 4 VALUE 'IPTL',
               END OF ACTION.

    CONSTANTS: BEGIN OF STATUS,
                 READY   TYPE C LENGTH 10 VALUE 'READY',
                 TEST    TYPE C LENGTH 10 VALUE 'TEST',
                 SKIPPED TYPE C LENGTH 10 VALUE 'SKIPPED',
                 SENT    TYPE C LENGTH 10 VALUE 'SENT',
                 REFUSED TYPE C LENGTH 10 VALUE 'REFUSED',
                 NOT_ASK TYPE C LENGTH 10 VALUE 'NOT_SENT',
                 ERROR   TYPE C LENGTH 10 VALUE 'ERROR',
               END OF STATUS.

    CLASS-METHODS PICK
      IMPORTING
        !IT_REPORTS TYPE LIF_VIZITE=>TY_REPORTS
        !IT_IDS     TYPE TY_IDS
        !IV_MAX     TYPE I
      EXPORTING
        !ET_REPORTS TYPE LIF_VIZITE=>TY_REPORTS
        !EV_ERROR   TYPE STRING .
    CLASS-METHODS REPORT_BEGIN
      IMPORTING
        !IS_REPORT     TYPE LIF_VIZITE=>TY_REPORT
      RETURNING
        VALUE(RV_DATE) TYPE D .
    CLASS-METHODS REPORT_END
      IMPORTING
        !IS_REPORT     TYPE LIF_VIZITE=>TY_REPORT
      RETURNING
        VALUE(RV_DATE) TYPE D .
    CLASS-METHODS NOTICE_DATE
      IMPORTING
        !IS_REPORT     TYPE LIF_VIZITE=>TY_REPORT
        !IS_PARAMS     TYPE TY_PARAMS
      RETURNING
        VALUE(RV_DATE) TYPE D .
    " bos donerse gonderilebilir
    CLASS-METHODS CHECK
      IMPORTING
        !IS_REPORT     TYPE LIF_VIZITE=>TY_REPORT
        !IS_PARAMS     TYPE TY_PARAMS
        !IV_DATE       TYPE D
      RETURNING
        VALUE(RV_TEXT) TYPE STRING .
    CLASS-METHODS SEND_BLOCKER
      IMPORTING
        !IV_TEST       TYPE ABAP_BOOL
        !IV_BATCH      TYPE ABAP_BOOL
        !IV_BINPT      TYPE ABAP_BOOL DEFAULT ABAP_FALSE
        !IV_AUTH       TYPE ABAP_BOOL
      RETURNING
        VALUE(RV_TEXT) TYPE STRING .
    CLASS-METHODS QUESTION
      IMPORTING
        !IS_ITEM       TYPE TY_ITEM
        !IV_ACTION     TYPE CSEQUENCE
      RETURNING
        VALUE(RV_TEXT) TYPE STRING .
    " tek bildirim varsa o; birden coksa IV_WANTED girilmeli
    CLASS-METHODS CHOOSE_BILDIRIM
      IMPORTING
        !IT_DETAILS TYPE LIF_VIZITE=>TY_DETAILS
        !IV_WANTED  TYPE CSEQUENCE OPTIONAL
      EXPORTING
        !EV_ID      TYPE STRING
        !EV_ERROR   TYPE STRING .
    CLASS-METHODS TO_NOTICE
      IMPORTING
        !IS_ITEM         TYPE TY_ITEM
      RETURNING
        VALUE(RS_NOTICE) TYPE LIF_VIZITE=>TY_NOTICE .
    " SGK'ya yalniz okuma: iptal icin bildirim id, onizleme
    CLASS-METHODS BUILD_ITEMS
      IMPORTING
        !IO_CLIENT      TYPE REF TO LCL_VIZITE_CLIENT
        !IT_REPORTS     TYPE LIF_VIZITE=>TY_REPORTS
        !IS_PARAMS      TYPE TY_PARAMS
      RETURNING
        VALUE(RT_ITEMS) TYPE TY_ITEMS .
    CLASS-METHODS METHOD_NAME
      IMPORTING
        !IV_ACTION     TYPE CSEQUENCE
      RETURNING
        VALUE(RV_NAME) TYPE STRING .

ENDCLASS.

CLASS LCL_VIZITE_ONAY IMPLEMENTATION.

  METHOD PICK.

    DATA: LT_IDS TYPE TY_IDS.

    DATA: LS_REPORT TYPE LIF_VIZITE=>TY_REPORT,
          LS_ID     LIKE LINE OF LT_IDS.

    DATA: LV_ID      TYPE CHAR20,
          LV_MISSING TYPE STRING,
          LV_LINES   TYPE STRING.

    CLEAR: ET_REPORTS, EV_ERROR.

    " ayni id iki kez girilse de bir kez
    LT_IDS = IT_IDS.
    SORT LT_IDS BY SIGN OPTION LOW.
    DELETE ADJACENT DUPLICATES FROM LT_IDS COMPARING SIGN OPTION LOW.

    LOOP AT LT_IDS INTO LS_ID.

      IF LS_ID-SIGN NE 'I' OR LS_ID-OPTION NE 'EQ'.

        EV_ERROR = LCL_VIZITE_TEXT=>PICK(
          IV_EN = `Enter report IDs one by one, no patterns`
          IV_TR = `Rapor id'lerini tek tek girin, aralık olmaz` ).
        RETURN.

      ENDIF.

      CLEAR LS_REPORT.

      LV_ID = LS_ID-LOW.

      READ TABLE IT_REPORTS
           INTO LS_REPORT
           WITH KEY MEDULA_ID = LV_ID.
      IF SY-SUBRC EQ 0.

        APPEND LS_REPORT TO ET_REPORTS.

      ELSE.

        CONCATENATE LV_MISSING LV_ID INTO LV_MISSING
                    SEPARATED BY SPACE.

      ENDIF.

      CLEAR: LS_ID.

    ENDLOOP.

    IF LV_MISSING IS NOT INITIAL.

      EV_ERROR = LCL_VIZITE_TEXT=>PICK(
        IV_EN = `Not in SGK's list:`
        IV_TR = `SGK listesinde yok:` ).
      CONCATENATE EV_ERROR LV_MISSING INTO EV_ERROR.
      CLEAR ET_REPORTS.
      RETURN.

    ENDIF.

    IF LINES( ET_REPORTS ) GT IV_MAX.

      LV_LINES = IV_MAX.
      CONDENSE LV_LINES.
      EV_ERROR = LCL_VIZITE_TEXT=>PICK(
        IV_EN = `More reports than allowed per run (&1)`
        IV_TR = `Bir çalıştırmada izin verilenden çok rapor (&1)` ).
      REPLACE '&1' IN EV_ERROR WITH LV_LINES.
      CLEAR ET_REPORTS.

    ENDIF.

  ENDMETHOD.

  METHOD REPORT_BEGIN.

    RV_DATE = IS_REPORT-AYK_BEGIN.

    IF IS_REPORT-YAT_BEGIN IS NOT INITIAL
       AND ( RV_DATE IS INITIAL OR IS_REPORT-YAT_BEGIN LT RV_DATE ).

      RV_DATE = IS_REPORT-YAT_BEGIN.

    ENDIF.

  ENDMETHOD.

  METHOD REPORT_END.

    RV_DATE = IS_REPORT-AYK_END.

    IF IS_REPORT-YAT_END GT RV_DATE.

      RV_DATE = IS_REPORT-YAT_END.

    ENDIF.

    IF IS_REPORT-RAPOR_END GT RV_DATE.

      RV_DATE = IS_REPORT-RAPOR_END.

    ENDIF.

  ENDMETHOD.

  METHOD NOTICE_DATE.

    IF IS_PARAMS-DATE IS NOT INITIAL.

      RV_DATE = IS_PARAMS-DATE.
      RETURN.

    ENDIF.

    " verilmediyse rapor bitisi, bugunden sonra olamaz
    RV_DATE = REPORT_END( IS_REPORT ).

    IF RV_DATE GT IS_PARAMS-TODAY.

      RV_DATE = IS_PARAMS-TODAY.

    ENDIF.

  ENDMETHOD.

  METHOD CHECK.

    DATA: LV_YES TYPE ABAP_BOOL,
          LV_END TYPE D.

    LV_YES = LCL_VIZITE_UTIL=>IS_VALID_TCKN( IS_REPORT-TCKN ).

    IF LV_YES EQ ABAP_FALSE.

      RV_TEXT = LCL_VIZITE_TEXT=>PICK(
        IV_EN = `TC number from SGK fails the check`
        IV_TR = `SGK'dan gelen TC numarası geçersiz` ).
      RETURN.

    ENDIF.

    IF IS_REPORT-MEDULA_ID IS INITIAL.

      RV_TEXT = LCL_VIZITE_TEXT=>PICK( IV_EN = `No report ID`
                                       IV_TR = `Rapor id yok` ).
      RETURN.

    ENDIF.

    IF IS_PARAMS-ACTION EQ ACTION-IPTL.

      RETURN.

    ENDIF.

    IF IS_REPORT-VAKA NA '1234' OR STRLEN( IS_REPORT-VAKA ) NE 1.

      RV_TEXT = LCL_VIZITE_TEXT=>PICK( IV_EN = `Case must be 1-4`
                                       IV_TR = `Vaka 1-4 olmalı` ).
      RETURN.

    ENDIF.

    IF IS_PARAMS-ACTION NE ACTION-ONAY.

      RETURN.

    ENDIF.

    IF IS_PARAMS-NITELIK NE '0' AND IS_PARAMS-NITELIK NE '1'.

      RV_TEXT = LCL_VIZITE_TEXT=>PICK(
        IV_EN = `Choose "did not work" or "worked"`
        IV_TR = `"Çalışmadı" ya da "çalıştı" seçin` ).
      RETURN.

    ENDIF.

    IF IV_DATE IS INITIAL.

      RV_TEXT = LCL_VIZITE_TEXT=>PICK( IV_EN = `No notice date`
                                       IV_TR = `Bildirim tarihi yok` ).
      RETURN.

    ENDIF.

    " SGK 801, 802, 803 burada, gonderimden once
    IF IV_DATE GT IS_PARAMS-TODAY.

      RV_TEXT = LCL_VIZITE_TEXT=>PICK(
        IV_EN = `801: date cannot be after today`
        IV_TR = `801: tarih bugünden sonra olamaz` ).
      RETURN.

    ENDIF.

    LV_END = REPORT_END( IS_REPORT ).

    IF LV_END IS NOT INITIAL AND IV_DATE GT LV_END.

      RV_TEXT = LCL_VIZITE_TEXT=>PICK(
        IV_EN = `802: date cannot be after the report end`
        IV_TR = `802: tarih rapor bitişinden sonra olamaz` ).
      RETURN.

    ENDIF.

    IF IS_REPORT-POL_DATE IS NOT INITIAL
       AND IV_DATE LT IS_REPORT-POL_DATE.

      RV_TEXT = LCL_VIZITE_TEXT=>PICK(
        IV_EN = `803: date cannot be before the clinic date`
        IV_TR = `803: tarih poliklinik tarihinden önce olamaz` ).
      RETURN.

    ENDIF.

  ENDMETHOD.

  METHOD SEND_BLOCKER.

    IF IV_TEST EQ ABAP_TRUE.

      RETURN.

    ENDIF.

    " arka plan isi ya da batch input: onaylari kimse vermez
    IF IV_BATCH EQ ABAP_TRUE OR IV_BINPT EQ ABAP_TRUE.

      RV_TEXT = LCL_VIZITE_TEXT=>PICK(
        IV_EN = `Live sending needs a person; not in a background job`
        IV_TR = `Canlı gönderim onay ister; arka planda yapılmaz` ).

    ELSEIF IV_AUTH EQ ABAP_FALSE.

      RV_TEXT = LCL_VIZITE_TEXT=>GET( IV_KEY = 'NO_AUTH'
                                      IV_1   = LIF_VIZITE=>AUTH_SEND ).

    ENDIF.

  ENDMETHOD.

  METHOD QUESTION.

    DATA: LV_WHAT  TYPE STRING,
          LV_TAIL  TYPE STRING,
          LV_BEGIN TYPE STRING,
          LV_END   TYPE STRING,
          LV_DATE  TYPE STRING.

    LV_BEGIN = LCL_VIZITE_UTIL=>TO_SGK_DATE( IS_ITEM-BEGIN ).
    LV_END = LCL_VIZITE_UTIL=>TO_SGK_DATE( IS_ITEM-END ).
    LV_DATE = LCL_VIZITE_UTIL=>TO_SGK_DATE( IS_ITEM-DATE ).

    CASE IV_ACTION.

      WHEN ACTION-ONAY.

        LV_WHAT = LCL_VIZITE_TEXT=>PICK(
          IV_EN = `NOTICE TO SGK:`
          IV_TR = `SGK'YA BİLDİRİM:` ).
        CONCATENATE LV_WHAT IS_ITEM-NITELIK_TEXT
                    INTO LV_WHAT SEPARATED BY SPACE.
        LV_TAIL = LCL_VIZITE_TEXT=>PICK(
          IV_EN = `SGK pays the allowance on this notice. Send?`
          IV_TR = `SGK ödeneği buna göre öder. Gönderilsin mi?` ).

      WHEN ACTION-PERS.

        LV_WHAT = LCL_VIZITE_TEXT=>PICK(
          IV_EN = `NOT MY EMPLOYEE:`
          IV_TR = `PERSONELİM DEĞİLDİR:` ).
        LV_TAIL = LCL_VIZITE_TEXT=>PICK(
          IV_EN = `The report leaves this workplace. Send?`
          IV_TR = `Rapor bu işyerinden çıkar. Gönderilsin mi?` ).

      WHEN OTHERS.

        LV_WHAT = LCL_VIZITE_TEXT=>PICK(
          IV_EN = `CANCEL NOTICE:`
          IV_TR = `BİLDİRİM İPTALİ:` ).
        CONCATENATE LV_WHAT IS_ITEM-BILDIRIM_ID INTO LV_WHAT
                    SEPARATED BY SPACE.
        LV_TAIL = LCL_VIZITE_TEXT=>PICK(
          IV_EN = `Not possible once SGK has paid (905). Send?`
          IV_TR = `SGK ödediyse yapılamaz (905). Gönderilsin mi?` ).

    ENDCASE.

    CONCATENATE LV_WHAT IS_ITEM-MASKED IS_ITEM-NAME
                IS_ITEM-MEDULA_ID IS_ITEM-VAKA_TEXT
                INTO RV_TEXT SEPARATED BY SPACE.
    CONCATENATE RV_TEXT ` ` LV_BEGIN `-` LV_END INTO RV_TEXT.

    IF IV_ACTION EQ ACTION-ONAY.

      CONCATENATE RV_TEXT ` / ` LV_DATE INTO RV_TEXT.

    ENDIF.

    CONCATENATE RV_TEXT `. ` LV_TAIL INTO RV_TEXT.

  ENDMETHOD.

  METHOD CHOOSE_BILDIRIM.

    DATA: LT_IDS TYPE STRING_TABLE.

    DATA: LS_DETAIL TYPE LIF_VIZITE=>TY_DETAIL.

    DATA: LV_ID    TYPE STRING,
          LV_ALL   TYPE STRING,
          LV_LINES TYPE I.

    CLEAR: EV_ID, EV_ERROR.

    LOOP AT IT_DETAILS INTO LS_DETAIL.

      IF LS_DETAIL-BILDIRIM_ID IS NOT INITIAL.

        READ TABLE LT_IDS
             WITH KEY TABLE_LINE = LS_DETAIL-BILDIRIM_ID
             TRANSPORTING NO FIELDS.
        IF SY-SUBRC NE 0.

          APPEND LS_DETAIL-BILDIRIM_ID TO LT_IDS.
          CONCATENATE LV_ALL LS_DETAIL-BILDIRIM_ID INTO LV_ALL
                      SEPARATED BY SPACE.

        ENDIF.

      ENDIF.

      CLEAR: LS_DETAIL.

    ENDLOOP.

    LV_LINES = LINES( LT_IDS ).
    LV_ID = IV_WANTED.

    IF LV_LINES EQ 0.

      EV_ERROR = LCL_VIZITE_TEXT=>PICK(
        IV_EN = `SGK lists no notice for this report`
        IV_TR = `SGK bu rapor için bildirim göstermiyor` ).

    ELSEIF LV_ID IS NOT INITIAL.

      READ TABLE LT_IDS
           WITH KEY TABLE_LINE = LV_ID
           TRANSPORTING NO FIELDS.
      IF SY-SUBRC EQ 0.

        EV_ID = LV_ID.

      ELSE.

        EV_ERROR = LCL_VIZITE_TEXT=>PICK(
          IV_EN = `Notice ID not on this report; it has:`
          IV_TR = `Bildirim id bu raporda yok; olanlar:` ).
        CONCATENATE EV_ERROR LV_ALL INTO EV_ERROR.

      ENDIF.

    ELSEIF LV_LINES EQ 1.

      READ TABLE LT_IDS
           INTO EV_ID
           INDEX 1.

    ELSE.

      " hangisinin iptal edilecegini kullanici secer, tahmin yok
      EV_ERROR = LCL_VIZITE_TEXT=>PICK(
        IV_EN = `Several notices; enter the notice ID:`
        IV_TR = `Birden çok bildirim var; bildirim id girin:` ).
      CONCATENATE EV_ERROR LV_ALL INTO EV_ERROR.

    ENDIF.

  ENDMETHOD.

  METHOD TO_NOTICE.

    RS_NOTICE-TCKN = IS_ITEM-TCKN.
    RS_NOTICE-VAKA = IS_ITEM-VAKA.
    RS_NOTICE-MEDULA_ID = IS_ITEM-MEDULA_ID.
    RS_NOTICE-NITELIK = IS_ITEM-NITELIK.
    RS_NOTICE-DATE = IS_ITEM-DATE.

  ENDMETHOD.

  METHOD METHOD_NAME.

    CASE IV_ACTION.

      WHEN ACTION-ONAY.

        RV_NAME = `raporOnay`.

      WHEN ACTION-PERS.

        RV_NAME = `personelimDegildir`.

      WHEN OTHERS.

        RV_NAME = `onaylIptal`.

    ENDCASE.

  ENDMETHOD.

  METHOD BUILD_ITEMS.

    DATA: LO_ERROR TYPE REF TO LCX_VIZITE.

    DATA: LT_DETAILS TYPE LIF_VIZITE=>TY_DETAILS.

    DATA: LS_REPORT TYPE LIF_VIZITE=>TY_REPORT,
          LS_ITEM   TYPE TY_ITEM,
          LS_NOTICE TYPE LIF_VIZITE=>TY_NOTICE.

    DATA: LV_TEXT   TYPE STRING,
          LV_XML    TYPE STRING,
          LV_METHOD TYPE STRING,
          LV_REST   TYPE STRING,
          LV_BODY   TYPE STRING,
          LV_PART   TYPE STRING,
          LV_ID     TYPE STRING,
          LV_OPEN   TYPE STRING.

    LV_METHOD = METHOD_NAME( IS_PARAMS-ACTION ).

    LOOP AT IT_REPORTS INTO LS_REPORT.

      CLEAR LS_ITEM.

      LS_ITEM-TCKN = LS_REPORT-TCKN.
      LV_TEXT = LCL_VIZITE_UTIL=>MASK_TCKN( LS_REPORT-TCKN ).
      LS_ITEM-MASKED = LV_TEXT.
      CONCATENATE LS_REPORT-AD LS_REPORT-SOYAD INTO LS_ITEM-NAME
                  SEPARATED BY SPACE.
      LS_ITEM-MEDULA_ID = LS_REPORT-MEDULA_ID.
      LS_ITEM-VAKA = LS_REPORT-VAKA.
      LS_ITEM-VAKA_TEXT = LS_REPORT-VAKA_TEXT.

      LS_ITEM-BEGIN = REPORT_BEGIN( LS_REPORT ).

      LS_ITEM-END = REPORT_END( LS_REPORT ).

      IF IS_PARAMS-ACTION EQ ACTION-ONAY.

        LS_ITEM-NITELIK = IS_PARAMS-NITELIK.
        LV_TEXT = LCL_VIZITE_UTIL=>NITELIK_TEXT( IS_PARAMS-NITELIK ).
        LS_ITEM-NITELIK_TEXT = LV_TEXT.
        LS_ITEM-DATE = NOTICE_DATE( IS_REPORT = LS_REPORT
                                    IS_PARAMS = IS_PARAMS ).

      ENDIF.

      LV_TEXT = CHECK( IS_REPORT = LS_REPORT
                       IS_PARAMS = IS_PARAMS
                       IV_DATE   = LS_ITEM-DATE ).

      " iptal icin bildirim id SGK'dan okunur
      IF LV_TEXT IS INITIAL AND IS_PARAMS-ACTION EQ ACTION-IPTL.

        TRY.

            LT_DETAILS = IO_CLIENT->APPROVED_DETAIL(
                           LS_REPORT-MEDULA_ID ).

            CALL METHOD CHOOSE_BILDIRIM
              EXPORTING
                IT_DETAILS = LT_DETAILS
                IV_WANTED  = IS_PARAMS-BILD
              IMPORTING
                EV_ID      = LV_ID
                EV_ERROR   = LV_TEXT.

            LS_ITEM-BILDIRIM_ID = LV_ID.

          CATCH LCX_VIZITE INTO LO_ERROR.

            LV_TEXT = LO_ERROR->GET_TEXT( ).

        ENDTRY.

      ENDIF.

      IF LV_TEXT IS NOT INITIAL.

        LS_ITEM-STATUS = STATUS-SKIPPED.
        LS_ITEM-MESSAGE = LV_TEXT.

      ELSE.

        LS_ITEM-STATUS = STATUS-READY.
        LS_NOTICE = TO_NOTICE( LS_ITEM ).
        LV_XML = IO_CLIENT->PREVIEW(
                   IV_METHOD   = LV_METHOD
                   IS_NOTICE   = LS_NOTICE
                   IV_BILDIRIM = LS_ITEM-BILDIRIM_ID ).

        " onizlemede yalniz metot govdesi
        CONCATENATE '<ser:' LV_METHOD '>' INTO LV_OPEN.
        SPLIT LV_XML AT LV_OPEN INTO LV_REST LV_BODY.
        CONCATENATE '</ser:' LV_METHOD '>' INTO LV_OPEN.
        SPLIT LV_BODY AT LV_OPEN INTO LV_PART LV_REST.
        LS_ITEM-REQUEST = LV_PART.

      ENDIF.

      APPEND LS_ITEM TO RT_ITEMS.

      CLEAR: LS_REPORT, LS_NOTICE, LT_DETAILS.

    ENDLOOP.

    CLEAR: LS_REPORT, LS_ITEM.

  ENDMETHOD.

ENDCLASS.

DATA: GT_ITEMS TYPE LCL_VIZITE_ONAY=>TY_ITEMS.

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
  GV_CONF = LCL_VIZITE_CONFIG=>GET(
              IV_NAME    = LCL_VIZITE_CONFIG=>NAME-MAX
              IV_DEFAULT = '10' ).

  IF GV_CONF CO '0123456789 '.

    P_MAX = GV_CONF.

  ELSE.

    P_MAX = 10.

  ENDIF.
  P_CUT = SY-DATUM + 1.
  P_ATO = SY-DATUM.
  P_AFROM = SY-DATUM - 90.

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

  DATA: LT_ALL     TYPE LIF_VIZITE=>TY_REPORTS,
        LT_REPORTS TYPE LIF_VIZITE=>TY_REPORTS,
        LT_IDS     TYPE LCL_VIZITE_ONAY=>TY_IDS.

  DATA: LS_SCREEN TYPE LIF_VIZITE=>TY_CREDENTIALS,
        LS_PARAMS TYPE LCL_VIZITE_ONAY=>TY_PARAMS,
        LS_ID     LIKE LINE OF LT_IDS,
        LS_MED    LIKE LINE OF S_MED.

  DATA: LV_TEXT  TYPE STRING,
        LV_TCKN  TYPE STRING,
        LV_BATCH TYPE ABAP_BOOL,
        LV_BINPT TYPE ABAP_BOOL,
        LV_AUTH  TYPE ABAP_BOOL.

  FIELD-SYMBOLS: <LS_ITEM> TYPE LCL_VIZITE_ONAY=>TY_ITEM.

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

  " canli gonderim engeli SGK'ya gitmeden once
  LV_BATCH = SY-BATCH.
  LV_AUTH = LO_CLIENT->HAS_AUTHORITY( LIF_VIZITE=>AUTH_SEND ).
  LV_BINPT = SY-BINPT.
  LV_TEXT = LCL_VIZITE_ONAY=>SEND_BLOCKER( IV_TEST  = P_TEST
                                           IV_BATCH = LV_BATCH
                                           IV_BINPT = LV_BINPT
                                           IV_AUTH  = LV_AUTH ).

  IF LV_TEXT IS NOT INITIAL.

    MESSAGE LV_TEXT TYPE 'S' DISPLAY LIKE 'E'.
    RETURN.

  ENDIF.

  IF R_ONAY EQ ABAP_TRUE.

    LS_PARAMS-ACTION = LCL_VIZITE_ONAY=>ACTION-ONAY.

  ELSEIF R_PERS EQ ABAP_TRUE.

    LS_PARAMS-ACTION = LCL_VIZITE_ONAY=>ACTION-PERS.

  ELSE.

    LS_PARAMS-ACTION = LCL_VIZITE_ONAY=>ACTION-IPTL.

  ENDIF.

  LS_PARAMS-NITELIK = P_NIT.
  LS_PARAMS-DATE = P_DATE.
  LS_PARAMS-TODAY = SY-DATUM.
  LS_PARAMS-MAX = P_MAX.
  LS_PARAMS-BILD = P_BILD.
  CONDENSE LS_PARAMS-BILD NO-GAPS.

  LOOP AT S_MED INTO LS_MED.

    CLEAR LS_ID.

    LS_ID-SIGN = LS_MED-SIGN.
    LS_ID-OPTION = LS_MED-OPTION.
    LS_ID-LOW = LS_MED-LOW.
    CONDENSE LS_ID-LOW NO-GAPS.
    APPEND LS_ID TO LT_IDS.

    CLEAR: LS_MED.

  ENDLOOP.

  CLEAR: LS_MED, LS_ID.

  TRY.

      IF R_IPTL EQ ABAP_TRUE.

        LT_ALL = LO_CLIENT->APPROVED( IV_FROM = P_AFROM
                                      IV_TO   = P_ATO ).

      ELSEIF P_TCKN IS NOT INITIAL.

        LV_TCKN = P_TCKN.
        LT_ALL = LO_CLIENT->SEARCH_BY_TCKN( LV_TCKN ).

      ELSE.

        LT_ALL = LO_CLIENT->SEARCH_BY_DATE( P_CUT ).

      ENDIF.

    CATCH LCX_VIZITE INTO LO_ERROR.

      LV_TEXT = LO_ERROR->GET_TEXT( ).
      MESSAGE LV_TEXT TYPE 'S' DISPLAY LIKE 'E'.
      RETURN.

  ENDTRY.

  CALL METHOD LCL_VIZITE_ONAY=>PICK
    EXPORTING
      IT_REPORTS = LT_ALL
      IT_IDS     = LT_IDS
      IV_MAX     = P_MAX
    IMPORTING
      ET_REPORTS = LT_REPORTS
      EV_ERROR   = LV_TEXT.

  IF LV_TEXT IS NOT INITIAL.

    MESSAGE LV_TEXT TYPE 'S' DISPLAY LIKE 'E'.
    RETURN.

  ENDIF.

  GT_ITEMS = LCL_VIZITE_ONAY=>BUILD_ITEMS( IO_CLIENT  = LO_CLIENT
                                           IT_REPORTS = LT_REPORTS
                                           IS_PARAMS  = LS_PARAMS ).

  IF P_TEST EQ ABAP_TRUE.

    LV_TEXT = LCL_VIZITE_TEXT=>PICK(
      IV_EN = `Test run: nothing sent`
      IV_TR = `Test: hiçbir şey gönderilmedi` ).

    LOOP AT GT_ITEMS ASSIGNING <LS_ITEM>
         WHERE STATUS EQ LCL_VIZITE_ONAY=>STATUS-READY.

      <LS_ITEM>-STATUS = LCL_VIZITE_ONAY=>STATUS-TEST.
      <LS_ITEM>-MESSAGE = LV_TEXT.

    ENDLOOP.

    UNASSIGN <LS_ITEM>.

  ELSE.

    PERFORM SEND_ITEMS USING LO_CLIENT LS_PARAMS-ACTION.

  ENDIF.

  PERFORM SHOW.

ENDFORM.

*&---------------------------------------------------------------------*
*&      Form  SEND_ITEMS
*&---------------------------------------------------------------------*
*       Her rapor icin ayri onay; toplu gonderim yok
*----------------------------------------------------------------------*
FORM SEND_ITEMS USING IO_CLIENT TYPE REF TO LCL_VIZITE_CLIENT
                      IV_ACTION TYPE CSEQUENCE.

  DATA: LO_ERROR TYPE REF TO LCX_VIZITE.

  DATA: LS_ANSWER TYPE LIF_VIZITE=>TY_ANSWER,
        LS_NOTICE TYPE LIF_VIZITE=>TY_NOTICE.

  DATA: LV_TEXT   TYPE STRING,
        LV_PART   TYPE STRING,
        LV_QUEST  TYPE C LENGTH 400,
        LV_ANSWER TYPE C LENGTH 1,
        LV_STOP   TYPE ABAP_BOOL,
        LV_SEND   TYPE C LENGTH 12,
        LV_SKIP   TYPE C LENGTH 12.

  FIELD-SYMBOLS: <LS_ITEM> TYPE LCL_VIZITE_ONAY=>TY_ITEM.

  LV_SEND = LCL_VIZITE_TEXT=>PICK( IV_EN = 'Send'
                                   IV_TR = 'Gönder' ).
  LV_SKIP = LCL_VIZITE_TEXT=>PICK( IV_EN = 'Skip'
                                   IV_TR = 'Atla' ).

  LOOP AT GT_ITEMS ASSIGNING <LS_ITEM>
       WHERE STATUS EQ LCL_VIZITE_ONAY=>STATUS-READY.

    IF LV_STOP EQ ABAP_TRUE.

      <LS_ITEM>-STATUS = LCL_VIZITE_ONAY=>STATUS-NOT_ASK.
      <LS_ITEM>-MESSAGE = LCL_VIZITE_TEXT=>PICK(
                            IV_EN = 'Not sent: stopped'
                            IV_TR = 'Gönderilmedi: durduruldu' ).
      CONTINUE.

    ENDIF.

    LV_TEXT = LCL_VIZITE_ONAY=>QUESTION( IS_ITEM   = <LS_ITEM>
                                         IV_ACTION = IV_ACTION ).
    LV_QUEST = LV_TEXT.
    CLEAR LV_ANSWER.

    CALL FUNCTION 'POPUP_TO_CONFIRM'
      EXPORTING
        TITLEBAR              = 'SGK Vizite'
        TEXT_QUESTION         = LV_QUEST
        TEXT_BUTTON_1         = LV_SEND
        TEXT_BUTTON_2         = LV_SKIP
        DEFAULT_BUTTON        = '2'
        DISPLAY_CANCEL_BUTTON = 'X'
      IMPORTING
        ANSWER                = LV_ANSWER
      EXCEPTIONS
        TEXT_NOT_FOUND        = 1
        OTHERS                = 2.
    IF SY-SUBRC NE 0 OR LV_ANSWER EQ 'A'.

      " Iptal: bu ve kalanlarin hicbiri gitmez
      LV_STOP = ABAP_TRUE.
      <LS_ITEM>-STATUS = LCL_VIZITE_ONAY=>STATUS-NOT_ASK.
      <LS_ITEM>-MESSAGE = LCL_VIZITE_TEXT=>PICK(
                            IV_EN = 'Not sent: stopped'
                            IV_TR = 'Gönderilmedi: durduruldu' ).
      CONTINUE.

    ENDIF.

    IF LV_ANSWER NE '1'.

      <LS_ITEM>-STATUS = LCL_VIZITE_ONAY=>STATUS-SKIPPED.
      <LS_ITEM>-MESSAGE = LCL_VIZITE_TEXT=>PICK(
                            IV_EN = 'Skipped by you'
                            IV_TR = 'Siz atladınız' ).
      CONTINUE.

    ENDIF.

    LS_NOTICE = LCL_VIZITE_ONAY=>TO_NOTICE( <LS_ITEM> ).

    TRY.

        CASE IV_ACTION.

          WHEN LCL_VIZITE_ONAY=>ACTION-ONAY.

            LS_ANSWER = IO_CLIENT->CONFIRM( LS_NOTICE ).

          WHEN LCL_VIZITE_ONAY=>ACTION-PERS.

            LS_ANSWER = IO_CLIENT->NOT_MY_EMPLOYEE( LS_NOTICE ).

          WHEN OTHERS.

            LS_ANSWER = IO_CLIENT->CANCEL(
                          IV_MEDULA_ID   = <LS_ITEM>-MEDULA_ID
                          IV_BILDIRIM_ID = <LS_ITEM>-BILDIRIM_ID ).

        ENDCASE.

        <LS_ITEM>-CODE = LS_ANSWER-CODE.
        <LS_ITEM>-MESSAGE = LS_ANSWER-MESSAGE.

        IF LS_ANSWER-CODE EQ LIF_VIZITE=>CODE-OK.

          <LS_ITEM>-STATUS = LCL_VIZITE_ONAY=>STATUS-SENT.

        ELSE.

          <LS_ITEM>-STATUS = LCL_VIZITE_ONAY=>STATUS-REFUSED.

        ENDIF.

      CATCH LCX_VIZITE INTO LO_ERROR.

        <LS_ITEM>-STATUS = LCL_VIZITE_ONAY=>STATUS-ERROR.
        <LS_ITEM>-CODE = LO_ERROR->CODE.
        LV_TEXT = LO_ERROR->GET_TEXT( ).

        " cevap gelmediyse SGK islemis olabilir: durulur
        IF LO_ERROR->CODE EQ LIF_VIZITE=>CODE-NO_CONN
           OR LO_ERROR->CODE EQ LIF_VIZITE=>CODE-HTTP
           OR LO_ERROR->CODE EQ LIF_VIZITE=>CODE-BAD_REPLY.

          LV_STOP = ABAP_TRUE.
          LV_PART = LCL_VIZITE_TEXT=>GET( 'UNSURE' ).
          CONCATENATE LV_TEXT LV_PART INTO LV_TEXT SEPARATED BY SPACE.

        ELSEIF LO_ERROR->CODE EQ LIF_VIZITE=>CODE-LOGIN.

          " giris reddedildi: hicbir sey gitmedi, kalanlar sorulmaz
          LV_STOP = ABAP_TRUE.

        ENDIF.

        <LS_ITEM>-MESSAGE = LV_TEXT.

    ENDTRY.

    CLEAR: LS_ANSWER, LS_NOTICE.

  ENDLOOP.

  UNASSIGN <LS_ITEM>.

ENDFORM.

*&---------------------------------------------------------------------*
*&      Form  SHOW
*&---------------------------------------------------------------------*
FORM SHOW.

  DATA: LT_FIELDCAT TYPE SLIS_T_FIELDCAT_ALV.

  DATA: LS_LAYOUT TYPE SLIS_LAYOUT_ALV.

  PERFORM ADD_FIELD USING: 'MASKED' 'TC' 'TC kimlik no'
                           CHANGING LT_FIELDCAT,
                           'NAME' 'Name' 'Ad soyad'
                           CHANGING LT_FIELDCAT,
                           'MEDULA_ID' 'Report ID' 'Rapor id'
                           CHANGING LT_FIELDCAT,
                           'VAKA_TEXT' 'Case' 'Vaka'
                           CHANGING LT_FIELDCAT,
                           'BEGIN' 'From' 'Başlangıç'
                           CHANGING LT_FIELDCAT,
                           'END' 'To' 'Bitiş'
                           CHANGING LT_FIELDCAT.

  IF R_ONAY EQ ABAP_TRUE.

    PERFORM ADD_FIELD USING: 'DATE' 'Notice date' 'Bildirim tarihi'
                             CHANGING LT_FIELDCAT,
                             'NITELIK_TEXT' 'Worked?' 'Çalıştı mı'
                             CHANGING LT_FIELDCAT.

  ENDIF.

  IF R_IPTL EQ ABAP_TRUE.

    PERFORM ADD_FIELD USING 'BILDIRIM_ID' 'Notice ID' 'Bildirim id'
                      CHANGING LT_FIELDCAT.

  ENDIF.

  PERFORM ADD_FIELD USING: 'STATUS' 'Status' 'Durum'
                           CHANGING LT_FIELDCAT,
                           'CODE' 'SGK code' 'SGK kodu'
                           CHANGING LT_FIELDCAT,
                           'MESSAGE' 'Message' 'Açıklama'
                           CHANGING LT_FIELDCAT.

  IF P_TEST EQ ABAP_TRUE.

    PERFORM ADD_FIELD USING 'REQUEST' 'Request (masked)'
                            'İstek (maskeli)'
                      CHANGING LT_FIELDCAT.

  ENDIF.

  LS_LAYOUT-COLWIDTH_OPTIMIZE = ABAP_TRUE.
  LS_LAYOUT-ZEBRA = ABAP_TRUE.

  CALL FUNCTION 'REUSE_ALV_GRID_DISPLAY'
    EXPORTING
      I_CALLBACK_PROGRAM = SY-REPID
      IS_LAYOUT          = LS_LAYOUT
      IT_FIELDCAT        = LT_FIELDCAT
    TABLES
      T_OUTTAB           = GT_ITEMS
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
  LS_FIELD-TABNAME = 'GT_ITEMS'.
  LS_FIELD-SELTEXT_S = LV_TEXT.
  LS_FIELD-SELTEXT_M = LV_TEXT.
  LS_FIELD-SELTEXT_L = LV_TEXT.
  LS_FIELD-REPTEXT_DDIC = LV_TEXT.

  CASE IV_NAME.

    WHEN 'BEGIN' OR 'END' OR 'DATE'.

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

  DATA: LT_VALUES TYPE VRM_VALUES.

  DATA: LS_VALUE TYPE VRM_VALUE.

  " nitelik icin bos satir ilk: varsayilan yok
  LS_VALUE-KEY = ' '.
  LS_VALUE-TEXT = ' '.
  APPEND LS_VALUE TO LT_VALUES.

  LS_VALUE-KEY = '0'.
  LS_VALUE-TEXT = LCL_VIZITE_UTIL=>NITELIK_TEXT( '0' ).
  CONCATENATE '0' LS_VALUE-TEXT INTO LS_VALUE-TEXT
              SEPARATED BY SPACE.
  APPEND LS_VALUE TO LT_VALUES.

  LS_VALUE-KEY = '1'.
  LS_VALUE-TEXT = LCL_VIZITE_UTIL=>NITELIK_TEXT( '1' ).
  CONCATENATE '1' LS_VALUE-TEXT INTO LS_VALUE-TEXT
              SEPARATED BY SPACE.
  APPEND LS_VALUE TO LT_VALUES.

  CALL FUNCTION 'VRM_SET_VALUES'
    EXPORTING
      ID              = 'P_NIT'
      VALUES          = LT_VALUES
    EXCEPTIONS
      ID_ILLEGAL_NAME = 1
      OTHERS          = 2.
  IF SY-SUBRC NE 0.

    CLEAR LT_VALUES.

  ENDIF.

  LOOP AT SCREEN.

    CASE SCREEN-GROUP1.

      WHEN 'OPN'.

        IF R_IPTL EQ ABAP_TRUE.

          SCREEN-ACTIVE = '0'.

        ENDIF.

      WHEN 'APR'.

        IF R_IPTL EQ ABAP_FALSE.

          SCREEN-ACTIVE = '0'.

        ENDIF.

      WHEN 'ONY'.

        IF R_ONAY EQ ABAP_FALSE.

          SCREEN-ACTIVE = '0'.

        ENDIF.

      WHEN OTHERS.

    ENDCASE.

    IF SCREEN-NAME EQ 'P_PASS'.

      SCREEN-INVISIBLE = '1'.

    ENDIF.

    MODIFY SCREEN.

  ENDLOOP.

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

  IF S_MED[] IS INITIAL.

    LV_TEXT = LCL_VIZITE_TEXT=>PICK(
      IV_EN = `Enter the report IDs one by one`
      IV_TR = `Rapor id'lerini tek tek girin` ).
    MESSAGE LV_TEXT TYPE 'E'.

  ENDIF.

  IF R_IPTL EQ ABAP_TRUE AND ( P_AFROM IS INITIAL OR P_ATO IS INITIAL ).

    MESSAGE E055(00).

  ENDIF.

  IF R_IPTL EQ ABAP_FALSE AND P_TCKN IS INITIAL AND P_CUT IS INITIAL.

    MESSAGE E055(00).

  ENDIF.

  IF R_ONAY EQ ABAP_TRUE AND P_NIT IS INITIAL.

    LV_TEXT = LCL_VIZITE_TEXT=>PICK(
      IV_EN = `Choose "did not work" or "worked"`
      IV_TR = `"Çalışmadı" ya da "çalıştı" seçin` ).
    MESSAGE LV_TEXT TYPE 'E'.

  ENDIF.

  IF P_TCKN IS NOT INITIAL AND R_IPTL EQ ABAP_FALSE.

    LV_YES = LCL_VIZITE_UTIL=>IS_VALID_TCKN( P_TCKN ).

    IF LV_YES EQ ABAP_FALSE.

      LV_TEXT = LCL_VIZITE_TEXT=>PICK(
        IV_EN = `Not a valid TC identity number`
        IV_TR = `Geçerli bir TC kimlik numarası değil` ).
      MESSAGE LV_TEXT TYPE 'E'.

    ENDIF.

  ENDIF.

  IF P_MAX LT 1 OR P_MAX GT 50.

    MESSAGE 'P_MAX: 1-50' TYPE 'E'.

  ENDIF.

ENDFORM.

*&---------------------------------------------------------------------*
*&      Form  SET_TEXTS
*&---------------------------------------------------------------------*
FORM SET_TEXTS.

  DATA: LT_TEXTS TYPE STANDARD TABLE OF RSSELTEXTS.

  T_ACT = LCL_VIZITE_TEXT=>PICK( IV_EN = 'What to send'
                                 IV_TR = 'Ne gönderilsin' ).
  T_REP = LCL_VIZITE_TEXT=>PICK( IV_EN = 'Reports'
                                 IV_TR = 'Raporlar' ).
  T_NOT = LCL_VIZITE_TEXT=>PICK( IV_EN = 'Notice'
                                 IV_TR = 'Bildirim' ).
  T_RUN = LCL_VIZITE_TEXT=>PICK( IV_EN = 'Run'
                                 IV_TR = 'Çalıştırma' ).
  T_CON = LCL_VIZITE_TEXT=>PICK(
            IV_EN = 'SGK connection (SM59 or typed here)'
            IV_TR = 'SGK bağlantısı (SM59 ya da buradan)' ).

  PERFORM ADD_TEXT USING:
    'R_ONAY' 'P' 'Notice: worked / did not work'
             'Çalışmazlık bildirimi' CHANGING LT_TEXTS,
    'R_PERS' 'P' 'Not my employee' 'Personelim değildir'
             CHANGING LT_TEXTS,
    'R_IPTL' 'P' 'Cancel a notice' 'Bildirimi iptal et'
             CHANGING LT_TEXTS,
    'S_MED' 'S' 'Report IDs (one by one)' 'Rapor id (tek tek)'
            CHANGING LT_TEXTS,
    'P_TCKN' 'P' 'Find by TC number' 'TC ile bul'
             CHANGING LT_TEXTS,
    'P_CUT' 'P' 'Else: clinic date before'
            'Yoksa: poliklinik şundan önce' CHANGING LT_TEXTS,
    'P_AFROM' 'P' 'Approved from' 'Onay tarihi başlangıç'
              CHANGING LT_TEXTS,
    'P_ATO' 'P' 'Approved to' 'Onay tarihi bitiş' CHANGING LT_TEXTS,
    'P_BILD' 'P' 'Notice ID (if several)'
             'Bildirim id (birden çoksa)' CHANGING LT_TEXTS,
    'P_NIT' 'P' 'Worked during the rest?' 'İstirahatte çalıştı mı'
            CHANGING LT_TEXTS,
    'P_DATE' 'P' 'Notice date (else report end)'
             'Bildirim tarihi (boşsa bitiş)' CHANGING LT_TEXTS,
    'P_TEST' 'P' 'Test run, send nothing' 'Test, hiçbir şey gönderme'
             CHANGING LT_TEXTS,
    'P_MAX' 'P' 'At most reports per run' 'Çalıştırma başına en çok'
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
* Testler: SGK'ya yazan cagri hic yapilmaz
*----------------------------------------------------------------------*
CLASS LTC_ONAY DEFINITION FINAL FOR TESTING.
  "#AU Risk_Level Harmless
  "#AU Duration Short

  PRIVATE SECTION.

    METHODS DATE_RULES FOR TESTING.
    METHODS NITELIK_REQUIRED FOR TESTING.
    METHODS DEFAULT_DATE FOR TESTING.
    METHODS QUESTION_IS_MASKED FOR TESTING.
    METHODS BLOCKS_LIVE_IN_JOB FOR TESTING.
    METHODS PICKS_LISTED_ONLY FOR TESTING.
    METHODS LAST_NOTICE_ID FOR TESTING.
    METHODS TEST_RUN_WRITES_NOTHING FOR TESTING.
    METHODS CANCEL_READS_NOTICE_ID FOR TESTING.

    METHODS REPORT
      RETURNING
        VALUE(RS_REPORT) TYPE LIF_VIZITE=>TY_REPORT .
    METHODS PARAMS
      RETURNING
        VALUE(RS_PARAMS) TYPE LCL_VIZITE_ONAY=>TY_PARAMS .

ENDCLASS.

CLASS LTC_ONAY IMPLEMENTATION.

  METHOD REPORT.

    RS_REPORT-TCKN = '10000000146'.
    RS_REPORT-AD = 'AYSE'.
    RS_REPORT-SOYAD = 'DENEME'.
    RS_REPORT-MEDULA_ID = '900000000000000001'.
    RS_REPORT-VAKA = '3'.
    RS_REPORT-VAKA_TEXT = 'HASTALIK'.
    RS_REPORT-POL_DATE = '20261103'.
    RS_REPORT-AYK_BEGIN = '20261103'.
    RS_REPORT-AYK_END = '20261105'.

  ENDMETHOD.

  METHOD PARAMS.

    RS_PARAMS-ACTION = LCL_VIZITE_ONAY=>ACTION-ONAY.
    RS_PARAMS-NITELIK = '0'.
    RS_PARAMS-TODAY = '20261110'.
    RS_PARAMS-MAX = 10.

  ENDMETHOD.

  METHOD DATE_RULES.

    DATA: LS_REPORT TYPE LIF_VIZITE=>TY_REPORT,
          LS_PARAMS TYPE LCL_VIZITE_ONAY=>TY_PARAMS.

    DATA: LV_TEXT TYPE STRING.

    LS_REPORT = REPORT( ).
    LS_PARAMS = PARAMS( ).

    LV_TEXT = LCL_VIZITE_ONAY=>CHECK( IS_REPORT = LS_REPORT
                                      IS_PARAMS = LS_PARAMS
                                      IV_DATE   = '20261105' ).
    CL_AUNIT_ASSERT=>ASSERT_INITIAL( LV_TEXT ).

    LV_TEXT = LCL_VIZITE_ONAY=>CHECK( IS_REPORT = LS_REPORT
                                      IS_PARAMS = LS_PARAMS
                                      IV_DATE   = '20261111' ).
    CL_AUNIT_ASSERT=>ASSERT_CHAR_CP( ACT = LV_TEXT
                                     EXP = '801*' ).

    LV_TEXT = LCL_VIZITE_ONAY=>CHECK( IS_REPORT = LS_REPORT
                                      IS_PARAMS = LS_PARAMS
                                      IV_DATE   = '20261106' ).
    CL_AUNIT_ASSERT=>ASSERT_CHAR_CP( ACT = LV_TEXT
                                     EXP = '802*' ).

    LV_TEXT = LCL_VIZITE_ONAY=>CHECK( IS_REPORT = LS_REPORT
                                      IS_PARAMS = LS_PARAMS
                                      IV_DATE   = '20261102' ).
    CL_AUNIT_ASSERT=>ASSERT_CHAR_CP( ACT = LV_TEXT
                                     EXP = '803*' ).

  ENDMETHOD.

  METHOD NITELIK_REQUIRED.

    DATA: LS_REPORT TYPE LIF_VIZITE=>TY_REPORT,
          LS_PARAMS TYPE LCL_VIZITE_ONAY=>TY_PARAMS.

    DATA: LV_TEXT TYPE STRING.

    LS_REPORT = REPORT( ).
    LS_PARAMS = PARAMS( ).
    CLEAR LS_PARAMS-NITELIK.

    LV_TEXT = LCL_VIZITE_ONAY=>CHECK( IS_REPORT = LS_REPORT
                                      IS_PARAMS = LS_PARAMS
                                      IV_DATE   = '20261105' ).
    IF LV_TEXT IS INITIAL.

      CL_AUNIT_ASSERT=>FAIL( MSG = 'blank nitelik accepted' ).

    ENDIF.

    LS_PARAMS-NITELIK = '2'.

    LV_TEXT = LCL_VIZITE_ONAY=>CHECK( IS_REPORT = LS_REPORT
                                      IS_PARAMS = LS_PARAMS
                                      IV_DATE   = '20261105' ).
    IF LV_TEXT IS INITIAL.

      CL_AUNIT_ASSERT=>FAIL( MSG = 'nitelik 2 accepted' ).

    ENDIF.

  ENDMETHOD.

  METHOD DEFAULT_DATE.

    DATA: LS_REPORT TYPE LIF_VIZITE=>TY_REPORT,
          LS_PARAMS TYPE LCL_VIZITE_ONAY=>TY_PARAMS.

    DATA: LV_DATE TYPE D.

    LS_REPORT = REPORT( ).
    LS_PARAMS = PARAMS( ).

    LV_DATE = LCL_VIZITE_ONAY=>NOTICE_DATE( IS_REPORT = LS_REPORT
                                            IS_PARAMS = LS_PARAMS ).
    CL_AUNIT_ASSERT=>ASSERT_EQUALS( ACT = LV_DATE
                                    EXP = '20261105' ).

    " rapor bugunden sonra bitiyorsa bugun
    LS_REPORT-AYK_END = '20261120'.

    LV_DATE = LCL_VIZITE_ONAY=>NOTICE_DATE( IS_REPORT = LS_REPORT
                                            IS_PARAMS = LS_PARAMS ).
    CL_AUNIT_ASSERT=>ASSERT_EQUALS( ACT = LV_DATE
                                    EXP = '20261110' ).

    LS_PARAMS-DATE = '20261104'.

    LV_DATE = LCL_VIZITE_ONAY=>NOTICE_DATE( IS_REPORT = LS_REPORT
                                            IS_PARAMS = LS_PARAMS ).
    CL_AUNIT_ASSERT=>ASSERT_EQUALS( ACT = LV_DATE
                                    EXP = '20261104' ).

  ENDMETHOD.

  METHOD QUESTION_IS_MASKED.

    DATA: LS_ITEM TYPE LCL_VIZITE_ONAY=>TY_ITEM.

    DATA: LV_TEXT TYPE STRING,
          LV_LEN  TYPE I.

    LS_ITEM-TCKN = '10000000146'.
    LS_ITEM-MASKED = '100******46'.
    LS_ITEM-NAME = 'AYSE DENEME'.
    LS_ITEM-MEDULA_ID = '900000000000000001'.
    LS_ITEM-VAKA_TEXT = 'HASTALIK'.
    LS_ITEM-BEGIN = '20261103'.
    LS_ITEM-END = '20261105'.
    LS_ITEM-DATE = '20261105'.
    LV_TEXT = LCL_VIZITE_UTIL=>NITELIK_TEXT( '0' ).
    LS_ITEM-NITELIK_TEXT = LV_TEXT.

    LV_TEXT = LCL_VIZITE_ONAY=>QUESTION(
                IS_ITEM   = LS_ITEM
                IV_ACTION = LCL_VIZITE_ONAY=>ACTION-ONAY ).

    IF LV_TEXT NS 'ÇALIŞMADI' AND LV_TEXT NS 'DID NOT WORK'.

      CL_AUNIT_ASSERT=>FAIL( MSG = 'nitelik text missing' ).

    ENDIF.

    IF LV_TEXT CS '10000000146'.

      CL_AUNIT_ASSERT=>FAIL( MSG = 'full TC in question' ).

    ENDIF.

    CL_AUNIT_ASSERT=>ASSERT_CHAR_CP( ACT = LV_TEXT
                                     EXP = '*05.11.2026*' ).

    " POPUP_TO_CONFIRM 400 karakter alir
    LV_LEN = STRLEN( LV_TEXT ).

    IF LV_LEN GT 400.

      CL_AUNIT_ASSERT=>FAIL( MSG = 'question too long' ).

    ENDIF.

  ENDMETHOD.

  METHOD BLOCKS_LIVE_IN_JOB.

    DATA: LV_TEXT TYPE STRING.

    LV_TEXT = LCL_VIZITE_ONAY=>SEND_BLOCKER( IV_TEST  = ABAP_TRUE
                                             IV_BATCH = ABAP_TRUE
                                             IV_AUTH  = ABAP_FALSE ).
    CL_AUNIT_ASSERT=>ASSERT_INITIAL( LV_TEXT ).

    LV_TEXT = LCL_VIZITE_ONAY=>SEND_BLOCKER( IV_TEST  = ABAP_FALSE
                                             IV_BATCH = ABAP_TRUE
                                             IV_AUTH  = ABAP_TRUE ).
    IF LV_TEXT IS INITIAL.

      CL_AUNIT_ASSERT=>FAIL( MSG = 'live in job allowed' ).

    ENDIF.

    LV_TEXT = LCL_VIZITE_ONAY=>SEND_BLOCKER( IV_TEST  = ABAP_FALSE
                                             IV_BATCH = ABAP_FALSE
                                             IV_BINPT = ABAP_TRUE
                                             IV_AUTH  = ABAP_TRUE ).
    IF LV_TEXT IS INITIAL.

      CL_AUNIT_ASSERT=>FAIL( MSG = 'live in batch input allowed' ).

    ENDIF.

    LV_TEXT = LCL_VIZITE_ONAY=>SEND_BLOCKER( IV_TEST  = ABAP_FALSE
                                             IV_BATCH = ABAP_FALSE
                                             IV_AUTH  = ABAP_FALSE ).
    CL_AUNIT_ASSERT=>ASSERT_CHAR_CP( ACT = LV_TEXT
                                     EXP = '*ZCHE_VIZITE_ONAY*' ).

    LV_TEXT = LCL_VIZITE_ONAY=>SEND_BLOCKER( IV_TEST  = ABAP_FALSE
                                             IV_BATCH = ABAP_FALSE
                                             IV_AUTH  = ABAP_TRUE ).
    CL_AUNIT_ASSERT=>ASSERT_INITIAL( LV_TEXT ).

  ENDMETHOD.

  METHOD PICKS_LISTED_ONLY.

    DATA: LT_ALL     TYPE LIF_VIZITE=>TY_REPORTS,
          LT_REPORTS TYPE LIF_VIZITE=>TY_REPORTS,
          LT_IDS     TYPE LCL_VIZITE_ONAY=>TY_IDS.

    DATA: LS_REPORT TYPE LIF_VIZITE=>TY_REPORT,
          LS_ID     LIKE LINE OF LT_IDS.

    DATA: LV_ERROR TYPE STRING,
          LV_LINES TYPE I.

    LS_REPORT = REPORT( ).
    APPEND LS_REPORT TO LT_ALL.
    LS_REPORT-MEDULA_ID = '900000000000000002'.
    APPEND LS_REPORT TO LT_ALL.

    LS_ID-SIGN = 'I'.
    LS_ID-OPTION = 'EQ'.
    LS_ID-LOW = '900000000000000002'.
    APPEND LS_ID TO LT_IDS.

    CALL METHOD LCL_VIZITE_ONAY=>PICK
      EXPORTING
        IT_REPORTS = LT_ALL
        IT_IDS     = LT_IDS
        IV_MAX     = 10
      IMPORTING
        ET_REPORTS = LT_REPORTS
        EV_ERROR   = LV_ERROR.

    CL_AUNIT_ASSERT=>ASSERT_INITIAL( LV_ERROR ).
    LV_LINES = LINES( LT_REPORTS ).
    CL_AUNIT_ASSERT=>ASSERT_EQUALS( ACT = LV_LINES
                                    EXP = 1 ).

    " ayni id iki kez: yine bir rapor
    APPEND LS_ID TO LT_IDS.

    CALL METHOD LCL_VIZITE_ONAY=>PICK
      EXPORTING
        IT_REPORTS = LT_ALL
        IT_IDS     = LT_IDS
        IV_MAX     = 10
      IMPORTING
        ET_REPORTS = LT_REPORTS
        EV_ERROR   = LV_ERROR.

    LV_LINES = LINES( LT_REPORTS ).
    CL_AUNIT_ASSERT=>ASSERT_EQUALS( ACT = LV_LINES
                                    EXP = 1 ).
    DELETE LT_IDS INDEX 2.

    " listede olmayan id: hicbiri gonderilmez
    LS_ID-LOW = '900000000000000009'.
    APPEND LS_ID TO LT_IDS.

    CALL METHOD LCL_VIZITE_ONAY=>PICK
      EXPORTING
        IT_REPORTS = LT_ALL
        IT_IDS     = LT_IDS
        IV_MAX     = 10
      IMPORTING
        ET_REPORTS = LT_REPORTS
        EV_ERROR   = LV_ERROR.

    CL_AUNIT_ASSERT=>ASSERT_CHAR_CP( ACT = LV_ERROR
                                     EXP = '*900000000000000009*' ).
    CL_AUNIT_ASSERT=>ASSERT_INITIAL( LT_REPORTS ).

    " ust sinir
    DELETE LT_IDS INDEX 2.
    LS_ID-LOW = '900000000000000001'.
    APPEND LS_ID TO LT_IDS.

    CALL METHOD LCL_VIZITE_ONAY=>PICK
      EXPORTING
        IT_REPORTS = LT_ALL
        IT_IDS     = LT_IDS
        IV_MAX     = 1
      IMPORTING
        ET_REPORTS = LT_REPORTS
        EV_ERROR   = LV_ERROR.

    IF LV_ERROR IS INITIAL.

      CL_AUNIT_ASSERT=>FAIL( MSG = 'max not enforced' ).

    ENDIF.

    CL_AUNIT_ASSERT=>ASSERT_INITIAL( LT_REPORTS ).

    " desen ya da aralik kabul edilmez
    CLEAR LT_IDS.
    LS_ID-OPTION = 'CP'.
    LS_ID-LOW = '9000*'.
    APPEND LS_ID TO LT_IDS.

    CALL METHOD LCL_VIZITE_ONAY=>PICK
      EXPORTING
        IT_REPORTS = LT_ALL
        IT_IDS     = LT_IDS
        IV_MAX     = 10
      IMPORTING
        ET_REPORTS = LT_REPORTS
        EV_ERROR   = LV_ERROR.

    IF LV_ERROR IS INITIAL.

      CL_AUNIT_ASSERT=>FAIL( MSG = 'pattern accepted' ).

    ENDIF.

    CL_AUNIT_ASSERT=>ASSERT_INITIAL( LT_REPORTS ).

  ENDMETHOD.

  METHOD LAST_NOTICE_ID.

    DATA: LT_DETAILS TYPE LIF_VIZITE=>TY_DETAILS.

    DATA: LS_DETAIL TYPE LIF_VIZITE=>TY_DETAIL.

    DATA: LV_ID    TYPE STRING,
          LV_ERROR TYPE STRING.

    LS_DETAIL-BILDIRIM_ID = '12'.
    APPEND LS_DETAIL TO LT_DETAILS.
    CLEAR LS_DETAIL.
    APPEND LS_DETAIL TO LT_DETAILS.

    " tek bildirim: o secilir
    CALL METHOD LCL_VIZITE_ONAY=>CHOOSE_BILDIRIM
      EXPORTING
        IT_DETAILS = LT_DETAILS
      IMPORTING
        EV_ID      = LV_ID
        EV_ERROR   = LV_ERROR.

    CL_AUNIT_ASSERT=>ASSERT_EQUALS( ACT = LV_ID
                                    EXP = `12` ).
    CL_AUNIT_ASSERT=>ASSERT_INITIAL( LV_ERROR ).

    " iki bildirim, yenisi once gelir: tahmin yok, secim istenir
    LS_DETAIL-BILDIRIM_ID = '11'.
    APPEND LS_DETAIL TO LT_DETAILS.

    CALL METHOD LCL_VIZITE_ONAY=>CHOOSE_BILDIRIM
      EXPORTING
        IT_DETAILS = LT_DETAILS
      IMPORTING
        EV_ID      = LV_ID
        EV_ERROR   = LV_ERROR.

    CL_AUNIT_ASSERT=>ASSERT_INITIAL( LV_ID ).
    CL_AUNIT_ASSERT=>ASSERT_CHAR_CP( ACT = LV_ERROR
                                     EXP = '* 12 11' ).

    CALL METHOD LCL_VIZITE_ONAY=>CHOOSE_BILDIRIM
      EXPORTING
        IT_DETAILS = LT_DETAILS
        IV_WANTED  = '11'
      IMPORTING
        EV_ID      = LV_ID
        EV_ERROR   = LV_ERROR.

    CL_AUNIT_ASSERT=>ASSERT_EQUALS( ACT = LV_ID
                                    EXP = `11` ).
    CL_AUNIT_ASSERT=>ASSERT_INITIAL( LV_ERROR ).

    CALL METHOD LCL_VIZITE_ONAY=>CHOOSE_BILDIRIM
      EXPORTING
        IT_DETAILS = LT_DETAILS
        IV_WANTED  = '99'
      IMPORTING
        EV_ID      = LV_ID
        EV_ERROR   = LV_ERROR.

    CL_AUNIT_ASSERT=>ASSERT_INITIAL( LV_ID ).

    IF LV_ERROR IS INITIAL.

      CL_AUNIT_ASSERT=>FAIL( MSG = 'unknown notice id accepted' ).

    ENDIF.

  ENDMETHOD.

  METHOD TEST_RUN_WRITES_NOTHING.

    DATA: LO_DOUBLE TYPE REF TO LTD_VIZITE_BACKEND,
          LO_CLIENT TYPE REF TO LCL_VIZITE_CLIENT.

    DATA: LT_REPORTS TYPE LIF_VIZITE=>TY_REPORTS,
          LT_ITEMS   TYPE LCL_VIZITE_ONAY=>TY_ITEMS.

    DATA: LS_REPORT TYPE LIF_VIZITE=>TY_REPORT,
          LS_PARAMS TYPE LCL_VIZITE_ONAY=>TY_PARAMS,
          LS_ITEM   TYPE LCL_VIZITE_ONAY=>TY_ITEM.

    DATA: LV_CALLS TYPE I.

    CREATE OBJECT LO_DOUBLE.

    CREATE OBJECT LO_CLIENT
      EXPORTING
        IO_BACKEND         = LO_DOUBLE
        IV_DESTINATION     = 'ZCHE_VIZITE'
        IV_KEY_DESTINATION = 'ZCHE_VIZITE_KEY'.

    LS_REPORT = REPORT( ).
    APPEND LS_REPORT TO LT_REPORTS.
    LS_PARAMS = PARAMS( ).

    LT_ITEMS = LCL_VIZITE_ONAY=>BUILD_ITEMS( IO_CLIENT  = LO_CLIENT
                                             IT_REPORTS = LT_REPORTS
                                             IS_PARAMS  = LS_PARAMS ).

    LV_CALLS = LINES( LO_DOUBLE->MT_ACTIONS ).
    CL_AUNIT_ASSERT=>ASSERT_EQUALS( ACT = LV_CALLS
                                    EXP = 0 ).

    READ TABLE LT_ITEMS
         INTO LS_ITEM
         INDEX 1.

    CL_AUNIT_ASSERT=>ASSERT_EQUALS(
      ACT = LS_ITEM-STATUS
      EXP = LCL_VIZITE_ONAY=>STATUS-READY ).
    CL_AUNIT_ASSERT=>ASSERT_CHAR_CP(
      ACT = LS_ITEM-REQUEST
      EXP = '*<tckNo>100#*#*#*#*#*#*46</tckNo>*' ).
    CL_AUNIT_ASSERT=>ASSERT_CHAR_CP(
      ACT = LS_ITEM-REQUEST
      EXP = '*<nitelikDurumu>0</nitelikDurumu>*' ).

    IF LS_ITEM-REQUEST CS 'gizli'.

      CL_AUNIT_ASSERT=>FAIL( MSG = 'password in preview' ).

    ENDIF.

  ENDMETHOD.

  METHOD CANCEL_READS_NOTICE_ID.

    DATA: LO_DOUBLE TYPE REF TO LTD_VIZITE_BACKEND,
          LO_CLIENT TYPE REF TO LCL_VIZITE_CLIENT.

    DATA: LT_REPORTS TYPE LIF_VIZITE=>TY_REPORTS,
          LT_ITEMS   TYPE LCL_VIZITE_ONAY=>TY_ITEMS.

    DATA: LS_REPORT TYPE LIF_VIZITE=>TY_REPORT,
          LS_PARAMS TYPE LCL_VIZITE_ONAY=>TY_PARAMS,
          LS_ITEM   TYPE LCL_VIZITE_ONAY=>TY_ITEM.

    DATA: LV_XML    TYPE STRING,
          LV_ACTION TYPE STRING.

    CREATE OBJECT LO_DOUBLE.

    CREATE OBJECT LO_CLIENT
      EXPORTING
        IO_BACKEND         = LO_DOUBLE
        IV_DESTINATION     = 'ZCHE_VIZITE'
        IV_KEY_DESTINATION = 'ZCHE_VIZITE_KEY'.

    LV_XML = LTH_VIZITE=>LOGIN_OK( ).
    APPEND LV_XML TO LO_DOUBLE->MT_REPLIES.

    CONCATENATE '<onayliRaporDetayBean><item>'
                '<MEDULARAPOR_ID>900000000000000001</MEDULARAPOR_ID>'
                '<BILDIRIM_ID>4711</BILDIRIM_ID>'
                '<BASTAR>03.11.2026</BASTAR>'
                '<BITTAR>05.11.2026</BITTAR>'
                '</item></onayliRaporDetayBean>'
                '<sonucKod>0</sonucKod>'
                INTO LV_XML.
    LV_XML = LTH_VIZITE=>ENVELOPE( IV_METHOD = 'onayliRaporlarDetay'
                                   IV_INNER  = LV_XML ).
    APPEND LV_XML TO LO_DOUBLE->MT_REPLIES.

    LS_REPORT = REPORT( ).
    APPEND LS_REPORT TO LT_REPORTS.
    LS_PARAMS = PARAMS( ).
    LS_PARAMS-ACTION = LCL_VIZITE_ONAY=>ACTION-IPTL.

    LT_ITEMS = LCL_VIZITE_ONAY=>BUILD_ITEMS( IO_CLIENT  = LO_CLIENT
                                             IT_REPORTS = LT_REPORTS
                                             IS_PARAMS  = LS_PARAMS ).

    READ TABLE LT_ITEMS
         INTO LS_ITEM
         INDEX 1.

    CL_AUNIT_ASSERT=>ASSERT_EQUALS( ACT = LS_ITEM-BILDIRIM_ID
                                    EXP = '4711' ).
    CL_AUNIT_ASSERT=>ASSERT_CHAR_CP(
      ACT = LS_ITEM-REQUEST
      EXP = '*<bildirimId>4711</bildirimId>*' ).

    " yalniz giris ve okuma; onaylIptal gitmedi
    LOOP AT LO_DOUBLE->MT_ACTIONS INTO LV_ACTION.

      IF LV_ACTION NE 'wsLogin'
         AND LV_ACTION NE 'onayliRaporlarDetay'.

        CL_AUNIT_ASSERT=>FAIL( MSG = LV_ACTION ).

      ENDIF.

    ENDLOOP.

  ENDMETHOD.

ENDCLASS.
