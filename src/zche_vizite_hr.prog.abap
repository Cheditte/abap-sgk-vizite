*&---------------------------------------------------------------------*
*& ZCHE_VIZITE_HR: SGK Vizite raporlarini PA2001 devamsizligi yazar
*& abap-sgk-vizite 0.1.0, https://github.com/Cheditte/abap-sgk-vizite
*& MIT License, Copyright (c) 2026 Ali Emre Altuntas
*&---------------------------------------------------------------------*
*& Kurulum: once include ZCHE_VIZITE_CORE, sonra SE38'de yeni bir
*& calistirilabilir program ZCHE_VIZITE_HR. Yalniz SAP HR sistemleri
*& icindir. HR nesneleri dinamik kullanilir; program HR'siz sistemde
*& de aktive olur, calisirken "HR yok" der.
*&
*& Akis: acik raporlar -> TC'den personel no -> devamsizlik donemi ->
*& onizleme (bulundu, eslesti, bulunamadi, zaten var) -> onay ->
*& HR_INFOTYPE_OPERATION ile 2001 -> basarili raporu SGK'da kapatma.
*& TC numarasi hangi tabloda: varsayilan PA0770-MERNI, istenirse
*& PA0002-PERID ya da baska bir PA tablosu ve alani.
*& Donem: ayakta ve yatarak baslangiclarinin en erkeni, bitislerinin
*& en gec olani. Ayni personelde cakisan 2001 kaydi varsa yazilmaz.
*& Test calistirmasi varsayilandir: yalniz eslestirme ve onizleme,
*& hicbir sey yazilmaz, SGK'da hicbir rapor kapatilmaz. Istenirse
*& "HR'de dene" kaydi HR_INFOTYPE_OPERATION ile dener ve geri alir;
*& musteri BAdI'si COMMIT yapiyorsa bu secenegi kullanmayin.
*&---------------------------------------------------------------------*
REPORT ZCHE_VIZITE_HR LINE-SIZE 255.

TYPE-POOLS: ABAP, SLIS.

INCLUDE ZCHE_VIZITE_CORE.

SELECTION-SCREEN BEGIN OF BLOCK B_SEL WITH FRAME TITLE T_SEL.
PARAMETERS: P_CUT TYPE D OBLIGATORY.
SELECT-OPTIONS: S_POL FOR SY-DATUM.
SELECTION-SCREEN END OF BLOCK B_SEL.

SELECTION-SCREEN BEGIN OF BLOCK B_MAP WITH FRAME TITLE T_MAP.
PARAMETERS: P_IDTAB TYPE C LENGTH 30 OBLIGATORY,
            P_IDFLD TYPE C LENGTH 30 OBLIGATORY,
            P_AW1 TYPE C LENGTH 4,
            P_AW2 TYPE C LENGTH 4,
            P_AW3 TYPE C LENGTH 4,
            P_AW4 TYPE C LENGTH 4.
SELECTION-SCREEN END OF BLOCK B_MAP.

SELECTION-SCREEN BEGIN OF BLOCK B_RUN WITH FRAME TITLE T_RUN.
PARAMETERS: P_TEST AS CHECKBOX DEFAULT 'X',
            P_SIM AS CHECKBOX,
            P_CLOSE AS CHECKBOX.
SELECTION-SCREEN END OF BLOCK B_RUN.

SELECTION-SCREEN BEGIN OF BLOCK B_CON WITH FRAME TITLE T_CON.
PARAMETERS: P_DEST TYPE RFCDEST OBLIGATORY,
            P_KEY TYPE RFCDEST OBLIGATORY,
            P_USER TYPE C LENGTH 11,
            P_ISY TYPE C LENGTH 10,
            P_PASS TYPE C LENGTH 40 LOWER CASE.
SELECTION-SCREEN END OF BLOCK B_CON.

*----------------------------------------------------------------------*
* Eslestirme mantigi (veritabanina ve SGK'ya gitmez, test edilir)
*----------------------------------------------------------------------*
CLASS LCL_VIZITE_HR DEFINITION FINAL.

  PUBLIC SECTION.

    TYPES: TY_DATES TYPE RANGE OF D.

    TYPES: BEGIN OF TY_ID,
             TCKN  TYPE C LENGTH 11,
             PERNR TYPE N LENGTH 8,
             BEGDA TYPE D,
             ENDDA TYPE D,
             WERKS TYPE C LENGTH 4,
             BTRTL TYPE C LENGTH 4,
           END OF TY_ID,
           TY_IDS TYPE STANDARD TABLE OF TY_ID WITH DEFAULT KEY.

    TYPES: BEGIN OF TY_ABSENCE,
             PERNR TYPE N LENGTH 8,
             SUBTY TYPE C LENGTH 4,
             BEGDA TYPE D,
             ENDDA TYPE D,
           END OF TY_ABSENCE,
           TY_ABSENCES TYPE STANDARD TABLE OF TY_ABSENCE
                       WITH DEFAULT KEY.

    " vaka 1-4 icin devamsizlik turu
    TYPES: BEGIN OF TY_TYPES,
             AW1 TYPE C LENGTH 4,
             AW2 TYPE C LENGTH 4,
             AW3 TYPE C LENGTH 4,
             AW4 TYPE C LENGTH 4,
           END OF TY_TYPES.

    TYPES: BEGIN OF TY_ITEM,
             TCKN      TYPE C LENGTH 11,
             MASKED    TYPE C LENGTH 11,
             NAME      TYPE C LENGTH 60,
             MEDULA_ID TYPE C LENGTH 20,
             VAKA      TYPE C LENGTH 1,
             VAKA_TEXT TYPE C LENGTH 30,
             PERNR     TYPE N LENGTH 8,
             AWART     TYPE C LENGTH 4,
             BEGDA     TYPE D,
             ENDDA     TYPE D,
             STATUS    TYPE C LENGTH 10,
             MESSAGE   TYPE C LENGTH 120,
           END OF TY_ITEM,
           TY_ITEMS TYPE STANDARD TABLE OF TY_ITEM WITH DEFAULT KEY.

    CONSTANTS: BEGIN OF STATUS,
                 MATCHED   TYPE C LENGTH 10 VALUE 'MATCHED',
                 NOT_FOUND TYPE C LENGTH 10 VALUE 'NOT_FOUND',
                 AMBIGUOUS TYPE C LENGTH 10 VALUE 'AMBIGUOUS',
                 NO_TYPE   TYPE C LENGTH 10 VALUE 'NO_TYPE',
                 OTHER_WP  TYPE C LENGTH 10 VALUE 'OTHER_WP',
                 NO_PERIOD TYPE C LENGTH 10 VALUE 'NO_PERIOD',
                 EXISTS    TYPE C LENGTH 10 VALUE 'EXISTS',
                 CHECKED   TYPE C LENGTH 10 VALUE 'CHECKED',
                 WRITTEN   TYPE C LENGTH 10 VALUE 'WRITTEN',
                 ERROR     TYPE C LENGTH 10 VALUE 'ERROR',
               END OF STATUS.

    CLASS-METHODS PERIOD
      IMPORTING
        !IS_REPORT TYPE LIF_VIZITE=>TY_REPORT
        !IV_RULE   TYPE CSEQUENCE DEFAULT 'END'
      EXPORTING
        !EV_BEGIN  TYPE D
        !EV_END    TYPE D .
    CLASS-METHODS MAP
      IMPORTING
        !IT_REPORTS     TYPE LIF_VIZITE=>TY_REPORTS
        !IT_IDS         TYPE TY_IDS
        !IS_TYPES       TYPE TY_TYPES
        !IV_RULE        TYPE CSEQUENCE DEFAULT 'END'
        !IT_AREAS       TYPE LCL_VIZITE_CONFIG=>TY_AREAS OPTIONAL
      RETURNING
        VALUE(RT_ITEMS) TYPE TY_ITEMS .
    " IV_EXACT: yalniz ayni tur ve ayni donem (HR kurali secildiyse)
    CLASS-METHODS MARK_EXISTING
      IMPORTING
        !IT_ABSENCES TYPE TY_ABSENCES
        !IV_EXACT    TYPE ABAP_BOOL DEFAULT ABAP_FALSE
      CHANGING
        !CT_ITEMS    TYPE TY_ITEMS .
    CLASS-METHODS SUMMARY
      IMPORTING
        !IT_ITEMS      TYPE TY_ITEMS
      RETURNING
        VALUE(RV_TEXT) TYPE STRING .
    CLASS-METHODS STATUS_TEXT
      IMPORTING
        !IV_STATUS     TYPE CSEQUENCE
      RETURNING
        VALUE(RV_TEXT) TYPE STRING .

ENDCLASS.

CLASS LCL_VIZITE_HR IMPLEMENTATION.

  METHOD PERIOD.

    CLEAR: EV_BEGIN, EV_END.

    EV_BEGIN = IS_REPORT-AYK_BEGIN.

    IF IS_REPORT-YAT_BEGIN IS NOT INITIAL
       AND ( EV_BEGIN IS INITIAL OR IS_REPORT-YAT_BEGIN LT EV_BEGIN ).

      EV_BEGIN = IS_REPORT-YAT_BEGIN.

    ENDIF.

    EV_END = IS_REPORT-AYK_END.

    IF IS_REPORT-YAT_END GT EV_END.

      EV_END = IS_REPORT-YAT_END.

    ENDIF.

    " KONTROL: is basi kontrol tarihinden bir gun once biter
    IF IV_RULE EQ 'KONTROL' AND IS_REPORT-KONTROL_DATE IS NOT INITIAL.

      EV_END = IS_REPORT-KONTROL_DATE - 1.

    ENDIF.

    IF EV_BEGIN IS INITIAL OR EV_END IS INITIAL OR EV_END LT EV_BEGIN.

      CLEAR: EV_BEGIN, EV_END.

    ENDIF.

  ENDMETHOD.

  METHOD MAP.

    DATA: LT_PERNR TYPE STANDARD TABLE OF TY_ID-PERNR.

    DATA: LS_REPORT TYPE LIF_VIZITE=>TY_REPORT,
          LS_ID     TYPE TY_ID,
          LS_ITEM   TYPE TY_ITEM.

    DATA: LV_TEXT  TYPE STRING,
          LV_FOUND TYPE ABAP_BOOL,
          LV_YES   TYPE ABAP_BOOL,
          LV_LINES TYPE I.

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

      CALL METHOD PERIOD
        EXPORTING
          IS_REPORT = LS_REPORT
          IV_RULE   = IV_RULE
        IMPORTING
          EV_BEGIN  = LS_ITEM-BEGDA
          EV_END    = LS_ITEM-ENDDA.

      CASE LS_REPORT-VAKA.

        WHEN '1'.

          LS_ITEM-AWART = IS_TYPES-AW1.

        WHEN '2'.

          LS_ITEM-AWART = IS_TYPES-AW2.

        WHEN '3'.

          LS_ITEM-AWART = IS_TYPES-AW3.

        WHEN '4'.

          LS_ITEM-AWART = IS_TYPES-AW4.

        WHEN OTHERS.

      ENDCASE.

      CLEAR: LT_PERNR, LV_FOUND.

      " rapor baslangicinda gecerli kayitlar
      LOOP AT IT_IDS INTO LS_ID WHERE TCKN EQ LS_ITEM-TCKN.

        IF LS_ITEM-BEGDA IS NOT INITIAL
           AND ( LS_ID-BEGDA GT LS_ITEM-BEGDA
                 OR LS_ID-ENDDA LT LS_ITEM-BEGDA ).

          CONTINUE.

        ENDIF.

        " TC var; isyerinin personel alaninda mi
        LV_FOUND = ABAP_TRUE.
        LV_YES = LCL_VIZITE_CONFIG=>AREA_MATCH( IV_WERKS = LS_ID-WERKS
                                                IV_BTRTL = LS_ID-BTRTL
                                                IT_AREAS = IT_AREAS ).

        IF LV_YES EQ ABAP_FALSE.

          CONTINUE.

        ENDIF.

        READ TABLE LT_PERNR
             WITH KEY TABLE_LINE = LS_ID-PERNR
             TRANSPORTING NO FIELDS.
        IF SY-SUBRC NE 0.

          APPEND LS_ID-PERNR TO LT_PERNR.

        ENDIF.

        CLEAR: LS_ID.

      ENDLOOP.

      CLEAR: LS_ID.

      LV_LINES = LINES( LT_PERNR ).

      IF LS_ITEM-BEGDA IS INITIAL.

        LS_ITEM-STATUS = STATUS-NO_PERIOD.

      ELSEIF LV_LINES EQ 0 AND LV_FOUND EQ ABAP_TRUE.

        LS_ITEM-STATUS = STATUS-OTHER_WP.

      ELSEIF LV_LINES EQ 0.

        LS_ITEM-STATUS = STATUS-NOT_FOUND.

      ELSEIF LV_LINES GT 1.

        LS_ITEM-STATUS = STATUS-AMBIGUOUS.

      ELSE.

        READ TABLE LT_PERNR
             INTO LS_ITEM-PERNR
             INDEX 1.

        IF LS_ITEM-AWART IS INITIAL.

          LS_ITEM-STATUS = STATUS-NO_TYPE.

        ELSE.

          LS_ITEM-STATUS = STATUS-MATCHED.

        ENDIF.

      ENDIF.

      LV_TEXT = STATUS_TEXT( LS_ITEM-STATUS ).
      LS_ITEM-MESSAGE = LV_TEXT.

      APPEND LS_ITEM TO RT_ITEMS.

      CLEAR: LS_REPORT.

    ENDLOOP.

    CLEAR: LS_REPORT, LS_ITEM.

  ENDMETHOD.

  METHOD MARK_EXISTING.

    DATA: LS_ABSENCE TYPE TY_ABSENCE.

    DATA: LV_TEXT TYPE STRING.

    FIELD-SYMBOLS: <LS_ITEM> TYPE TY_ITEM.

    LOOP AT CT_ITEMS ASSIGNING <LS_ITEM>
         WHERE STATUS EQ STATUS-MATCHED.

      LOOP AT IT_ABSENCES INTO LS_ABSENCE
           WHERE PERNR EQ <LS_ITEM>-PERNR
             AND BEGDA LE <LS_ITEM>-ENDDA
             AND ENDDA GE <LS_ITEM>-BEGDA.

        IF IV_EXACT EQ ABAP_TRUE
           AND ( LS_ABSENCE-SUBTY NE <LS_ITEM>-AWART
                 OR LS_ABSENCE-BEGDA NE <LS_ITEM>-BEGDA
                 OR LS_ABSENCE-ENDDA NE <LS_ITEM>-ENDDA ).

          CONTINUE.

        ENDIF.

        <LS_ITEM>-STATUS = STATUS-EXISTS.
        LV_TEXT = STATUS_TEXT( <LS_ITEM>-STATUS ).
        <LS_ITEM>-MESSAGE = LV_TEXT.
        EXIT.

      ENDLOOP.

      CLEAR: LS_ABSENCE.

    ENDLOOP.

    UNASSIGN <LS_ITEM>.

  ENDMETHOD.

  METHOD SUMMARY.

    DATA: LS_ITEM TYPE TY_ITEM.

    DATA: LV_ALL     TYPE I,
          LV_MATCHED TYPE I,
          LV_MISSING TYPE I,
          LV_EXISTS  TYPE I,
          LV_OTHER   TYPE I,
          LV_1       TYPE STRING,
          LV_2       TYPE STRING,
          LV_3       TYPE STRING,
          LV_4       TYPE STRING,
          LV_5       TYPE STRING,
          LV_EN      TYPE STRING,
          LV_TR      TYPE STRING.

    LOOP AT IT_ITEMS INTO LS_ITEM.

      LV_ALL = LV_ALL + 1.

      CASE LS_ITEM-STATUS.

        WHEN STATUS-MATCHED OR STATUS-CHECKED OR STATUS-WRITTEN.

          LV_MATCHED = LV_MATCHED + 1.

        WHEN STATUS-NOT_FOUND.

          LV_MISSING = LV_MISSING + 1.

        WHEN STATUS-EXISTS.

          LV_EXISTS = LV_EXISTS + 1.

        WHEN OTHERS.

          LV_OTHER = LV_OTHER + 1.

      ENDCASE.

      CLEAR: LS_ITEM.

    ENDLOOP.

    LV_1 = LV_ALL.
    LV_2 = LV_MATCHED.
    LV_3 = LV_MISSING.
    LV_4 = LV_EXISTS.
    LV_5 = LV_OTHER.
    CONDENSE: LV_1, LV_2, LV_3, LV_4, LV_5.

    LV_EN = `&1 found, &2 matched, &3 not found, &4 exist, &5 other`.
    CONCATENATE `&1 bulundu, &2 eşleşti, &3 bulunamadı,`
                ` &4 zaten var, &5 diğer`
                INTO LV_TR.
    RV_TEXT = LCL_VIZITE_TEXT=>PICK( IV_EN = LV_EN
                                     IV_TR = LV_TR ).

    REPLACE '&1' IN RV_TEXT WITH LV_1.
    REPLACE '&2' IN RV_TEXT WITH LV_2.
    REPLACE '&3' IN RV_TEXT WITH LV_3.
    REPLACE '&4' IN RV_TEXT WITH LV_4.
    REPLACE '&5' IN RV_TEXT WITH LV_5.

  ENDMETHOD.

  METHOD STATUS_TEXT.

    DATA: LV_EN TYPE STRING,
          LV_TR TYPE STRING.

    CASE IV_STATUS.

      WHEN STATUS-MATCHED.

        LV_EN = `Will be written`.
        LV_TR = `Yazılacak`.

      WHEN STATUS-NOT_FOUND.

        LV_EN = `No personnel number for this TC number`.
        LV_TR = `Bu TC için personel numarası yok`.

      WHEN STATUS-AMBIGUOUS.

        LV_EN = `More than one personnel number; not written`.
        LV_TR = `Birden çok personel numarası; yazılmadı`.

      WHEN STATUS-OTHER_WP.

        LV_EN = `Employee belongs to another workplace`.
        LV_TR = `Çalışan başka bir işyerine bağlı`.

      WHEN STATUS-NO_TYPE.

        LV_EN = `No absence type for this case`.
        LV_TR = `Bu vaka için devamsızlık türü girilmemiş`.

      WHEN STATUS-NO_PERIOD.

        LV_EN = `Report has no start and end date`.
        LV_TR = `Raporun başlangıç ve bitiş tarihi yok`.

      WHEN STATUS-EXISTS.

        LV_EN = `An absence overlaps already; not written`.
        LV_TR = `Çakışan devamsızlık zaten var; yazılmadı`.

      WHEN STATUS-CHECKED.

        LV_EN = `Test run: checked, rolled back`.
        LV_TR = `Test: denetlendi, geri alındı`.

      WHEN STATUS-WRITTEN.

        LV_EN = `Written`.
        LV_TR = `Yazıldı`.

      WHEN OTHERS.

        LV_EN = IV_STATUS.
        LV_TR = IV_STATUS.

    ENDCASE.

    RV_TEXT = LCL_VIZITE_TEXT=>PICK( IV_EN = LV_EN
                                     IV_TR = LV_TR ).

  ENDMETHOD.

ENDCLASS.

DATA: GT_ITEMS TYPE LCL_VIZITE_HR=>TY_ITEMS,
      GT_AREAS TYPE LCL_VIZITE_CONFIG=>TY_AREAS.

DATA: GV_RULE TYPE STRING.

DATA: GV_CHECK TYPE STRING.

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

  GV_CONF = LCL_VIZITE_CONFIG=>GET(
              IV_NAME    = LCL_VIZITE_CONFIG=>NAME-ID_TABLE
              IV_DEFAULT = 'PA0770' ).
  P_IDTAB = GV_CONF.
  GV_CONF = LCL_VIZITE_CONFIG=>GET(
              IV_NAME    = LCL_VIZITE_CONFIG=>NAME-ID_FIELD
              IV_DEFAULT = 'MERNI' ).
  P_IDFLD = GV_CONF.
  GV_CONF = LCL_VIZITE_CONFIG=>GET( LCL_VIZITE_CONFIG=>NAME-AWART_1 ).
  P_AW1 = GV_CONF.
  GV_CONF = LCL_VIZITE_CONFIG=>GET( LCL_VIZITE_CONFIG=>NAME-AWART_2 ).
  P_AW2 = GV_CONF.
  GV_CONF = LCL_VIZITE_CONFIG=>GET( LCL_VIZITE_CONFIG=>NAME-AWART_3 ).
  P_AW3 = GV_CONF.
  GV_CONF = LCL_VIZITE_CONFIG=>GET( LCL_VIZITE_CONFIG=>NAME-AWART_4 ).
  P_AW4 = GV_CONF.
  GV_CONF = LCL_VIZITE_CONFIG=>GET(
              IV_NAME    = LCL_VIZITE_CONFIG=>NAME-CLOSE
              IV_DEFAULT = 'X' ).

  " kurulum kapaliyi '-' diye saklar
  IF GV_CONF EQ 'X'.

    P_CLOSE = ABAP_TRUE.

  ENDIF.

AT SELECTION-SCREEN OUTPUT.

  LOOP AT SCREEN.

    IF SCREEN-NAME EQ 'P_PASS'.

      SCREEN-INVISIBLE = '1'.
      MODIFY SCREEN.

    ENDIF.

  ENDLOOP.

AT SELECTION-SCREEN.

  " sifre varyanta yazilmasin
  IF SY-UCOMM EQ 'SPOS'.

    CLEAR P_PASS.

  ENDIF.

  " ekrandan sifre arka plan isinin varyantina yazilmasin
  IF SY-UCOMM EQ 'SJOB' AND P_PASS IS NOT INITIAL.

    GV_CHECK = LCL_VIZITE_TEXT=>PICK(
      IV_EN = `Background jobs read the password from SM59 only`
      IV_TR = `Arka plan işi şifreyi yalnız SM59'dan okur` ).
    MESSAGE GV_CHECK TYPE 'E'.

  ENDIF.

  " tablo ve alan adi dinamik SELECT'e girer: yalniz ad karakterleri,
  " bosluk yok
  CONDENSE: P_IDTAB, P_IDFLD.
  CONCATENATE P_IDTAB P_IDFLD INTO GV_CHECK.

  IF GV_CHECK CN 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_/'.

    MESSAGE 'P_IDTAB / P_IDFLD ?' TYPE 'E'.

  ENDIF.

START-OF-SELECTION.

  PERFORM MAIN.

*&---------------------------------------------------------------------*
*&      Form  MAIN
*&---------------------------------------------------------------------*
FORM MAIN.

  DATA: LO_CLIENT TYPE REF TO LCL_VIZITE_CLIENT,
        LO_ERROR  TYPE REF TO LCX_VIZITE.

  DATA: LT_ALL      TYPE LIF_VIZITE=>TY_REPORTS,
        LT_REPORTS  TYPE LIF_VIZITE=>TY_REPORTS,
        LT_IDS      TYPE LCL_VIZITE_HR=>TY_IDS,
        LT_ABSENCES TYPE LCL_VIZITE_HR=>TY_ABSENCES,
        LT_POL      TYPE LCL_VIZITE_HR=>TY_DATES.

  DATA: LT_WP TYPE LCL_VIZITE_CONFIG=>TY_WORKPLACES.

  DATA: LS_SCREEN TYPE LIF_VIZITE=>TY_CREDENTIALS,
        LS_TYPES  TYPE LCL_VIZITE_HR=>TY_TYPES,
        LS_POL    LIKE LINE OF LT_POL,
        LS_REPORT TYPE LIF_VIZITE=>TY_REPORT.

  DATA: LV_TEXT  TYPE STRING,
        LV_CODE  TYPE STRING,
        LV_OK    TYPE ABAP_BOOL.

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

      LT_ALL = LO_CLIENT->SEARCH_BY_DATE( P_CUT ).

    CATCH LCX_VIZITE INTO LO_ERROR.

      LV_TEXT = LO_ERROR->GET_TEXT( ).
      MESSAGE LV_TEXT TYPE 'S' DISPLAY LIKE 'E'.
      RETURN.

  ENDTRY.

  LOOP AT LT_ALL INTO LS_REPORT.

    IF LT_POL IS INITIAL OR LS_REPORT-POL_DATE IN LT_POL.

      APPEND LS_REPORT TO LT_REPORTS.

    ENDIF.

    CLEAR: LS_REPORT.

  ENDLOOP.

  " isyeri, gercekten kullanilan kasa hedefinden bulunur
  LT_WP = LCL_VIZITE_CONFIG=>WORKPLACES( ).

  IF LT_WP IS NOT INITIAL.

    LV_CODE = LCL_VIZITE_CONFIG=>WORKPLACE_OF( P_KEY ).

    IF LV_CODE IS INITIAL.

      LV_TEXT = LCL_VIZITE_TEXT=>PICK(
        IV_EN = `Key destination is not a workplace of the setup`
        IV_TR = `Kasa hedefi kurulumdaki bir işyerine ait değil` ).
      MESSAGE LV_TEXT TYPE 'S' DISPLAY LIKE 'E'.
      RETURN.

    ENDIF.

    GT_AREAS = LCL_VIZITE_CONFIG=>AREAS( LV_CODE ).

    " birden cok isyerinde eslemesiz isyeri: herkes eslesirdi
    IF GT_AREAS IS INITIAL AND LINES( LT_WP ) GT 1.

      LV_TEXT = LCL_VIZITE_TEXT=>PICK(
        IV_EN = `This workplace has no personnel areas in the setup`
        IV_TR = `Bu işyerinin kurulumda personel alanı yok` ).
      MESSAGE LV_TEXT TYPE 'S' DISPLAY LIKE 'E'.
      RETURN.

    ENDIF.

  ENDIF.

  PERFORM READ_IDS USING LT_REPORTS
                   CHANGING LT_IDS LV_OK.

  IF LV_OK EQ ABAP_FALSE.

    RETURN.

  ENDIF.

  LS_TYPES-AW1 = P_AW1.
  LS_TYPES-AW2 = P_AW2.
  LS_TYPES-AW3 = P_AW3.
  LS_TYPES-AW4 = P_AW4.

  GV_RULE = LCL_VIZITE_CONFIG=>GET(
              IV_NAME    = LCL_VIZITE_CONFIG=>NAME-END_RULE
              IV_DEFAULT = 'END' ).

  GT_ITEMS = LCL_VIZITE_HR=>MAP( IT_REPORTS = LT_REPORTS
                                 IT_IDS     = LT_IDS
                                 IS_TYPES   = LS_TYPES
                                 IV_RULE    = GV_RULE
                                 IT_AREAS   = GT_AREAS ).

  " HR: cakismayi HR_INFOTYPE_OPERATION'in cakisma kurallari belirler
  GV_CONF = LCL_VIZITE_CONFIG=>GET(
              IV_NAME    = LCL_VIZITE_CONFIG=>NAME-OVERLAP
              IV_DEFAULT = 'SKIP' ).

  " ayni kayit hicbir kuralda ikinci kez yazilmaz
  PERFORM READ_ABSENCES CHANGING LT_ABSENCES LV_OK.

  IF LV_OK EQ ABAP_FALSE.

    " cakisma denetlenemedi: hicbir sey yazilmaz
    RETURN.

  ENDIF.

  IF GV_CONF EQ 'HR'.

    LV_OK = ABAP_TRUE.

  ELSE.

    LV_OK = ABAP_FALSE.

  ENDIF.

  CALL METHOD LCL_VIZITE_HR=>MARK_EXISTING
    EXPORTING
      IT_ABSENCES = LT_ABSENCES
      IV_EXACT    = LV_OK
    CHANGING
      CT_ITEMS    = GT_ITEMS.

  PERFORM CONFIRM_AND_WRITE USING LO_CLIENT.

  LV_TEXT = LCL_VIZITE_HR=>SUMMARY( GT_ITEMS ).
  MESSAGE LV_TEXT TYPE 'S'.

  PERFORM SHOW.

ENDFORM.

*&---------------------------------------------------------------------*
*&      Form  READ_IDS
*&---------------------------------------------------------------------*
FORM READ_IDS USING IT_REPORTS TYPE LIF_VIZITE=>TY_REPORTS
              CHANGING CT_IDS TYPE LCL_VIZITE_HR=>TY_IDS
                       CV_OK TYPE ABAP_BOOL.

  TYPES: BEGIN OF TY_ROW,
           PERNR TYPE N LENGTH 8,
           BEGDA TYPE D,
           ENDDA TYPE D,
         END OF TY_ROW.

  DATA: LO_ERROR TYPE REF TO CX_ROOT.

  TYPES: BEGIN OF TY_ORG,
           WERKS TYPE C LENGTH 4,
           BTRTL TYPE C LENGTH 4,
         END OF TY_ORG.

  DATA: LT_ROWS TYPE STANDARD TABLE OF TY_ROW,
        LT_ORG  TYPE STANDARD TABLE OF TY_ORG.

  DATA: LS_REPORT TYPE LIF_VIZITE=>TY_REPORT,
        LS_ORG    TYPE TY_ORG,
        LS_ROW    TYPE TY_ROW,
        LS_ID     TYPE LCL_VIZITE_HR=>TY_ID.

  DATA: LV_TABLE TYPE C LENGTH 30,
        LV_BEGIN TYPE D,
        LV_WHERE TYPE STRING,
        LV_TEXT  TYPE STRING,
        LV_YES   TYPE ABAP_BOOL.

  CV_OK = ABAP_TRUE.
  LV_TABLE = P_IDTAB.

  LOOP AT IT_REPORTS INTO LS_REPORT.

    " yalniz gecerli TC sorgulanir; WHERE metnine baska sey girmez
    LV_YES = LCL_VIZITE_UTIL=>IS_VALID_TCKN( LS_REPORT-TCKN ).

    IF LV_YES EQ ABAP_FALSE.

      CONTINUE.

    ENDIF.

    CONCATENATE P_IDFLD ` = '` LS_REPORT-TCKN `'` INTO LV_WHERE.

    CLEAR LT_ROWS.

    TRY.

        SELECT PERNR BEGDA ENDDA
          FROM (LV_TABLE)
          INTO CORRESPONDING FIELDS OF TABLE LT_ROWS
          WHERE (LV_WHERE).

      CATCH CX_SY_DYNAMIC_OSQL_ERROR INTO LO_ERROR.

        LV_TEXT = LO_ERROR->GET_TEXT( ).
        CONCATENATE P_IDTAB P_IDFLD LV_TEXT INTO LV_TEXT
                    SEPARATED BY SPACE.
        MESSAGE LV_TEXT TYPE 'S' DISPLAY LIKE 'E'.
        CV_OK = ABAP_FALSE.
        RETURN.

    ENDTRY.

    CALL METHOD LCL_VIZITE_HR=>PERIOD
      EXPORTING
        IS_REPORT = LS_REPORT
      IMPORTING
        EV_BEGIN  = LV_BEGIN.

    LOOP AT LT_ROWS INTO LS_ROW.

      CLEAR LS_ID.

      LS_ID-TCKN = LS_REPORT-TCKN.
      LS_ID-PERNR = LS_ROW-PERNR.
      LS_ID-BEGDA = LS_ROW-BEGDA.
      LS_ID-ENDDA = LS_ROW-ENDDA.

      " personel alani yalniz isyeri eslemesi varsa okunur
      IF GT_AREAS IS NOT INITIAL AND LV_BEGIN IS NOT INITIAL
         AND LV_BEGIN CO '0123456789'.

        CONCATENATE `PERNR = '` LS_ROW-PERNR `' AND BEGDA <= '`
                    LV_BEGIN `' AND ENDDA >= '` LV_BEGIN `'`
                    INTO LV_WHERE.
        CLEAR LT_ORG.

        TRY.

            SELECT WERKS BTRTL
              FROM ('PA0001')
              INTO CORRESPONDING FIELDS OF TABLE LT_ORG
              WHERE (LV_WHERE).

          CATCH CX_SY_DYNAMIC_OSQL_ERROR INTO LO_ERROR.

            CLEAR LT_ORG.

        ENDTRY.

        CLEAR LS_ORG.

        READ TABLE LT_ORG
             INTO LS_ORG
             INDEX 1.

        LS_ID-WERKS = LS_ORG-WERKS.
        LS_ID-BTRTL = LS_ORG-BTRTL.

      ENDIF.

      APPEND LS_ID TO CT_IDS.

      CLEAR: LS_ROW.

    ENDLOOP.

    CLEAR: LS_REPORT.

  ENDLOOP.

  CLEAR: LS_REPORT, LS_ROW, LS_ID.

ENDFORM.

*&---------------------------------------------------------------------*
*&      Form  READ_ABSENCES
*&---------------------------------------------------------------------*
FORM READ_ABSENCES CHANGING CT_ABSENCES
                            TYPE LCL_VIZITE_HR=>TY_ABSENCES
                            CV_OK TYPE ABAP_BOOL.

  DATA: LO_ERROR TYPE REF TO CX_ROOT.

  DATA: LT_ROWS TYPE LCL_VIZITE_HR=>TY_ABSENCES.

  DATA: LS_ITEM TYPE LCL_VIZITE_HR=>TY_ITEM.

  DATA: LV_WHERE TYPE STRING,
        LV_TEXT  TYPE STRING.

  CV_OK = ABAP_TRUE.

  LOOP AT GT_ITEMS INTO LS_ITEM
       WHERE STATUS EQ LCL_VIZITE_HR=>STATUS-MATCHED.

    CONCATENATE `PERNR = '` LS_ITEM-PERNR `' AND BEGDA <= '`
                LS_ITEM-ENDDA `' AND ENDDA >= '` LS_ITEM-BEGDA `'`
                INTO LV_WHERE.

    CLEAR LT_ROWS.

    TRY.

        SELECT PERNR SUBTY BEGDA ENDDA
          FROM ('PA2001')
          INTO CORRESPONDING FIELDS OF TABLE LT_ROWS
          WHERE (LV_WHERE).

      CATCH CX_SY_DYNAMIC_OSQL_ERROR INTO LO_ERROR.

        LV_TEXT = LO_ERROR->GET_TEXT( ).
        MESSAGE LV_TEXT TYPE 'S' DISPLAY LIKE 'E'.
        CV_OK = ABAP_FALSE.
        RETURN.

    ENDTRY.

    APPEND LINES OF LT_ROWS TO CT_ABSENCES.

    CLEAR: LS_ITEM.

  ENDLOOP.

  CLEAR: LS_ITEM.

ENDFORM.

*&---------------------------------------------------------------------*
*&      Form  CONFIRM_AND_WRITE
*&---------------------------------------------------------------------*
FORM CONFIRM_AND_WRITE USING IO_CLIENT TYPE REF TO LCL_VIZITE_CLIENT.

  DATA: LO_ERROR TYPE REF TO LCX_VIZITE.

  DATA: LS_ANSWER TYPE LIF_VIZITE=>TY_ANSWER.

  DATA: LV_TEXT   TYPE STRING,
        LV_QUEST  TYPE C LENGTH 400,
        LV_ANSWER TYPE C LENGTH 1,
        LV_CLOSE  TYPE ABAP_BOOL,
        LV_COUNT  TYPE I.

  FIELD-SYMBOLS: <LS_ITEM> TYPE LCL_VIZITE_HR=>TY_ITEM.

  LOOP AT GT_ITEMS TRANSPORTING NO FIELDS
       WHERE STATUS EQ LCL_VIZITE_HR=>STATUS-MATCHED.

    LV_COUNT = LV_COUNT + 1.

  ENDLOOP.

  IF LV_COUNT EQ 0.

    RETURN.

  ENDIF.

  " test: yalniz onizleme, HR'de deneme ayrica secilirse
  IF P_TEST EQ ABAP_TRUE AND P_SIM EQ ABAP_FALSE.

    RETURN.

  ENDIF.

  IF P_TEST EQ ABAP_FALSE AND SY-BATCH EQ ABAP_FALSE.

    LV_TEXT = LCL_VIZITE_HR=>SUMMARY( GT_ITEMS ).
    LV_QUEST = LCL_VIZITE_TEXT=>PICK(
      IV_EN = `Write the matched absences to PA2001?`
      IV_TR = `Eşleşen devamsızlıklar PA2001'e yazılsın mı?` ).
    CONCATENATE LV_TEXT LV_QUEST INTO LV_QUEST SEPARATED BY `. `.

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

  ENDIF.

  " kapatma yalniz canli calistirmada ve yetkiyle
  IF P_CLOSE EQ ABAP_TRUE AND P_TEST EQ ABAP_FALSE.

    LV_CLOSE = IO_CLIENT->HAS_AUTHORITY( LIF_VIZITE=>AUTH_CLOSE ).

  ENDIF.

  LOOP AT GT_ITEMS ASSIGNING <LS_ITEM>
       WHERE STATUS EQ LCL_VIZITE_HR=>STATUS-MATCHED.

    PERFORM WRITE_ABSENCE CHANGING <LS_ITEM>.

    IF <LS_ITEM>-STATUS EQ LCL_VIZITE_HR=>STATUS-WRITTEN
       AND LV_CLOSE EQ ABAP_TRUE.

      TRY.

          LS_ANSWER = IO_CLIENT->CLOSE_REPORT( <LS_ITEM>-MEDULA_ID ).
          CONCATENATE <LS_ITEM>-MESSAGE '; SGK' LS_ANSWER-CODE
                      LS_ANSWER-MESSAGE
                      INTO <LS_ITEM>-MESSAGE SEPARATED BY SPACE.

        CATCH LCX_VIZITE INTO LO_ERROR.

          LV_TEXT = LO_ERROR->GET_TEXT( ).
          CONCATENATE <LS_ITEM>-MESSAGE `; ` LV_TEXT
                      INTO <LS_ITEM>-MESSAGE.

      ENDTRY.

    ENDIF.

    CLEAR: LS_ANSWER.

  ENDLOOP.

  UNASSIGN <LS_ITEM>.

ENDFORM.

*&---------------------------------------------------------------------*
*&      Form  WRITE_ABSENCE
*&---------------------------------------------------------------------*
FORM WRITE_ABSENCE CHANGING CS_ITEM TYPE LCL_VIZITE_HR=>TY_ITEM.

  DATA: LR_RECORD TYPE REF TO DATA.

  DATA: LO_ERROR TYPE REF TO CX_ROOT.

  DATA: LS_RETURN TYPE BAPIRETURN1.

  DATA: LV_TEXT     TYPE STRING,
        LV_NOCOMMIT TYPE C LENGTH 1.

  FIELD-SYMBOLS: <LS_RECORD> TYPE ANY,
                 <LV_VALUE>  TYPE ANY.

  " P2001 dinamik: program HR'siz sistemde de aktive olur
  TRY.

      CREATE DATA LR_RECORD TYPE ('P2001').

    CATCH CX_SY_CREATE_DATA_ERROR INTO LO_ERROR.

      CS_ITEM-STATUS = LCL_VIZITE_HR=>STATUS-ERROR.
      CS_ITEM-MESSAGE = 'P2001 yok / not found (SAP HR?)'.
      RETURN.

  ENDTRY.

  ASSIGN LR_RECORD->* TO <LS_RECORD>.

  ASSIGN COMPONENT 'PERNR' OF STRUCTURE <LS_RECORD> TO <LV_VALUE>.
  <LV_VALUE> = CS_ITEM-PERNR.
  ASSIGN COMPONENT 'INFTY' OF STRUCTURE <LS_RECORD> TO <LV_VALUE>.
  <LV_VALUE> = '2001'.
  ASSIGN COMPONENT 'SUBTY' OF STRUCTURE <LS_RECORD> TO <LV_VALUE>.
  <LV_VALUE> = CS_ITEM-AWART.
  ASSIGN COMPONENT 'AWART' OF STRUCTURE <LS_RECORD> TO <LV_VALUE>.
  <LV_VALUE> = CS_ITEM-AWART.
  ASSIGN COMPONENT 'BEGDA' OF STRUCTURE <LS_RECORD> TO <LV_VALUE>.
  <LV_VALUE> = CS_ITEM-BEGDA.
  ASSIGN COMPONENT 'ENDDA' OF STRUCTURE <LS_RECORD> TO <LV_VALUE>.
  <LV_VALUE> = CS_ITEM-ENDDA.

  UNASSIGN <LV_VALUE>.

  " test: HR denetler, kayit geri alinir
  LV_NOCOMMIT = P_TEST.

  TRY.

      CALL FUNCTION 'BAPI_EMPLOYEE_ENQUEUE'
        EXPORTING
          NUMBER = CS_ITEM-PERNR
        IMPORTING
          RETURN = LS_RETURN.

      IF LS_RETURN-TYPE CA 'EA'.

        CS_ITEM-STATUS = LCL_VIZITE_HR=>STATUS-ERROR.
        CS_ITEM-MESSAGE = LS_RETURN-MESSAGE.
        RETURN.

      ENDIF.

      CLEAR LS_RETURN.

      CALL FUNCTION 'HR_INFOTYPE_OPERATION'
        EXPORTING
          INFTY         = '2001'
          NUMBER        = CS_ITEM-PERNR
          SUBTYPE       = CS_ITEM-AWART
          VALIDITYEND   = CS_ITEM-ENDDA
          VALIDITYBEGIN = CS_ITEM-BEGDA
          RECORD        = <LS_RECORD>
          OPERATION     = 'INS'
          NOCOMMIT      = LV_NOCOMMIT
        IMPORTING
          RETURN        = LS_RETURN.

      IF P_TEST EQ ABAP_TRUE.

        ROLLBACK WORK.

        " geri alinan kayit HR tamponunda kalmasin
        CALL FUNCTION 'HR_PSBUFFER_INITIALIZE'.

      ENDIF.

    CATCH CX_SY_DYN_CALL_ERROR INTO LO_ERROR.

      LV_TEXT = LO_ERROR->GET_TEXT( ).
      CS_ITEM-STATUS = LCL_VIZITE_HR=>STATUS-ERROR.
      CS_ITEM-MESSAGE = LV_TEXT.

  ENDTRY.

  " kilit her durumda kalkar
  TRY.

      CALL FUNCTION 'BAPI_EMPLOYEE_DEQUEUE'
        EXPORTING
          NUMBER = CS_ITEM-PERNR.

    CATCH CX_SY_DYN_CALL_ERROR INTO LO_ERROR.

      CLEAR LO_ERROR.

  ENDTRY.

  IF CS_ITEM-STATUS EQ LCL_VIZITE_HR=>STATUS-ERROR.

    RETURN.

  ENDIF.

  IF LS_RETURN-TYPE CA 'EA'.

    CS_ITEM-STATUS = LCL_VIZITE_HR=>STATUS-ERROR.
    CS_ITEM-MESSAGE = LS_RETURN-MESSAGE.

  ELSEIF P_TEST EQ ABAP_TRUE.

    CS_ITEM-STATUS = LCL_VIZITE_HR=>STATUS-CHECKED.
    LV_TEXT = LCL_VIZITE_HR=>STATUS_TEXT( CS_ITEM-STATUS ).
    CS_ITEM-MESSAGE = LV_TEXT.

  ELSE.

    CS_ITEM-STATUS = LCL_VIZITE_HR=>STATUS-WRITTEN.
    LV_TEXT = LCL_VIZITE_HR=>STATUS_TEXT( CS_ITEM-STATUS ).
    CS_ITEM-MESSAGE = LV_TEXT.

  ENDIF.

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
                           'PERNR' 'Pers.no.' 'Personel no'
                           CHANGING LT_FIELDCAT,
                           'AWART' 'Absence type' 'Devamsızlık türü'
                           CHANGING LT_FIELDCAT,
                           'BEGDA' 'From' 'Başlangıç'
                           CHANGING LT_FIELDCAT,
                           'ENDDA' 'To' 'Bitiş'
                           CHANGING LT_FIELDCAT,
                           'STATUS' 'Status' 'Durum'
                           CHANGING LT_FIELDCAT,
                           'MESSAGE' 'Message' 'Açıklama'
                           CHANGING LT_FIELDCAT.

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

    WHEN 'BEGDA' OR 'ENDDA'.

      LS_FIELD-INTTYPE = 'D'.
      LS_FIELD-DATATYPE = 'DATS'.
      LS_FIELD-OUTPUTLEN = 10.

    WHEN 'PERNR'.

      LS_FIELD-INTTYPE = 'N'.
      LS_FIELD-OUTPUTLEN = 8.

    WHEN OTHERS.

      LS_FIELD-INTTYPE = 'C'.

  ENDCASE.

  APPEND LS_FIELD TO CT_FIELDCAT.

ENDFORM.

*&---------------------------------------------------------------------*
*&      Form  SET_TEXTS
*&---------------------------------------------------------------------*
FORM SET_TEXTS.

  DATA: LT_TEXTS TYPE STANDARD TABLE OF RSSELTEXTS.

  T_SEL = LCL_VIZITE_TEXT=>PICK( IV_EN = 'Open reports at SGK'
                                 IV_TR = 'SGK''daki açık raporlar' ).
  T_MAP = LCL_VIZITE_TEXT=>PICK( IV_EN = 'SAP HR'
                                 IV_TR = 'SAP HR' ).
  T_RUN = LCL_VIZITE_TEXT=>PICK( IV_EN = 'Run'
                                 IV_TR = 'Çalıştırma' ).
  T_CON = LCL_VIZITE_TEXT=>PICK(
            IV_EN = 'SGK connection (SM59 or typed here)'
            IV_TR = 'SGK bağlantısı (SM59 ya da buradan)' ).

  PERFORM ADD_TEXT USING:
    'P_CUT' 'P' 'Clinic date before' 'Poliklinik tarihi şundan önce'
            CHANGING LT_TEXTS,
    'S_POL' 'S' 'Clinic date' 'Poliklinik tarihi' CHANGING LT_TEXTS,
    'P_IDTAB' 'P' 'Table with TC number' 'TC numarası tablosu'
              CHANGING LT_TEXTS,
    'P_IDFLD' 'P' 'Field with TC number' 'TC numarası alanı'
              CHANGING LT_TEXTS,
    'P_AW1' 'P' 'Absence type: work accident'
            'Devamsızlık türü: iş kazası' CHANGING LT_TEXTS,
    'P_AW2' 'P' 'Absence type: occup. disease'
            'Devamsızlık türü: meslek hast.' CHANGING LT_TEXTS,
    'P_AW3' 'P' 'Absence type: illness'
            'Devamsızlık türü: hastalık' CHANGING LT_TEXTS,
    'P_AW4' 'P' 'Absence type: maternity'
            'Devamsızlık türü: analık' CHANGING LT_TEXTS,
    'P_TEST' 'P' 'Test run, write nothing'
             'Test, hiçbir şey yazma' CHANGING LT_TEXTS,
    'P_SIM' 'P' 'Test: try in HR, roll back'
            'Test: HR''de dene, geri al' CHANGING LT_TEXTS,
    'P_CLOSE' 'P' 'Mark written reports as read'
              'Yazılan raporu SGK''da kapat' CHANGING LT_TEXTS,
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
* Testler
*----------------------------------------------------------------------*
CLASS LTC_HR DEFINITION FINAL FOR TESTING.
  "#AU Risk_Level Harmless
  "#AU Duration Short

  PRIVATE SECTION.

    METHODS PERIOD_OUTPATIENT FOR TESTING.
    METHODS PERIOD_BOTH FOR TESTING.
    METHODS PERIOD_NONE FOR TESTING.
    METHODS MAPS_PERNR FOR TESTING.
    METHODS MARKS_EXISTING FOR TESTING.
    METHODS COUNTS FOR TESTING.
    METHODS END_BY_CONTROL_DATE FOR TESTING.
    METHODS OTHER_WORKPLACE FOR TESTING.
    METHODS EXACT_DUPLICATE_ONLY FOR TESTING.

    METHODS REPORTS
      RETURNING
        VALUE(RT_REPORTS) TYPE LIF_VIZITE=>TY_REPORTS .
    METHODS IDS
      RETURNING
        VALUE(RT_IDS) TYPE LCL_VIZITE_HR=>TY_IDS .
    METHODS TYPES
      RETURNING
        VALUE(RS_TYPES) TYPE LCL_VIZITE_HR=>TY_TYPES .

ENDCLASS.

CLASS LTC_HR IMPLEMENTATION.

  METHOD REPORTS.

    DATA: LS_REPORT TYPE LIF_VIZITE=>TY_REPORT.

    " 1: eslesir, 2: personel yok, 3: iki personel, 4: tur yok,
    " 5: tarih yok
    LS_REPORT-TCKN = '10000000146'.
    LS_REPORT-VAKA = '3'.
    LS_REPORT-MEDULA_ID = '900000000000000001'.
    LS_REPORT-AYK_BEGIN = '20261103'.
    LS_REPORT-AYK_END = '20261105'.
    APPEND LS_REPORT TO RT_REPORTS.

    LS_REPORT-TCKN = '22222222220'.
    LS_REPORT-MEDULA_ID = '900000000000000002'.
    APPEND LS_REPORT TO RT_REPORTS.

    LS_REPORT-TCKN = '11111111110'.
    LS_REPORT-MEDULA_ID = '900000000000000003'.
    APPEND LS_REPORT TO RT_REPORTS.

    LS_REPORT-TCKN = '10000000146'.
    LS_REPORT-VAKA = '2'.
    LS_REPORT-MEDULA_ID = '900000000000000004'.
    APPEND LS_REPORT TO RT_REPORTS.

    CLEAR: LS_REPORT-AYK_BEGIN, LS_REPORT-AYK_END.
    LS_REPORT-VAKA = '3'.
    LS_REPORT-MEDULA_ID = '900000000000000005'.
    APPEND LS_REPORT TO RT_REPORTS.

  ENDMETHOD.

  METHOD IDS.

    DATA: LS_ID TYPE LCL_VIZITE_HR=>TY_ID.

    LS_ID-TCKN = '10000000146'.
    LS_ID-PERNR = '00001001'.
    LS_ID-BEGDA = '20200101'.
    LS_ID-ENDDA = '99991231'.
    APPEND LS_ID TO RT_IDS.

    " ayni kisinin eski kaydi: rapor tarihinde gecerli degil
    LS_ID-PERNR = '00009999'.
    LS_ID-BEGDA = '20100101'.
    LS_ID-ENDDA = '20191231'.
    APPEND LS_ID TO RT_IDS.

    LS_ID-TCKN = '11111111110'.
    LS_ID-PERNR = '00001002'.
    LS_ID-BEGDA = '20200101'.
    LS_ID-ENDDA = '99991231'.
    APPEND LS_ID TO RT_IDS.

    LS_ID-PERNR = '00001003'.
    APPEND LS_ID TO RT_IDS.

  ENDMETHOD.

  METHOD TYPES.

    RS_TYPES-AW1 = '0210'.
    RS_TYPES-AW3 = '0200'.

  ENDMETHOD.

  METHOD PERIOD_OUTPATIENT.

    DATA: LS_REPORT TYPE LIF_VIZITE=>TY_REPORT.

    DATA: LV_BEGIN TYPE D,
          LV_END   TYPE D.

    LS_REPORT-AYK_BEGIN = '20261103'.
    LS_REPORT-AYK_END = '20261105'.

    CALL METHOD LCL_VIZITE_HR=>PERIOD
      EXPORTING
        IS_REPORT = LS_REPORT
      IMPORTING
        EV_BEGIN  = LV_BEGIN
        EV_END    = LV_END.

    CL_AUNIT_ASSERT=>ASSERT_EQUALS( ACT = LV_BEGIN
                                    EXP = '20261103' ).
    CL_AUNIT_ASSERT=>ASSERT_EQUALS( ACT = LV_END
                                    EXP = '20261105' ).

    CLEAR LS_REPORT.

    LS_REPORT-YAT_BEGIN = '20261110'.
    LS_REPORT-YAT_END = '20261114'.

    CALL METHOD LCL_VIZITE_HR=>PERIOD
      EXPORTING
        IS_REPORT = LS_REPORT
      IMPORTING
        EV_BEGIN  = LV_BEGIN
        EV_END    = LV_END.

    CL_AUNIT_ASSERT=>ASSERT_EQUALS( ACT = LV_BEGIN
                                    EXP = '20261110' ).
    CL_AUNIT_ASSERT=>ASSERT_EQUALS( ACT = LV_END
                                    EXP = '20261114' ).

  ENDMETHOD.

  METHOD PERIOD_BOTH.

    DATA: LS_REPORT TYPE LIF_VIZITE=>TY_REPORT.

    DATA: LV_BEGIN TYPE D,
          LV_END   TYPE D.

    " once yatarak, sonra ayakta
    LS_REPORT-YAT_BEGIN = '20261101'.
    LS_REPORT-YAT_END = '20261104'.
    LS_REPORT-AYK_BEGIN = '20261105'.
    LS_REPORT-AYK_END = '20261112'.

    CALL METHOD LCL_VIZITE_HR=>PERIOD
      EXPORTING
        IS_REPORT = LS_REPORT
      IMPORTING
        EV_BEGIN  = LV_BEGIN
        EV_END    = LV_END.

    CL_AUNIT_ASSERT=>ASSERT_EQUALS( ACT = LV_BEGIN
                                    EXP = '20261101' ).
    CL_AUNIT_ASSERT=>ASSERT_EQUALS( ACT = LV_END
                                    EXP = '20261112' ).

  ENDMETHOD.

  METHOD PERIOD_NONE.

    DATA: LS_REPORT TYPE LIF_VIZITE=>TY_REPORT.

    DATA: LV_BEGIN TYPE D,
          LV_END   TYPE D.

    LS_REPORT-AYK_BEGIN = '20261103'.

    CALL METHOD LCL_VIZITE_HR=>PERIOD
      EXPORTING
        IS_REPORT = LS_REPORT
      IMPORTING
        EV_BEGIN  = LV_BEGIN
        EV_END    = LV_END.

    CL_AUNIT_ASSERT=>ASSERT_INITIAL( LV_BEGIN ).
    CL_AUNIT_ASSERT=>ASSERT_INITIAL( LV_END ).

  ENDMETHOD.

  METHOD MAPS_PERNR.

    DATA: LT_REPORTS TYPE LIF_VIZITE=>TY_REPORTS,
          LT_IDS     TYPE LCL_VIZITE_HR=>TY_IDS,
          LT_ITEMS   TYPE LCL_VIZITE_HR=>TY_ITEMS.

    DATA: LS_TYPES TYPE LCL_VIZITE_HR=>TY_TYPES,
          LS_ITEM  TYPE LCL_VIZITE_HR=>TY_ITEM.

    LT_REPORTS = REPORTS( ).
    LT_IDS = IDS( ).
    LS_TYPES = TYPES( ).

    LT_ITEMS = LCL_VIZITE_HR=>MAP( IT_REPORTS = LT_REPORTS
                                   IT_IDS     = LT_IDS
                                   IS_TYPES   = LS_TYPES ).

    READ TABLE LT_ITEMS
         INTO LS_ITEM
         INDEX 1.

    CL_AUNIT_ASSERT=>ASSERT_EQUALS(
      ACT = LS_ITEM-STATUS
      EXP = LCL_VIZITE_HR=>STATUS-MATCHED ).
    CL_AUNIT_ASSERT=>ASSERT_EQUALS( ACT = LS_ITEM-PERNR
                                    EXP = '00001001' ).
    CL_AUNIT_ASSERT=>ASSERT_EQUALS( ACT = LS_ITEM-AWART
                                    EXP = '0200' ).
    CL_AUNIT_ASSERT=>ASSERT_EQUALS( ACT = LS_ITEM-MASKED
                                    EXP = '100******46' ).

    CLEAR LS_ITEM.

    READ TABLE LT_ITEMS
         INTO LS_ITEM
         INDEX 2.

    CL_AUNIT_ASSERT=>ASSERT_EQUALS(
      ACT = LS_ITEM-STATUS
      EXP = LCL_VIZITE_HR=>STATUS-NOT_FOUND ).

    CLEAR LS_ITEM.

    READ TABLE LT_ITEMS
         INTO LS_ITEM
         INDEX 3.

    CL_AUNIT_ASSERT=>ASSERT_EQUALS(
      ACT = LS_ITEM-STATUS
      EXP = LCL_VIZITE_HR=>STATUS-AMBIGUOUS ).

    CLEAR LS_ITEM.

    READ TABLE LT_ITEMS
         INTO LS_ITEM
         INDEX 4.

    CL_AUNIT_ASSERT=>ASSERT_EQUALS(
      ACT = LS_ITEM-STATUS
      EXP = LCL_VIZITE_HR=>STATUS-NO_TYPE ).

    CLEAR LS_ITEM.

    READ TABLE LT_ITEMS
         INTO LS_ITEM
         INDEX 5.

    CL_AUNIT_ASSERT=>ASSERT_EQUALS(
      ACT = LS_ITEM-STATUS
      EXP = LCL_VIZITE_HR=>STATUS-NO_PERIOD ).

  ENDMETHOD.

  METHOD MARKS_EXISTING.

    DATA: LT_REPORTS  TYPE LIF_VIZITE=>TY_REPORTS,
          LT_IDS      TYPE LCL_VIZITE_HR=>TY_IDS,
          LT_ITEMS    TYPE LCL_VIZITE_HR=>TY_ITEMS,
          LT_ABSENCES TYPE LCL_VIZITE_HR=>TY_ABSENCES.

    DATA: LS_TYPES   TYPE LCL_VIZITE_HR=>TY_TYPES,
          LS_ITEM    TYPE LCL_VIZITE_HR=>TY_ITEM,
          LS_ABSENCE TYPE LCL_VIZITE_HR=>TY_ABSENCE.

    LT_REPORTS = REPORTS( ).
    LT_IDS = IDS( ).
    LS_TYPES = TYPES( ).

    LT_ITEMS = LCL_VIZITE_HR=>MAP( IT_REPORTS = LT_REPORTS
                                   IT_IDS     = LT_IDS
                                   IS_TYPES   = LS_TYPES ).

    " baska personel ve cakismayan donem: dokunmaz
    LS_ABSENCE-PERNR = '00001002'.
    LS_ABSENCE-BEGDA = '20261103'.
    LS_ABSENCE-ENDDA = '20261103'.
    APPEND LS_ABSENCE TO LT_ABSENCES.

    LS_ABSENCE-PERNR = '00001001'.
    LS_ABSENCE-BEGDA = '20261101'.
    LS_ABSENCE-ENDDA = '20261102'.
    APPEND LS_ABSENCE TO LT_ABSENCES.

    CALL METHOD LCL_VIZITE_HR=>MARK_EXISTING
      EXPORTING
        IT_ABSENCES = LT_ABSENCES
      CHANGING
        CT_ITEMS    = LT_ITEMS.

    READ TABLE LT_ITEMS
         INTO LS_ITEM
         INDEX 1.

    CL_AUNIT_ASSERT=>ASSERT_EQUALS(
      ACT = LS_ITEM-STATUS
      EXP = LCL_VIZITE_HR=>STATUS-MATCHED ).

    " 5 Kasim'i kapsayan kayit: cakisir
    LS_ABSENCE-BEGDA = '20261105'.
    LS_ABSENCE-ENDDA = '20261110'.
    APPEND LS_ABSENCE TO LT_ABSENCES.

    CALL METHOD LCL_VIZITE_HR=>MARK_EXISTING
      EXPORTING
        IT_ABSENCES = LT_ABSENCES
      CHANGING
        CT_ITEMS    = LT_ITEMS.

    CLEAR LS_ITEM.

    READ TABLE LT_ITEMS
         INTO LS_ITEM
         INDEX 1.

    CL_AUNIT_ASSERT=>ASSERT_EQUALS(
      ACT = LS_ITEM-STATUS
      EXP = LCL_VIZITE_HR=>STATUS-EXISTS ).

  ENDMETHOD.

  METHOD COUNTS.

    DATA: LT_REPORTS TYPE LIF_VIZITE=>TY_REPORTS,
          LT_IDS     TYPE LCL_VIZITE_HR=>TY_IDS,
          LT_ITEMS   TYPE LCL_VIZITE_HR=>TY_ITEMS.

    DATA: LS_TYPES TYPE LCL_VIZITE_HR=>TY_TYPES.

    DATA: LV_TEXT TYPE STRING.

    LT_REPORTS = REPORTS( ).
    LT_IDS = IDS( ).
    LS_TYPES = TYPES( ).

    LT_ITEMS = LCL_VIZITE_HR=>MAP( IT_REPORTS = LT_REPORTS
                                   IT_IDS     = LT_IDS
                                   IS_TYPES   = LS_TYPES ).
    LV_TEXT = LCL_VIZITE_HR=>SUMMARY( LT_ITEMS ).

    IF LV_TEXT NE `5 found, 1 matched, 1 not found, 0 exist, 3 other`
       AND LV_TEXT NE
       `5 bulundu, 1 eşleşti, 1 bulunamadı, 0 zaten var, 3 diğer`.

      CL_AUNIT_ASSERT=>FAIL( MSG = LV_TEXT ).

    ENDIF.

  ENDMETHOD.

  METHOD END_BY_CONTROL_DATE.

    DATA: LS_REPORT TYPE LIF_VIZITE=>TY_REPORT.

    DATA: LV_BEGIN TYPE D,
          LV_END   TYPE D.

    LS_REPORT-AYK_BEGIN = '20261103'.
    LS_REPORT-AYK_END = '20261105'.
    LS_REPORT-KONTROL_DATE = '20261107'.

    CALL METHOD LCL_VIZITE_HR=>PERIOD
      EXPORTING
        IS_REPORT = LS_REPORT
        IV_RULE   = 'KONTROL'
      IMPORTING
        EV_BEGIN  = LV_BEGIN
        EV_END    = LV_END.

    CL_AUNIT_ASSERT=>ASSERT_EQUALS( ACT = LV_END
                                    EXP = '20261106' ).

    " varsayilan kural rapor bitisi
    CALL METHOD LCL_VIZITE_HR=>PERIOD
      EXPORTING
        IS_REPORT = LS_REPORT
      IMPORTING
        EV_BEGIN  = LV_BEGIN
        EV_END    = LV_END.

    CL_AUNIT_ASSERT=>ASSERT_EQUALS( ACT = LV_END
                                    EXP = '20261105' ).

  ENDMETHOD.

  METHOD OTHER_WORKPLACE.

    DATA: LT_REPORTS TYPE LIF_VIZITE=>TY_REPORTS,
          LT_IDS     TYPE LCL_VIZITE_HR=>TY_IDS,
          LT_ITEMS   TYPE LCL_VIZITE_HR=>TY_ITEMS,
          LT_AREAS   TYPE LCL_VIZITE_CONFIG=>TY_AREAS.

    DATA: LS_TYPES TYPE LCL_VIZITE_HR=>TY_TYPES,
          LS_ID    TYPE LCL_VIZITE_HR=>TY_ID,
          LS_ITEM  TYPE LCL_VIZITE_HR=>TY_ITEM.

    DATA: LV_AREA TYPE LCL_VIZITE_CONFIG=>TY_AREA.

    LT_REPORTS = REPORTS( ).
    DELETE LT_REPORTS FROM 2.
    LS_TYPES = TYPES( ).

    " ayni TC iki istihdam: biri bu isyerinde
    LS_ID-TCKN = '10000000146'.
    LS_ID-PERNR = '00001001'.
    LS_ID-BEGDA = '20200101'.
    LS_ID-ENDDA = '99991231'.
    LS_ID-WERKS = '2000'.
    LS_ID-BTRTL = '0001'.
    APPEND LS_ID TO LT_IDS.

    LS_ID-PERNR = '00001005'.
    LS_ID-WERKS = '1000'.
    LS_ID-BTRTL = '0002'.
    APPEND LS_ID TO LT_IDS.

    LV_AREA = '1000*'.
    APPEND LV_AREA TO LT_AREAS.

    LT_ITEMS = LCL_VIZITE_HR=>MAP( IT_REPORTS = LT_REPORTS
                                   IT_IDS     = LT_IDS
                                   IS_TYPES   = LS_TYPES
                                   IT_AREAS   = LT_AREAS ).

    READ TABLE LT_ITEMS
         INTO LS_ITEM
         INDEX 1.

    CL_AUNIT_ASSERT=>ASSERT_EQUALS(
      ACT = LS_ITEM-STATUS
      EXP = LCL_VIZITE_HR=>STATUS-MATCHED ).
    CL_AUNIT_ASSERT=>ASSERT_EQUALS( ACT = LS_ITEM-PERNR
                                    EXP = '00001005' ).

    " yalniz baska isyerinde: yazilmaz
    DELETE LT_IDS INDEX 2.

    LT_ITEMS = LCL_VIZITE_HR=>MAP( IT_REPORTS = LT_REPORTS
                                   IT_IDS     = LT_IDS
                                   IS_TYPES   = LS_TYPES
                                   IT_AREAS   = LT_AREAS ).

    CLEAR LS_ITEM.

    READ TABLE LT_ITEMS
         INTO LS_ITEM
         INDEX 1.

    CL_AUNIT_ASSERT=>ASSERT_EQUALS(
      ACT = LS_ITEM-STATUS
      EXP = LCL_VIZITE_HR=>STATUS-OTHER_WP ).

  ENDMETHOD.

  METHOD EXACT_DUPLICATE_ONLY.

    DATA: LT_REPORTS  TYPE LIF_VIZITE=>TY_REPORTS,
          LT_IDS      TYPE LCL_VIZITE_HR=>TY_IDS,
          LT_ITEMS    TYPE LCL_VIZITE_HR=>TY_ITEMS,
          LT_ABSENCES TYPE LCL_VIZITE_HR=>TY_ABSENCES.

    DATA: LS_TYPES   TYPE LCL_VIZITE_HR=>TY_TYPES,
          LS_ITEM    TYPE LCL_VIZITE_HR=>TY_ITEM,
          LS_ABSENCE TYPE LCL_VIZITE_HR=>TY_ABSENCE.

    LT_REPORTS = REPORTS( ).
    LT_IDS = IDS( ).
    LS_TYPES = TYPES( ).

    LT_ITEMS = LCL_VIZITE_HR=>MAP( IT_REPORTS = LT_REPORTS
                                   IT_IDS     = LT_IDS
                                   IS_TYPES   = LS_TYPES ).

    " cakisan ama ayni olmayan kayit: HR kuralinda HR karar verir
    LS_ABSENCE-PERNR = '00001001'.
    LS_ABSENCE-SUBTY = '0100'.
    LS_ABSENCE-BEGDA = '20261104'.
    LS_ABSENCE-ENDDA = '20261104'.
    APPEND LS_ABSENCE TO LT_ABSENCES.

    CALL METHOD LCL_VIZITE_HR=>MARK_EXISTING
      EXPORTING
        IT_ABSENCES = LT_ABSENCES
        IV_EXACT    = ABAP_TRUE
      CHANGING
        CT_ITEMS    = LT_ITEMS.

    READ TABLE LT_ITEMS
         INTO LS_ITEM
         INDEX 1.

    CL_AUNIT_ASSERT=>ASSERT_EQUALS(
      ACT = LS_ITEM-STATUS
      EXP = LCL_VIZITE_HR=>STATUS-MATCHED ).

    " ayni tur ve donem: ikinci kez yazilmaz
    LS_ABSENCE-SUBTY = '0200'.
    LS_ABSENCE-BEGDA = '20261103'.
    LS_ABSENCE-ENDDA = '20261105'.
    APPEND LS_ABSENCE TO LT_ABSENCES.

    CALL METHOD LCL_VIZITE_HR=>MARK_EXISTING
      EXPORTING
        IT_ABSENCES = LT_ABSENCES
        IV_EXACT    = ABAP_TRUE
      CHANGING
        CT_ITEMS    = LT_ITEMS.

    CLEAR LS_ITEM.

    READ TABLE LT_ITEMS
         INTO LS_ITEM
         INDEX 1.

    CL_AUNIT_ASSERT=>ASSERT_EQUALS(
      ACT = LS_ITEM-STATUS
      EXP = LCL_VIZITE_HR=>STATUS-EXISTS ).

  ENDMETHOD.

ENDCLASS.
