*&---------------------------------------------------------------------*
*& ZCHE_VIZITE_SETUP: SGK Vizite kurulumu ve sistem ayarlari
*& abap-sgk-vizite 0.1.0, https://github.com/Cheditte/abap-sgk-vizite
*& MIT License, Copyright (c) 2026 Ali Emre Altuntas
*&---------------------------------------------------------------------*
*& Kurulum: once include ZCHE_VIZITE_CORE, sonra SE38'de yeni bir
*& calistirilabilir program ZCHE_VIZITE_SETUP. Kurulumun ilk adimi.
*&
*& Goster: etkin ayarlar, her degerin kaynagi (kurulum / varsayilan),
*&   SM59, yetki, TC alani ve devamsizlik turu denetimleri. SGK'ya
*&   gitmez, hicbir sey degistirmez.
*& Kaydet: ayarlari TVARVC'ye (STVARV) yazar; SGK hedefini ve isyerinin
*&   kasa hedefini SM59'da olusturur ya da gunceller. Sifre alani
*&   gizlidir; bos birakilirsa kayitli sifre korunur, hic gosterilmez.
*&   TVARVC'ye sifre yazilmaz. Tasima: STVARV'de "Tasi".
*& Baglanti testi: yalniz wsLogin; veri okumaz, yazmaz.
*& STRUST'a sertifika yuklenmez; test eksik zinciri soyler.
*&---------------------------------------------------------------------*
REPORT ZCHE_VIZITE_SETUP LINE-SIZE 132.

TYPE-POOLS: ABAP, VRM.

INCLUDE ZCHE_VIZITE_CORE.

DATA: GV_AREA TYPE C LENGTH 8.

SELECTION-SCREEN BEGIN OF BLOCK B_ACT WITH FRAME TITLE T_ACT.
PARAMETERS: R_SHOW RADIOBUTTON GROUP ACT DEFAULT 'X',
            R_SAVE RADIOBUTTON GROUP ACT,
            R_TEST RADIOBUTTON GROUP ACT.
SELECTION-SCREEN END OF BLOCK B_ACT.

SELECTION-SCREEN BEGIN OF BLOCK B_ID WITH FRAME TITLE T_ID.
PARAMETERS: R_ID1 RADIOBUTTON GROUP ID USER-COMMAND IDS.
SELECTION-SCREEN COMMENT /5(70) C_ID1.
PARAMETERS: R_ID2 RADIOBUTTON GROUP ID.
SELECTION-SCREEN COMMENT /5(70) C_ID2.
PARAMETERS: R_ID3 RADIOBUTTON GROUP ID,
            P_IDTAB TYPE C LENGTH 30,
            P_IDFLD TYPE C LENGTH 30.
SELECTION-SCREEN END OF BLOCK B_ID.

SELECTION-SCREEN BEGIN OF BLOCK B_AW WITH FRAME TITLE T_AW.
PARAMETERS: P_AW1 TYPE C LENGTH 4,
            P_AW2 TYPE C LENGTH 4,
            P_AW3 TYPE C LENGTH 4,
            P_AW4 TYPE C LENGTH 4.
SELECTION-SCREEN END OF BLOCK B_AW.

SELECTION-SCREEN BEGIN OF BLOCK B_WP WITH FRAME TITLE T_WP.
PARAMETERS: P_ISY TYPE C LENGTH 10,
            P_USER TYPE C LENGTH 11,
            P_PASS TYPE C LENGTH 40 LOWER CASE.
SELECT-OPTIONS: S_AREA FOR GV_AREA NO INTERVALS.
SELECTION-SCREEN END OF BLOCK B_WP.

SELECTION-SCREEN BEGIN OF BLOCK B_DEF WITH FRAME TITLE T_DEF.
PARAMETERS: P_CLOSE AS CHECKBOX,
            P_ENDR TYPE C LENGTH 7 AS LISTBOX VISIBLE LENGTH 40,
            P_OVLP TYPE C LENGTH 4 AS LISTBOX VISIBLE LENGTH 40,
            P_LANG TYPE C LENGTH 1 AS LISTBOX VISIBLE LENGTH 20,
            P_MAX TYPE I,
            P_FULL AS CHECKBOX,
            P_DEST TYPE RFCDEST.
SELECTION-SCREEN END OF BLOCK B_DEF.

*----------------------------------------------------------------------*
* Kurulum mantigi (veritabanina, SM59'a, SGK'ya gitmez; test edilir)
*----------------------------------------------------------------------*
CLASS LCL_VIZITE_SETUP DEFINITION FINAL.

  PUBLIC SECTION.

    TYPES: BEGIN OF TY_SETTINGS,
             ID_TABLE TYPE C LENGTH 30,
             ID_FIELD TYPE C LENGTH 30,
             AW1      TYPE C LENGTH 4,
             AW2      TYPE C LENGTH 4,
             AW3      TYPE C LENGTH 4,
             AW4      TYPE C LENGTH 4,
             END_RULE TYPE C LENGTH 7,
             OVERLAP  TYPE C LENGTH 4,
             CLOSE    TYPE C LENGTH 1,
             LANGU    TYPE C LENGTH 1,
             MAX      TYPE I,
             FULL_TC  TYPE C LENGTH 1,
             DEST     TYPE RFCDEST,
           END OF TY_SETTINGS.

    CLASS-METHODS BUILD_ROWS
      IMPORTING
        !IS_SET        TYPE TY_SETTINGS
      RETURNING
        VALUE(RT_ROWS) TYPE LCL_VIZITE_CONFIG=>TY_ROWS .
    " ZCHE_VIZITE_WP satirlari: digerleri kalir, bu isyeri yenilenir
    CLASS-METHODS MERGE_WORKPLACE
      IMPORTING
        !IT_OLD        TYPE LCL_VIZITE_CONFIG=>TY_WORKPLACES
        !IV_CODE       TYPE CSEQUENCE
        !IV_KEY_DEST   TYPE RFCDEST
      RETURNING
        VALUE(RT_ROWS) TYPE LCL_VIZITE_CONFIG=>TY_ROWS .
    CLASS-METHODS AREA_ROWS
      IMPORTING
        !IV_CODE       TYPE CSEQUENCE
        !IT_AREAS      TYPE LCL_VIZITE_CONFIG=>TY_AREAS
      RETURNING
        VALUE(RT_ROWS) TYPE LCL_VIZITE_CONFIG=>TY_ROWS .
    " sifre bossa eski path prefix'tekini korur
    CLASS-METHODS BUILD_PREFIX
      IMPORTING
        !IV_USER      TYPE CSEQUENCE
        !IV_WORKPLACE TYPE CSEQUENCE
        !IV_PASSWORD  TYPE CSEQUENCE
        !IV_OLD       TYPE CSEQUENCE
      EXPORTING
        !EV_PREFIX    TYPE STRING
        !EV_ERROR     TYPE STRING .
    CLASS-METHODS KEY_DEST_NAME
      IMPORTING
        !IV_CODE       TYPE CSEQUENCE
      RETURNING
        VALUE(RV_DEST) TYPE RFCDEST .
    CLASS-METHODS CHECK_SETTINGS
      IMPORTING
        !IS_SET        TYPE TY_SETTINGS
      RETURNING
        VALUE(RV_TEXT) TYPE STRING .

  PRIVATE SECTION.

    CLASS-METHODS ADD
      IMPORTING
        !IV_NAME TYPE CSEQUENCE
        !IV_KIND TYPE CSEQUENCE DEFAULT 'P'
        !IV_LOW  TYPE CSEQUENCE
        !IV_HIGH TYPE CSEQUENCE OPTIONAL
      CHANGING
        !CT_ROWS TYPE LCL_VIZITE_CONFIG=>TY_ROWS .

ENDCLASS.

CLASS LCL_VIZITE_SETUP IMPLEMENTATION.

  METHOD ADD.

    DATA: LS_ROW TYPE LCL_VIZITE_CONFIG=>TY_ROW,
          LS_OLD TYPE LCL_VIZITE_CONFIG=>TY_ROW.

    DATA: LV_COUNT TYPE I.

    " ayni addaki satir sayisi NUMB olur
    LOOP AT CT_ROWS INTO LS_OLD WHERE NAME EQ IV_NAME.

      LV_COUNT = LV_COUNT + 1.

    ENDLOOP.

    LS_ROW-NAME = IV_NAME.
    LS_ROW-KIND = IV_KIND.
    LS_ROW-NUMB = LV_COUNT.

    IF IV_KIND EQ 'S'.

      LS_ROW-SIGN = 'I'.
      LS_ROW-OPTI = 'EQ'.

    ENDIF.

    LS_ROW-LOW = IV_LOW.
    LS_ROW-HIGH = IV_HIGH.
    APPEND LS_ROW TO CT_ROWS.

  ENDMETHOD.

  METHOD BUILD_ROWS.

    DATA: LV_MAX TYPE STRING.

    ADD( EXPORTING IV_NAME = LCL_VIZITE_CONFIG=>NAME-ID_TABLE
                   IV_LOW  = IS_SET-ID_TABLE
         CHANGING  CT_ROWS = RT_ROWS ).
    ADD( EXPORTING IV_NAME = LCL_VIZITE_CONFIG=>NAME-ID_FIELD
                   IV_LOW  = IS_SET-ID_FIELD
         CHANGING  CT_ROWS = RT_ROWS ).
    ADD( EXPORTING IV_NAME = LCL_VIZITE_CONFIG=>NAME-AWART_1
                   IV_LOW  = IS_SET-AW1
         CHANGING  CT_ROWS = RT_ROWS ).
    ADD( EXPORTING IV_NAME = LCL_VIZITE_CONFIG=>NAME-AWART_2
                   IV_LOW  = IS_SET-AW2
         CHANGING  CT_ROWS = RT_ROWS ).
    ADD( EXPORTING IV_NAME = LCL_VIZITE_CONFIG=>NAME-AWART_3
                   IV_LOW  = IS_SET-AW3
         CHANGING  CT_ROWS = RT_ROWS ).
    ADD( EXPORTING IV_NAME = LCL_VIZITE_CONFIG=>NAME-AWART_4
                   IV_LOW  = IS_SET-AW4
         CHANGING  CT_ROWS = RT_ROWS ).
    ADD( EXPORTING IV_NAME = LCL_VIZITE_CONFIG=>NAME-END_RULE
                   IV_LOW  = IS_SET-END_RULE
         CHANGING  CT_ROWS = RT_ROWS ).
    ADD( EXPORTING IV_NAME = LCL_VIZITE_CONFIG=>NAME-OVERLAP
                   IV_LOW  = IS_SET-OVERLAP
         CHANGING  CT_ROWS = RT_ROWS ).

    " kapatma kapaliysa da kayit olmali, yoksa varsayilan X gelir
    IF IS_SET-CLOSE EQ ABAP_TRUE.

      ADD( EXPORTING IV_NAME = LCL_VIZITE_CONFIG=>NAME-CLOSE
                     IV_LOW  = 'X'
           CHANGING  CT_ROWS = RT_ROWS ).

    ELSE.

      ADD( EXPORTING IV_NAME = LCL_VIZITE_CONFIG=>NAME-CLOSE
                     IV_LOW  = '-'
           CHANGING  CT_ROWS = RT_ROWS ).

    ENDIF.

    ADD( EXPORTING IV_NAME = LCL_VIZITE_CONFIG=>NAME-LANGU
                   IV_LOW  = IS_SET-LANGU
         CHANGING  CT_ROWS = RT_ROWS ).

    LV_MAX = IS_SET-MAX.
    CONDENSE LV_MAX.

    ADD( EXPORTING IV_NAME = LCL_VIZITE_CONFIG=>NAME-MAX
                   IV_LOW  = LV_MAX
         CHANGING  CT_ROWS = RT_ROWS ).
    ADD( EXPORTING IV_NAME = LCL_VIZITE_CONFIG=>NAME-FULL_TC
                   IV_LOW  = IS_SET-FULL_TC
         CHANGING  CT_ROWS = RT_ROWS ).
    ADD( EXPORTING IV_NAME = LCL_VIZITE_CONFIG=>NAME-DEST
                   IV_LOW  = IS_SET-DEST
         CHANGING  CT_ROWS = RT_ROWS ).

  ENDMETHOD.

  METHOD MERGE_WORKPLACE.

    DATA: LS_OLD TYPE LCL_VIZITE_CONFIG=>TY_WORKPLACE.

    DATA: LV_CODE TYPE C LENGTH 10.

    LV_CODE = IV_CODE.
    CONDENSE LV_CODE NO-GAPS.

    LOOP AT IT_OLD INTO LS_OLD.

      IF LS_OLD-CODE NE LV_CODE.

        ADD( EXPORTING IV_NAME = LCL_VIZITE_CONFIG=>NAME-WP
                       IV_KIND = 'S'
                       IV_LOW  = LS_OLD-CODE
                       IV_HIGH = LS_OLD-KEY_DEST
             CHANGING  CT_ROWS = RT_ROWS ).

      ENDIF.

      CLEAR: LS_OLD.

    ENDLOOP.

    IF LV_CODE IS NOT INITIAL.

      ADD( EXPORTING IV_NAME = LCL_VIZITE_CONFIG=>NAME-WP
                     IV_KIND = 'S'
                     IV_LOW  = LV_CODE
                     IV_HIGH = IV_KEY_DEST
           CHANGING  CT_ROWS = RT_ROWS ).

    ENDIF.

  ENDMETHOD.

  METHOD AREA_ROWS.

    DATA: LV_AREA TYPE LCL_VIZITE_CONFIG=>TY_AREA,
          LV_NAME TYPE STRING.

    LV_NAME = LCL_VIZITE_CONFIG=>WP_NAME( IV_CODE ).

    LOOP AT IT_AREAS INTO LV_AREA.

      ADD( EXPORTING IV_NAME = LV_NAME
                     IV_KIND = 'S'
                     IV_LOW  = LV_AREA
           CHANGING  CT_ROWS = RT_ROWS ).

      CLEAR: LV_AREA.

    ENDLOOP.

  ENDMETHOD.

  METHOD BUILD_PREFIX.

    DATA: LO_ERROR TYPE REF TO LCX_VIZITE.

    DATA: LS_OLD TYPE LIF_VIZITE=>TY_CREDENTIALS.

    DATA: LV_USER     TYPE STRING,
          LV_WP       TYPE STRING,
          LV_PASSWORD TYPE STRING.

    CLEAR: EV_PREFIX, EV_ERROR.

    LV_USER = IV_USER.
    LV_WP = IV_WORKPLACE.
    LV_PASSWORD = IV_PASSWORD.
    CONDENSE: LV_USER NO-GAPS, LV_WP NO-GAPS.

    IF LV_PASSWORD IS INITIAL OR LV_USER IS INITIAL.

      " kayitli degerler; eski kasa bozuksa yenisi girilmeli
      TRY.

          LS_OLD = LCL_VIZITE_UTIL=>PARSE_KEY( IV_OLD ).

        CATCH LCX_VIZITE INTO LO_ERROR.

          CLEAR LS_OLD.

      ENDTRY.

      IF LV_PASSWORD IS INITIAL.

        LV_PASSWORD = LS_OLD-PASSWORD.

      ENDIF.

      IF LV_USER IS INITIAL.

        LV_USER = LS_OLD-USER.

      ENDIF.

    ENDIF.

    IF LV_USER IS INITIAL OR LV_WP IS INITIAL
       OR LV_PASSWORD IS INITIAL.

      EV_ERROR = LCL_VIZITE_TEXT=>PICK(
        IV_EN = `User, workplace code and password are needed`
        IV_TR = `Kullanıcı, işyeri kodu ve şifre gerekli` ).
      RETURN.

    ENDIF.

    IF LV_USER CA '/' OR LV_WP CA '/'.

      EV_ERROR = LCL_VIZITE_TEXT=>PICK(
        IV_EN = `User and workplace code cannot contain /`
        IV_TR = `Kullanıcı ve işyeri kodunda / olamaz` ).
      RETURN.

    ENDIF.

    CONCATENATE '/' LV_USER '/' LV_WP '/' LV_PASSWORD INTO EV_PREFIX.
    CLEAR: LV_PASSWORD, LS_OLD.

  ENDMETHOD.

  METHOD KEY_DEST_NAME.

    DATA: LV_CODE TYPE STRING.

    LV_CODE = IV_CODE.
    CONDENSE LV_CODE NO-GAPS.

    IF LV_CODE IS INITIAL.

      RV_DEST = LIF_VIZITE=>DEFAULT_KEY_DESTINATION.

    ELSE.

      CONCATENATE LIF_VIZITE=>DEFAULT_KEY_DESTINATION '_' LV_CODE
                  INTO RV_DEST.

    ENDIF.

  ENDMETHOD.

  METHOD CHECK_SETTINGS.

    DATA: LV_NAMES TYPE STRING.

    CONCATENATE IS_SET-ID_TABLE IS_SET-ID_FIELD INTO LV_NAMES.

    IF LV_NAMES CN 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_/'.

      RV_TEXT = LCL_VIZITE_TEXT=>PICK(
        IV_EN = `TC table or field name is not valid`
        IV_TR = `TC tablo ya da alan adı geçersiz` ).
      RETURN.

    ENDIF.

    IF IS_SET-MAX LT 1 OR IS_SET-MAX GT 50.

      RV_TEXT = LCL_VIZITE_TEXT=>PICK(
        IV_EN = `At most per run: 1-50`
        IV_TR = `Çalıştırma başına en çok: 1-50` ).
      RETURN.

    ENDIF.

    IF IS_SET-END_RULE NE 'END' AND IS_SET-END_RULE NE 'KONTROL'.

      RV_TEXT = `END_RULE: END / KONTROL`.
      RETURN.

    ENDIF.

    IF IS_SET-OVERLAP NE 'SKIP' AND IS_SET-OVERLAP NE 'HR'.

      RV_TEXT = `OVERLAP: SKIP / HR`.
      RETURN.

    ENDIF.

    IF IS_SET-LANGU NE SPACE AND IS_SET-LANGU NE 'T'
       AND IS_SET-LANGU NE 'E'.

      RV_TEXT = `LANGU: T / E`.
      RETURN.

    ENDIF.

  ENDMETHOD.

ENDCLASS.

DATA: GT_AREA_INI TYPE RANGE OF CHAR8.

DATA: GV_CONF    TYPE STRING,
      GV_ISY_INI TYPE C LENGTH 10,
      GV_COUNTED TYPE ABAP_BOOL.

INITIALIZATION.

  GV_CONF = LCL_VIZITE_CONFIG=>GET( LCL_VIZITE_CONFIG=>NAME-LANGU ).
  LCL_VIZITE_TEXT=>SET_LANGU( GV_CONF ).
  PERFORM SET_TEXTS.
  PERFORM LOAD_SCREEN.

AT SELECTION-SCREEN OUTPUT.

  PERFORM SET_SCREEN.

AT SELECTION-SCREEN ON VALUE-REQUEST FOR P_AW1.

  PERFORM F4_AWART USING 'P_AW1'.

AT SELECTION-SCREEN ON VALUE-REQUEST FOR P_AW2.

  PERFORM F4_AWART USING 'P_AW2'.

AT SELECTION-SCREEN ON VALUE-REQUEST FOR P_AW3.

  PERFORM F4_AWART USING 'P_AW3'.

AT SELECTION-SCREEN ON VALUE-REQUEST FOR P_AW4.

  PERFORM F4_AWART USING 'P_AW4'.

AT SELECTION-SCREEN.

  PERFORM CHECK_SCREEN.

START-OF-SELECTION.

  IF R_SAVE EQ ABAP_TRUE.

    PERFORM SAVE.

  ELSEIF R_TEST EQ ABAP_TRUE.

    PERFORM TEST.

  ENDIF.

  CLEAR P_PASS.

  PERFORM SHOW.

*&---------------------------------------------------------------------*
*&      Form  LOAD_SCREEN
*&---------------------------------------------------------------------*
*       Kayitli ayarlar ekrana; yoksa yerlesik varsayilanlar
*----------------------------------------------------------------------*
FORM LOAD_SCREEN.

  DATA: LT_WP    TYPE LCL_VIZITE_CONFIG=>TY_WORKPLACES,
        LT_AREAS TYPE LCL_VIZITE_CONFIG=>TY_AREAS.

  DATA: LS_WP   TYPE LCL_VIZITE_CONFIG=>TY_WORKPLACE,
        LS_AREA LIKE LINE OF S_AREA.

  DATA: LV_TABLE TYPE STRING,
        LV_FIELD TYPE STRING,
        LV_AREA  TYPE LCL_VIZITE_CONFIG=>TY_AREA.

  LV_TABLE = LCL_VIZITE_CONFIG=>GET(
               IV_NAME    = LCL_VIZITE_CONFIG=>NAME-ID_TABLE
               IV_DEFAULT = 'PA0770' ).
  LV_FIELD = LCL_VIZITE_CONFIG=>GET(
               IV_NAME    = LCL_VIZITE_CONFIG=>NAME-ID_FIELD
               IV_DEFAULT = 'MERNI' ).

  CLEAR: R_ID1, R_ID2, R_ID3.

  IF LV_TABLE EQ 'PA0770' AND LV_FIELD EQ 'MERNI'.

    R_ID1 = ABAP_TRUE.

  ELSEIF LV_TABLE EQ 'PA0002' AND LV_FIELD EQ 'PERID'.

    R_ID2 = ABAP_TRUE.

  ELSE.

    R_ID3 = ABAP_TRUE.
    P_IDTAB = LV_TABLE.
    P_IDFLD = LV_FIELD.

  ENDIF.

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

  IF GV_CONF EQ 'X'.

    P_CLOSE = ABAP_TRUE.

  ENDIF.

  GV_CONF = LCL_VIZITE_CONFIG=>GET(
              IV_NAME    = LCL_VIZITE_CONFIG=>NAME-END_RULE
              IV_DEFAULT = 'END' ).
  P_ENDR = GV_CONF.
  GV_CONF = LCL_VIZITE_CONFIG=>GET(
              IV_NAME    = LCL_VIZITE_CONFIG=>NAME-OVERLAP
              IV_DEFAULT = 'SKIP' ).
  P_OVLP = GV_CONF.
  GV_CONF = LCL_VIZITE_CONFIG=>GET( LCL_VIZITE_CONFIG=>NAME-LANGU ).
  P_LANG = GV_CONF.
  GV_CONF = LCL_VIZITE_CONFIG=>GET(
              IV_NAME    = LCL_VIZITE_CONFIG=>NAME-MAX
              IV_DEFAULT = '10' ).

  IF GV_CONF CO '0123456789 '.

    P_MAX = GV_CONF.

  ELSE.

    P_MAX = 10.

  ENDIF.
  GV_CONF = LCL_VIZITE_CONFIG=>GET( LCL_VIZITE_CONFIG=>NAME-FULL_TC ).
  P_FULL = GV_CONF.
  GV_CONF = LCL_VIZITE_CONFIG=>GET(
              IV_NAME    = LCL_VIZITE_CONFIG=>NAME-DEST
              IV_DEFAULT = LIF_VIZITE=>DEFAULT_DESTINATION ).
  P_DEST = GV_CONF.

  " tek isyeri kuruluysa ekrana gelir
  LT_WP = LCL_VIZITE_CONFIG=>WORKPLACES( ).

  IF LINES( LT_WP ) EQ 1.

    CLEAR LS_WP.

    READ TABLE LT_WP
         INTO LS_WP
         INDEX 1.

    P_ISY = LS_WP-CODE.
    GV_ISY_INI = P_ISY.
    LT_AREAS = LCL_VIZITE_CONFIG=>AREAS( LS_WP-CODE ).

    LOOP AT LT_AREAS INTO LV_AREA.

      CLEAR LS_AREA.

      LS_AREA-SIGN = 'I'.
      LS_AREA-OPTION = 'EQ'.
      LS_AREA-LOW = LV_AREA.
      APPEND LS_AREA TO S_AREA.
      APPEND LS_AREA TO GT_AREA_INI.

      CLEAR: LV_AREA.

    ENDLOOP.

  ENDIF.

ENDFORM.

*&---------------------------------------------------------------------*
*&      Form  GET_SETTINGS
*&---------------------------------------------------------------------*
FORM GET_SETTINGS CHANGING CS_SET TYPE LCL_VIZITE_SETUP=>TY_SETTINGS.

  CLEAR CS_SET.

  IF R_ID1 EQ ABAP_TRUE.

    CS_SET-ID_TABLE = 'PA0770'.
    CS_SET-ID_FIELD = 'MERNI'.

  ELSEIF R_ID2 EQ ABAP_TRUE.

    CS_SET-ID_TABLE = 'PA0002'.
    CS_SET-ID_FIELD = 'PERID'.

  ELSE.

    CS_SET-ID_TABLE = P_IDTAB.
    CS_SET-ID_FIELD = P_IDFLD.
    TRANSLATE CS_SET-ID_TABLE TO UPPER CASE.
    TRANSLATE CS_SET-ID_FIELD TO UPPER CASE.
    CONDENSE: CS_SET-ID_TABLE NO-GAPS, CS_SET-ID_FIELD NO-GAPS.

  ENDIF.

  CS_SET-AW1 = P_AW1.
  CS_SET-AW2 = P_AW2.
  CS_SET-AW3 = P_AW3.
  CS_SET-AW4 = P_AW4.
  CS_SET-END_RULE = P_ENDR.
  CS_SET-OVERLAP = P_OVLP.
  CS_SET-CLOSE = P_CLOSE.
  CS_SET-LANGU = P_LANG.
  CS_SET-MAX = P_MAX.
  CS_SET-FULL_TC = P_FULL.
  CS_SET-DEST = P_DEST.

ENDFORM.

*&---------------------------------------------------------------------*
*&      Form  SAVE
*&---------------------------------------------------------------------*
*       Ayarlar TVARVC'ye, hedefler SM59'a
*----------------------------------------------------------------------*
FORM SAVE.

  DATA: LT_ROWS  TYPE LCL_VIZITE_CONFIG=>TY_ROWS,
        LT_MORE  TYPE LCL_VIZITE_CONFIG=>TY_ROWS,
        LT_WP    TYPE LCL_VIZITE_CONFIG=>TY_WORKPLACES,
        LT_AREAS TYPE LCL_VIZITE_CONFIG=>TY_AREAS,
        LT_NAMES TYPE STANDARD TABLE OF TVARVC-NAME.

  DATA: LS_SET  TYPE LCL_VIZITE_SETUP=>TY_SETTINGS,
        LS_ROW  TYPE LCL_VIZITE_CONFIG=>TY_ROW,
        LS_DB   TYPE TVARVC,
        LS_AREA LIKE LINE OF S_AREA.

  DATA: LV_TEXT   TYPE STRING,
        LV_KEY    TYPE RFCDEST,
        LV_OLDKEY TYPE RFCDEST,
        LV_OLD    TYPE STRING,
        LV_PREFIX TYPE STRING,
        LV_NAME   TYPE TVARVC-NAME,
        LV_AREA   TYPE LCL_VIZITE_CONFIG=>TY_AREA,
        LV_KEYOK  TYPE ABAP_BOOL,
        LV_AREAS  TYPE ABAP_BOOL.

  PERFORM GET_SETTINGS CHANGING LS_SET.

  LV_TEXT = LCL_VIZITE_SETUP=>CHECK_SETTINGS( LS_SET ).

  IF LV_TEXT IS NOT INITIAL.

    MESSAGE LV_TEXT TYPE 'S' DISPLAY LIKE 'E'.
    RETURN.

  ENDIF.

  CALL FUNCTION 'VIEW_AUTHORITY_CHECK'
    EXPORTING
      VIEW_ACTION                    = 'U'
      VIEW_NAME                      = 'TVARVC'
    EXCEPTIONS
      INVALID_ACTION                 = 1
      NO_AUTHORITY                   = 2
      NO_CLIENTINDEPENDENT_AUTHORITY = 3
      TABLE_NOT_FOUND                = 4
      NO_LINEDEPENDENT_AUTHORITY     = 5
      OTHERS                         = 6.
  IF SY-SUBRC NE 0.

    LV_TEXT = LCL_VIZITE_TEXT=>PICK(
      IV_EN = `No authorization to change TVARVC (STVARV)`
      IV_TR = `TVARVC'yi (STVARV) değiştirme yetkiniz yok` ).
    MESSAGE LV_TEXT TYPE 'S' DISPLAY LIKE 'E'.
    RETURN.

  ENDIF.

  " 1. SGK hedefi: yoksa kurulur, varsa dokunulmaz
  PERFORM ENSURE_SGK_DEST.

  " 2. isyerinin kasa hedefi; isyeri satiri yalniz basarida yazilir
  IF P_ISY IS NOT INITIAL.

    LV_KEY = LCL_VIZITE_SETUP=>KEY_DEST_NAME( P_ISY ).

    PERFORM READ_PREFIX USING LV_KEY CHANGING LV_OLD.

    " yeni ad henuz yoksa eski kasa (tek isyerli kurulum) okunur
    IF LV_OLD IS INITIAL.

      LV_OLDKEY = LCL_VIZITE_CONFIG=>KEY_DEST( P_ISY ).

      IF LV_OLDKEY IS INITIAL.

        LV_OLDKEY = LIF_VIZITE=>DEFAULT_KEY_DESTINATION.

      ENDIF.

      PERFORM READ_PREFIX USING LV_OLDKEY CHANGING LV_OLD.

    ENDIF.

    CALL METHOD LCL_VIZITE_SETUP=>BUILD_PREFIX
      EXPORTING
        IV_USER      = P_USER
        IV_WORKPLACE = P_ISY
        IV_PASSWORD  = P_PASS
        IV_OLD       = LV_OLD
      IMPORTING
        EV_PREFIX    = LV_PREFIX
        EV_ERROR     = LV_TEXT.

    CLEAR: P_PASS, LV_OLD.

    IF LV_TEXT IS NOT INITIAL.

      WRITE: / LV_KEY, LV_TEXT.

    ELSE.

      PERFORM SAVE_DEST USING LV_KEY 'vizite-key.invalid' LV_PREFIX
                              ' ' 'abap-sgk-vizite: key, do not show'
                        CHANGING LV_KEYOK.

    ENDIF.

    CLEAR LV_PREFIX.

  ENDIF.

  " 3. TVARVC
  LT_ROWS = LCL_VIZITE_SETUP=>BUILD_ROWS( LS_SET ).

  IF LV_KEYOK EQ ABAP_TRUE.

    LT_WP = LCL_VIZITE_CONFIG=>WORKPLACES( ).
    LT_MORE = LCL_VIZITE_SETUP=>MERGE_WORKPLACE( IT_OLD      = LT_WP
                                                 IV_CODE     = P_ISY
                                                 IV_KEY_DEST = LV_KEY ).
    APPEND LINES OF LT_MORE TO LT_ROWS.

    LV_NAME = LCL_VIZITE_CONFIG=>NAME-WP.
    APPEND LV_NAME TO LT_NAMES.

    " alanlar bos ya da baska isyerinden kalmissa eskileri korunur
    LV_AREAS = ABAP_TRUE.

    IF S_AREA[] IS INITIAL
       OR ( GV_ISY_INI IS NOT INITIAL AND P_ISY NE GV_ISY_INI
            AND S_AREA[] EQ GT_AREA_INI[] ).

      LV_AREAS = ABAP_FALSE.

    ENDIF.

    IF LV_AREAS EQ ABAP_TRUE.

      LOOP AT S_AREA INTO LS_AREA.

        LV_AREA = LS_AREA-LOW.
        APPEND LV_AREA TO LT_AREAS.

        CLEAR: LS_AREA.

      ENDLOOP.

      LT_MORE = LCL_VIZITE_SETUP=>AREA_ROWS( IV_CODE  = P_ISY
                                             IT_AREAS = LT_AREAS ).
      APPEND LINES OF LT_MORE TO LT_ROWS.

      LV_NAME = LCL_VIZITE_CONFIG=>WP_NAME( P_ISY ).
      APPEND LV_NAME TO LT_NAMES.

    ENDIF.

  ENDIF.

  LOOP AT LT_ROWS INTO LS_ROW.

    APPEND LS_ROW-NAME TO LT_NAMES.

    CLEAR: LS_ROW.

  ENDLOOP.

  SORT LT_NAMES.
  DELETE ADJACENT DUPLICATES FROM LT_NAMES.

  " eski girisler silinir, yenileri yazilir
  LOOP AT LT_NAMES INTO LV_NAME.

    DELETE FROM TVARVC WHERE NAME EQ LV_NAME.

    CLEAR: LV_NAME.

  ENDLOOP.

  LOOP AT LT_ROWS INTO LS_ROW.

    CLEAR LS_DB.

    LS_DB-NAME = LS_ROW-NAME.
    LS_DB-TYPE = LS_ROW-KIND.
    LS_DB-NUMB = LS_ROW-NUMB.
    LS_DB-SIGN = LS_ROW-SIGN.
    LS_DB-OPTI = LS_ROW-OPTI.
    LS_DB-LOW = LS_ROW-LOW.
    LS_DB-HIGH = LS_ROW-HIGH.
    INSERT TVARVC FROM LS_DB.

    CLEAR: LS_ROW.

  ENDLOOP.

  COMMIT WORK.

  LV_TEXT = LCL_VIZITE_TEXT=>PICK(
    IV_EN = `Settings saved to TVARVC. Transport: STVARV, Transport`
    IV_TR = `Ayarlar TVARVC'ye yazıldı. Taşıma: STVARV, Taşı` ).
  WRITE: / LV_TEXT.

  " LOAD yeniden okusun
  CLEAR LT_ROWS.
  SELECT NAME TYPE NUMB SIGN OPTI LOW HIGH
    FROM TVARVC
    INTO TABLE LT_ROWS
    WHERE NAME LIKE 'ZCHE_VIZITE%'.
  LCL_VIZITE_CONFIG=>SET_ROWS( LT_ROWS ).

  ULINE.

ENDFORM.

*&---------------------------------------------------------------------*
*&      Form  ENSURE_SGK_DEST
*&---------------------------------------------------------------------*
*       Var olan hedef ezilmez (proxy, zaman asimi admin'in)
*----------------------------------------------------------------------*
FORM ENSURE_SGK_DEST.

  DATA: LO_BACKEND TYPE REF TO LCL_VIZITE_BACKEND,
        LO_ERROR   TYPE REF TO LCX_VIZITE.

  DATA: LV_TYPE TYPE RFCDES-RFCTYPE,
        LV_HOST TYPE STRING,
        LV_TEXT TYPE STRING,
        LV_OK   TYPE ABAP_BOOL.

  CREATE OBJECT LO_BACKEND.

  LV_TYPE = LO_BACKEND->LIF_VIZITE_BACKEND~DESTINATION_TYPE( P_DEST ).

  IF LV_TYPE IS INITIAL.

    PERFORM SAVE_DEST USING P_DEST LIF_VIZITE=>SGK_HOST
                            LIF_VIZITE=>SGK_PATH 'X'
                            'abap-sgk-vizite: SGK Vizite'
                      CHANGING LV_OK.
    RETURN.

  ENDIF.

  TRY.

      LV_HOST = LO_BACKEND->LIF_VIZITE_BACKEND~READ_HOST( P_DEST ).

    CATCH LCX_VIZITE INTO LO_ERROR.

      CLEAR LV_HOST.

  ENDTRY.

  TRANSLATE LV_HOST TO LOWER CASE.
  CONDENSE LV_HOST NO-GAPS.

  IF LV_TYPE EQ 'G' AND LV_HOST EQ LIF_VIZITE=>SGK_HOST.

    LV_TEXT = LCL_VIZITE_TEXT=>PICK(
      IV_EN = `SM59 exists and points to SGK; left unchanged`
      IV_TR = `SM59 var ve SGK'yı gösteriyor; değiştirilmedi` ).

  ELSE.

    LV_TEXT = LCL_VIZITE_TEXT=>PICK(
      IV_EN = `SM59 exists but is another destination; not changed`
      IV_TR = `Bu adla başka bir SM59 hedefi var; değiştirilmedi` ).

  ENDIF.

  WRITE: / P_DEST, LV_TEXT.

ENDFORM.

*&---------------------------------------------------------------------*
*&      Form  SAVE_DEST
*&---------------------------------------------------------------------*
*       Tip G hedef; once ekle, varsa guncelle
*----------------------------------------------------------------------*
FORM SAVE_DEST USING IV_NAME   TYPE RFCDEST
                     IV_HOST   TYPE CSEQUENCE
                     IV_PREFIX TYPE CSEQUENCE
                     IV_SSL    TYPE C
                     IV_DESC   TYPE CSEQUENCE
               CHANGING CV_OK  TYPE ABAP_BOOL.

  DATA: LV_HOST   TYPE RFCDISPLAY-RFCHOST,
        LV_PREFIX TYPE STRING,
        LV_SSL    TYPE RFCDISPLAY-RFCSNC,
        LV_AUTH   TYPE DESTAUTH,
        LV_ACTION TYPE C LENGTH 1,
        LV_ACTVT  TYPE C LENGTH 2,
        LV_SUBRC  TYPE SY-SUBRC,
        LV_TEXT   TYPE STRING.

  CLEAR CV_OK.

  LV_HOST = IV_HOST.
  LV_PREFIX = IV_PREFIX.
  LV_SSL = IV_SSL.
  LV_AUTH = IV_NAME.
  LV_ACTION = 'I'.
  LV_SUBRC = 2.

  DO 2 TIMES.

    " SM59 yonetim yetkisi; ekleme 01, degistirme 02
    IF LV_ACTION EQ 'I'.

      LV_ACTVT = '01'.

    ELSE.

      LV_ACTVT = '02'.

    ENDIF.

    AUTHORITY-CHECK OBJECT 'S_RFC_ADM'
      ID 'ACTVT'     FIELD LV_ACTVT
      ID 'RFC_TYPE'  FIELD 'G'
      ID 'RFCDEST'   FIELD IV_NAME
      ID 'ICF_VALUE' DUMMY.
    IF SY-SUBRC NE 0.

      LV_SUBRC = 2.
      EXIT.

    ENDIF.

    CALL FUNCTION 'RFC_MODIFY_HTTP_DEST_TO_EXT'
      EXPORTING
        DESTINATION               = IV_NAME
        ACTION                    = LV_ACTION
        SERVICENR                 = '443'
        SERVER                    = LV_HOST
        PATH_PREFIX               = LV_PREFIX
        SSLAPPLIC                 = 'ANONYM'
        SSL                       = LV_SSL
        AUTHORITY                 = LV_AUTH
        DESCRIPTION               = IV_DESC
      EXCEPTIONS
        DESTINATION_ALREADY_EXIST = 1
        OTHERS                    = 2.
    LV_SUBRC = SY-SUBRC.

    IF LV_SUBRC EQ 1 AND LV_ACTION EQ 'I'.

      LV_ACTION = 'U'.
      CONTINUE.

    ENDIF.

    EXIT.

  ENDDO.

  CLEAR LV_PREFIX.

  IF LV_SUBRC EQ 0.

    COMMIT WORK.
    CV_OK = ABAP_TRUE.
    LV_TEXT = LCL_VIZITE_TEXT=>PICK( IV_EN = `SM59 saved`
                                     IV_TR = `SM59 kaydedildi` ).

  ELSE.

    LV_TEXT = LCL_VIZITE_TEXT=>PICK(
      IV_EN = `SM59 not saved (S_RFC_ADM?); see manual SM59 steps`
      IV_TR = `SM59 kaydedilemedi (S_RFC_ADM?); elle SM59 adımları` ).

  ENDIF.

  WRITE: / IV_NAME, LV_TEXT.

ENDFORM.

*&---------------------------------------------------------------------*
*&      Form  READ_PREFIX
*&---------------------------------------------------------------------*
FORM READ_PREFIX USING IV_NAME TYPE RFCDEST
                 CHANGING CV_PREFIX TYPE STRING.

  CLEAR CV_PREFIX.

  CALL FUNCTION 'RFC_READ_HTTP_DESTINATION'
    EXPORTING
      DESTINATION             = IV_NAME
      AUTHORITY_CHECK         = SPACE
    IMPORTING
      PATH_PREFIX             = CV_PREFIX
    EXCEPTIONS
      AUTHORITY_NOT_AVAILABLE = 1
      DESTINATION_NOT_EXIST   = 2
      INFORMATION_FAILURE     = 3
      INTERNAL_FAILURE        = 4
      NO_HTTP_DESTINATION     = 5
      OTHERS                  = 6.
  IF SY-SUBRC NE 0.

    CLEAR CV_PREFIX.

  ENDIF.

ENDFORM.

*&---------------------------------------------------------------------*
*&      Form  TEST
*&---------------------------------------------------------------------*
*       Yalniz wsLogin
*----------------------------------------------------------------------*
FORM TEST.

  DATA: LO_CLIENT TYPE REF TO LCL_VIZITE_CLIENT,
        LO_ERROR  TYPE REF TO LCX_VIZITE.

  DATA: LV_KEY  TYPE RFCDEST,
        LV_TEXT TYPE STRING.

  LV_KEY = LCL_VIZITE_CONFIG=>KEY_DEST( P_ISY ).

  CREATE OBJECT LO_CLIENT
    EXPORTING
      IV_DESTINATION     = P_DEST
      IV_KEY_DESTINATION = LV_KEY.

  TRY.

      LO_CLIENT->TEST_LOGIN( ).
      LV_TEXT = LCL_VIZITE_TEXT=>PICK(
        IV_EN = `Logon to SGK works (token received, not shown)`
        IV_TR = `SGK girişi çalışıyor (token alındı, gösterilmez)` ).

    CATCH LCX_VIZITE INTO LO_ERROR.

      LV_TEXT = LO_ERROR->GET_TEXT( ).

  ENDTRY.

  WRITE: / LV_KEY, LV_TEXT.
  ULINE.

ENDFORM.

*&---------------------------------------------------------------------*
*&      Form  SHOW
*&---------------------------------------------------------------------*
*       Etkin ayarlar ve denetimler; ekran goruntusu icin
*----------------------------------------------------------------------*
FORM SHOW.

  DATA: LO_BACKEND TYPE REF TO LCL_VIZITE_BACKEND,
        LO_ERROR   TYPE REF TO LCX_VIZITE.

  DATA: LT_WP    TYPE LCL_VIZITE_CONFIG=>TY_WORKPLACES,
        LT_AREAS TYPE LCL_VIZITE_CONFIG=>TY_AREAS,
        LT_NAMES TYPE STRING_TABLE.

  DATA: LS_WP   TYPE LCL_VIZITE_CONFIG=>TY_WORKPLACE,
        LS_CRED TYPE LIF_VIZITE=>TY_CREDENTIALS.

  DATA: LV_NAME   TYPE STRING,
        LV_PART   TYPE STRING,
        LV_VALUE  TYPE STRING,
        LV_SOURCE TYPE STRING,
        LV_TEXT   TYPE STRING,
        LV_PREFIX TYPE STRING,
        LV_HOST   TYPE STRING,
        LV_AREA   TYPE LCL_VIZITE_CONFIG=>TY_AREA,
        LV_TYPE   TYPE RFCDES-RFCTYPE,
        LV_YES    TYPE ABAP_BOOL.

  CREATE OBJECT LO_BACKEND.

  LV_TEXT = LCL_VIZITE_TEXT=>PICK( IV_EN = `Effective settings`
                                   IV_TR = `Etkin ayarlar` ).
  FORMAT INTENSIFIED ON.
  WRITE: / LV_TEXT.
  FORMAT INTENSIFIED OFF.

  APPEND LCL_VIZITE_CONFIG=>NAME-DEST TO LT_NAMES.
  APPEND LCL_VIZITE_CONFIG=>NAME-ID_TABLE TO LT_NAMES.
  APPEND LCL_VIZITE_CONFIG=>NAME-ID_FIELD TO LT_NAMES.
  APPEND LCL_VIZITE_CONFIG=>NAME-AWART_1 TO LT_NAMES.
  APPEND LCL_VIZITE_CONFIG=>NAME-AWART_2 TO LT_NAMES.
  APPEND LCL_VIZITE_CONFIG=>NAME-AWART_3 TO LT_NAMES.
  APPEND LCL_VIZITE_CONFIG=>NAME-AWART_4 TO LT_NAMES.
  APPEND LCL_VIZITE_CONFIG=>NAME-END_RULE TO LT_NAMES.
  APPEND LCL_VIZITE_CONFIG=>NAME-OVERLAP TO LT_NAMES.
  APPEND LCL_VIZITE_CONFIG=>NAME-CLOSE TO LT_NAMES.
  APPEND LCL_VIZITE_CONFIG=>NAME-LANGU TO LT_NAMES.
  APPEND LCL_VIZITE_CONFIG=>NAME-MAX TO LT_NAMES.
  APPEND LCL_VIZITE_CONFIG=>NAME-FULL_TC TO LT_NAMES.

  LOOP AT LT_NAMES INTO LV_NAME.

    PERFORM DEFAULT_OF USING LV_NAME CHANGING LV_VALUE.

    LV_VALUE = LCL_VIZITE_CONFIG=>GET( IV_NAME    = LV_NAME
                                       IV_DEFAULT = LV_VALUE ).
    LV_SOURCE = LCL_VIZITE_CONFIG=>SOURCE_OF( LV_NAME ).

    WRITE: / LV_NAME, AT 33 LV_VALUE, AT 65 LV_SOURCE.

    CLEAR: LV_NAME, LV_VALUE, LV_SOURCE.

  ENDLOOP.

  SKIP.

  " isyerleri; sifre hic gosterilmez, kullanici maskeli
  LV_TEXT = LCL_VIZITE_TEXT=>PICK( IV_EN = `Workplaces`
                                   IV_TR = `İşyerleri` ).
  FORMAT INTENSIFIED ON.
  WRITE: / LV_TEXT.
  FORMAT INTENSIFIED OFF.

  LT_WP = LCL_VIZITE_CONFIG=>WORKPLACES( ).

  IF LT_WP IS INITIAL.

    CLEAR LS_WP.

    LS_WP-KEY_DEST = LIF_VIZITE=>DEFAULT_KEY_DESTINATION.
    APPEND LS_WP TO LT_WP.

  ENDIF.

  LOOP AT LT_WP INTO LS_WP.

    PERFORM READ_PREFIX USING LS_WP-KEY_DEST CHANGING LV_PREFIX.
    CLEAR LS_CRED.

    TRY.

        LS_CRED = LCL_VIZITE_UTIL=>PARSE_KEY( LV_PREFIX ).
        LV_TEXT = LCL_VIZITE_UTIL=>MASK_TCKN( LS_CRED-USER ).
        LV_PART = LCL_VIZITE_TEXT=>PICK( IV_EN = 'password set'
                                         IV_TR = 'şifre kayıtlı' ).
        CONCATENATE LV_TEXT '/' LS_CRED-WORKPLACE '/' LV_PART
                    INTO LV_TEXT SEPARATED BY SPACE.

      CATCH LCX_VIZITE INTO LO_ERROR.

        LV_TEXT = LCL_VIZITE_TEXT=>PICK(
          IV_EN = 'key missing or not /user/workplace/password'
          IV_TR = 'kasa yok ya da /kullanıcı/işyeri/şifre değil' ).

    ENDTRY.

    CLEAR: LV_PREFIX, LS_CRED.

    LV_YES = LO_BACKEND->LIF_VIZITE_BACKEND~HAS_AUTHORITY(
               LS_WP-KEY_DEST ).

    WRITE: / LS_WP-CODE, LS_WP-KEY_DEST, 'S_ICF:', LV_YES,
           / LV_TEXT.

    LT_AREAS = LCL_VIZITE_CONFIG=>AREAS( LS_WP-CODE ).

    LOOP AT LT_AREAS INTO LV_AREA.

      WRITE: /5 LV_AREA.

      CLEAR: LV_AREA.

    ENDLOOP.

    CLEAR: LS_WP.

  ENDLOOP.

  SKIP.

  LV_TEXT = LCL_VIZITE_TEXT=>PICK( IV_EN = `Checks`
                                   IV_TR = `Denetimler` ).
  FORMAT INTENSIFIED ON.
  WRITE: / LV_TEXT.
  FORMAT INTENSIFIED OFF.

  " SGK hedefi: var mi, G mi, SGK'yi mi gosteriyor
  LV_TYPE = LO_BACKEND->LIF_VIZITE_BACKEND~DESTINATION_TYPE( P_DEST ).

  TRY.

      LV_HOST = LO_BACKEND->LIF_VIZITE_BACKEND~READ_HOST( P_DEST ).

    CATCH LCX_VIZITE INTO LO_ERROR.

      CLEAR LV_HOST.

  ENDTRY.

  WRITE: / 'SM59', P_DEST, LV_TYPE, LV_HOST.

  " yetkiler
  LV_YES = LO_BACKEND->LIF_VIZITE_BACKEND~HAS_AUTHORITY(
             LIF_VIZITE=>AUTH_SEND ).
  WRITE: / 'S_ICF', LIF_VIZITE=>AUTH_SEND, LV_YES.
  LV_YES = LO_BACKEND->LIF_VIZITE_BACKEND~HAS_AUTHORITY(
             LIF_VIZITE=>AUTH_CLOSE ).
  WRITE: / 'S_ICF', LIF_VIZITE=>AUTH_CLOSE, LV_YES.

  " TC adaylari
  PERFORM COUNT_ID USING 'PA0770' 'MERNI' CHANGING LV_TEXT.
  WRITE: / LV_TEXT.
  PERFORM COUNT_ID USING 'PA0002' 'PERID' CHANGING LV_TEXT.
  WRITE: / LV_TEXT.

  " devamsizlik turleri
  PERFORM CHECK_AWART USING P_AW1.
  PERFORM CHECK_AWART USING P_AW2.
  PERFORM CHECK_AWART USING P_AW3.
  PERFORM CHECK_AWART USING P_AW4.

  " SAP HR var mi
  CALL METHOD CL_ABAP_TYPEDESCR=>DESCRIBE_BY_NAME
    EXPORTING
      P_NAME         = 'P2001'
    EXCEPTIONS
      TYPE_NOT_FOUND = 1
      OTHERS         = 2.
  IF SY-SUBRC EQ 0.

    WRITE: / 'P2001', 'OK'.

  ELSE.

    LV_TEXT = LCL_VIZITE_TEXT=>PICK(
      IV_EN = 'missing: no SAP HR, ZCHE_VIZITE_HR cannot write'
      IV_TR = 'yok: SAP HR yok, ZCHE_VIZITE_HR yazamaz' ).
    WRITE: / 'P2001', LV_TEXT.

  ENDIF.

ENDFORM.

*&---------------------------------------------------------------------*
*&      Form  DEFAULT_OF
*&---------------------------------------------------------------------*
FORM DEFAULT_OF USING IV_NAME TYPE STRING
                CHANGING CV_VALUE TYPE STRING.

  CASE IV_NAME.

    WHEN LCL_VIZITE_CONFIG=>NAME-DEST.

      CV_VALUE = LIF_VIZITE=>DEFAULT_DESTINATION.

    WHEN LCL_VIZITE_CONFIG=>NAME-ID_TABLE.

      CV_VALUE = 'PA0770'.

    WHEN LCL_VIZITE_CONFIG=>NAME-ID_FIELD.

      CV_VALUE = 'MERNI'.

    WHEN LCL_VIZITE_CONFIG=>NAME-END_RULE.

      CV_VALUE = 'END'.

    WHEN LCL_VIZITE_CONFIG=>NAME-OVERLAP.

      CV_VALUE = 'SKIP'.

    WHEN LCL_VIZITE_CONFIG=>NAME-CLOSE.

      CV_VALUE = 'X'.

    WHEN LCL_VIZITE_CONFIG=>NAME-MAX.

      CV_VALUE = '10'.

    WHEN OTHERS.

      CLEAR CV_VALUE.

  ENDCASE.

ENDFORM.

*&---------------------------------------------------------------------*
*&      Form  COUNT_ID
*&---------------------------------------------------------------------*
*       Bugun gecerli kayitlarda alan dolu mu, kaci gecerli TC
*       (degerler gosterilmez)
*----------------------------------------------------------------------*
FORM COUNT_ID USING IV_TABLE TYPE CSEQUENCE
                    IV_FIELD TYPE CSEQUENCE
              CHANGING CV_TEXT TYPE STRING.

  DATA: LO_ERROR TYPE REF TO CX_ROOT.

  DATA: LT_IDS TYPE STANDARD TABLE OF CHAR20.

  DATA: LV_ID     TYPE CHAR20,
        LV_TABLE  TYPE C LENGTH 30,
        LV_FIELDS TYPE STRING,
        LV_WHERE  TYPE STRING,
        LV_ALL    TYPE I,
        LV_VALID  TYPE I,
        LV_1      TYPE STRING,
        LV_2      TYPE STRING,
        LV_YES    TYPE ABAP_BOOL.

  LV_TABLE = IV_TABLE.
  LV_FIELDS = IV_FIELD.
  CONCATENATE IV_FIELD ` <> ' ' AND ENDDA >= '` SY-DATUM
              `' AND BEGDA <= '` SY-DATUM `'`
              INTO LV_WHERE.

  TRY.

      SELECT (LV_FIELDS)
        FROM (LV_TABLE)
        INTO TABLE LT_IDS
        UP TO 5000 ROWS
        WHERE (LV_WHERE).

    CATCH CX_SY_DYNAMIC_OSQL_ERROR INTO LO_ERROR.

      LV_1 = LCL_VIZITE_TEXT=>PICK( IV_EN = 'not in this system'
                                    IV_TR = 'bu sistemde yok' ).
      CONCATENATE IV_TABLE '-' IV_FIELD `: ` LV_1 INTO CV_TEXT.
      RETURN.

  ENDTRY.

  LOOP AT LT_IDS INTO LV_ID.

    LV_ALL = LV_ALL + 1.
    CONDENSE LV_ID NO-GAPS.
    LV_YES = LCL_VIZITE_UTIL=>IS_VALID_TCKN( LV_ID ).

    IF LV_YES EQ ABAP_TRUE.

      LV_VALID = LV_VALID + 1.

    ENDIF.

    CLEAR: LV_ID.

  ENDLOOP.

  CLEAR LT_IDS.

  LV_1 = LV_ALL.
  LV_2 = LV_VALID.
  CONDENSE: LV_1, LV_2.

  CV_TEXT = LCL_VIZITE_TEXT=>PICK(
    IV_EN = `&T-&F: &1 filled (first 5000), &2 valid TC numbers`
    IV_TR = `&T-&F: &1 dolu (ilk 5000), &2 geçerli TC` ).
  REPLACE '&T' IN CV_TEXT WITH IV_TABLE.
  REPLACE '&F' IN CV_TEXT WITH IV_FIELD.
  REPLACE '&1' IN CV_TEXT WITH LV_1.
  REPLACE '&2' IN CV_TEXT WITH LV_2.

ENDFORM.

*&---------------------------------------------------------------------*
*&      Form  CHECK_AWART
*&---------------------------------------------------------------------*
FORM CHECK_AWART USING IV_AWART TYPE CSEQUENCE.

  DATA: LO_ERROR TYPE REF TO CX_ROOT.

  DATA: LV_SUBTY TYPE C LENGTH 4,
        LV_WHERE TYPE STRING,
        LV_TEXT  TYPE STRING.

  IF IV_AWART IS INITIAL.

    RETURN.

  ENDIF.

  CONCATENATE `AWART = '` IV_AWART `'` INTO LV_WHERE.

  TRY.

      SELECT SINGLE AWART
        FROM ('T554S')
        INTO LV_SUBTY
        WHERE (LV_WHERE).

    CATCH CX_SY_DYNAMIC_OSQL_ERROR INTO LO_ERROR.

      SY-SUBRC = 4.

  ENDTRY.

  IF SY-SUBRC EQ 0.

    LV_TEXT = 'OK'.

  ELSE.

    LV_TEXT = LCL_VIZITE_TEXT=>PICK( IV_EN = 'not in T554S'
                                     IV_TR = 'T554S''te yok' ).

  ENDIF.

  WRITE: / 'AWART', IV_AWART, LV_TEXT.

ENDFORM.

*&---------------------------------------------------------------------*
*&      Form  F4_AWART
*&---------------------------------------------------------------------*
*       2001 alt tipleri ve metinleri (T554T)
*----------------------------------------------------------------------*
FORM F4_AWART USING IV_FIELD TYPE CSEQUENCE.

  TYPES: BEGIN OF TY_AW,
           AWART TYPE C LENGTH 4,
           ATEXT TYPE C LENGTH 25,
           MOABW TYPE N LENGTH 2,
         END OF TY_AW.

  DATA: LO_ERROR TYPE REF TO CX_ROOT.

  DATA: LT_AW TYPE STANDARD TABLE OF TY_AW.

  DATA: LV_WHERE TYPE STRING,
        LV_FIELD TYPE DYNFNAM.

  CONCATENATE `SPRSL = '` SY-LANGU `'` INTO LV_WHERE.

  TRY.

      SELECT MOABW AWART ATEXT
        FROM ('T554T')
        INTO CORRESPONDING FIELDS OF TABLE LT_AW
        WHERE (LV_WHERE).

    CATCH CX_SY_DYNAMIC_OSQL_ERROR INTO LO_ERROR.

      MESSAGE 'T554T ?' TYPE 'S' DISPLAY LIKE 'E'.
      RETURN.

  ENDTRY.

  SORT LT_AW BY AWART MOABW.
  LV_FIELD = IV_FIELD.

  CALL FUNCTION 'F4IF_INT_TABLE_VALUE_REQUEST'
    EXPORTING
      RETFIELD        = 'AWART'
      DYNPPROG        = SY-REPID
      DYNPNR          = SY-DYNNR
      DYNPROFIELD     = LV_FIELD
      VALUE_ORG       = 'S'
    TABLES
      VALUE_TAB       = LT_AW
    EXCEPTIONS
      PARAMETER_ERROR = 1
      NO_VALUES_FOUND = 2
      OTHERS          = 3.
  IF SY-SUBRC NE 0.

    CLEAR LT_AW.

  ENDIF.

ENDFORM.

*&---------------------------------------------------------------------*
*&      Form  SET_SCREEN
*&---------------------------------------------------------------------*
FORM SET_SCREEN.

  DATA: LT_VALUES TYPE VRM_VALUES.

  DATA: LS_VALUE TYPE VRM_VALUE.

  DATA: LV_TEXT TYPE STRING.

  " TC adaylari bir kez sayilir
  IF GV_COUNTED EQ ABAP_FALSE.

    GV_COUNTED = ABAP_TRUE.
    PERFORM COUNT_ID USING 'PA0770' 'MERNI' CHANGING LV_TEXT.
    C_ID1 = LV_TEXT.
    PERFORM COUNT_ID USING 'PA0002' 'PERID' CHANGING LV_TEXT.
    C_ID2 = LV_TEXT.

  ENDIF.

  LS_VALUE-KEY = 'END'.
  LS_VALUE-TEXT = LCL_VIZITE_TEXT=>PICK(
                    IV_EN = 'Report end'
                    IV_TR = 'Rapor bitişi' ).
  APPEND LS_VALUE TO LT_VALUES.
  LS_VALUE-KEY = 'KONTROL'.
  LS_VALUE-TEXT = LCL_VIZITE_TEXT=>PICK(
                    IV_EN = 'Day before back-to-work check'
                    IV_TR = 'İş başı kontrolünden bir gün önce' ).
  APPEND LS_VALUE TO LT_VALUES.

  PERFORM SET_LIST USING 'P_ENDR' LT_VALUES.
  CLEAR LT_VALUES.

  LS_VALUE-KEY = 'SKIP'.
  LS_VALUE-TEXT = LCL_VIZITE_TEXT=>PICK(
                    IV_EN = 'Overlap: skip'
                    IV_TR = 'Çakışma: yazma' ).
  APPEND LS_VALUE TO LT_VALUES.
  LS_VALUE-KEY = 'HR'.
  LS_VALUE-TEXT = LCL_VIZITE_TEXT=>PICK(
                    IV_EN = 'Overlap: HR collision rules'
                    IV_TR = 'Çakışma: HR çakışma kuralları' ).
  APPEND LS_VALUE TO LT_VALUES.

  PERFORM SET_LIST USING 'P_OVLP' LT_VALUES.
  CLEAR LT_VALUES.

  LS_VALUE-KEY = ' '.
  LS_VALUE-TEXT = LCL_VIZITE_TEXT=>PICK( IV_EN = 'Logon language'
                                         IV_TR = 'Oturum dili' ).
  APPEND LS_VALUE TO LT_VALUES.
  LS_VALUE-KEY = 'T'.
  LS_VALUE-TEXT = 'Türkçe'.
  APPEND LS_VALUE TO LT_VALUES.
  LS_VALUE-KEY = 'E'.
  LS_VALUE-TEXT = 'English'.
  APPEND LS_VALUE TO LT_VALUES.

  PERFORM SET_LIST USING 'P_LANG' LT_VALUES.
  CLEAR LT_VALUES.

  LOOP AT SCREEN.

    IF SCREEN-NAME EQ 'P_PASS'.

      SCREEN-INVISIBLE = '1'.

    ENDIF.

    IF ( SCREEN-NAME CS 'P_IDTAB' OR SCREEN-NAME CS 'P_IDFLD' )
       AND R_ID3 EQ ABAP_FALSE.

      SCREEN-INPUT = '0'.

    ENDIF.

    MODIFY SCREEN.

  ENDLOOP.

ENDFORM.

*&---------------------------------------------------------------------*
*&      Form  SET_LIST
*&---------------------------------------------------------------------*
FORM SET_LIST USING IV_ID     TYPE CSEQUENCE
                    IT_VALUES TYPE VRM_VALUES.

  DATA: LV_ID TYPE VRM_ID.

  LV_ID = IV_ID.

  CALL FUNCTION 'VRM_SET_VALUES'
    EXPORTING
      ID              = LV_ID
      VALUES          = IT_VALUES
    EXCEPTIONS
      ID_ILLEGAL_NAME = 1
      OTHERS          = 2.
  IF SY-SUBRC NE 0.

    RETURN.

  ENDIF.

ENDFORM.

*&---------------------------------------------------------------------*
*&      Form  CHECK_SCREEN
*&---------------------------------------------------------------------*
FORM CHECK_SCREEN.

  DATA: LS_SET  TYPE LCL_VIZITE_SETUP=>TY_SETTINGS,
        LS_AREA LIKE LINE OF S_AREA.

  DATA: LV_TEXT TYPE STRING.

  " sifre varyanta ve arka plan isine yazilmaz
  IF SY-UCOMM EQ 'SPOS'.

    CLEAR P_PASS.
    RETURN.

  ENDIF.

  IF SY-UCOMM EQ 'SJOB' AND P_PASS IS NOT INITIAL.

    LV_TEXT = LCL_VIZITE_TEXT=>PICK(
      IV_EN = `Run the setup in dialog when you type a password`
      IV_TR = `Şifre girildiyse kurulumu ön planda çalıştırın` ).
    MESSAGE LV_TEXT TYPE 'E'.

  ENDIF.

  IF SY-UCOMM NE 'ONLI' AND SY-UCOMM NE 'PRIN'.

    RETURN.

  ENDIF.

  PERFORM GET_SETTINGS CHANGING LS_SET.
  LV_TEXT = LCL_VIZITE_SETUP=>CHECK_SETTINGS( LS_SET ).

  IF LV_TEXT IS NOT INITIAL.

    MESSAGE LV_TEXT TYPE 'E'.

  ENDIF.

  IF P_DEST IS INITIAL.

    MESSAGE E055(00).

  ENDIF.

  " alan: yalniz dahil et, esit ya da desen
  LOOP AT S_AREA INTO LS_AREA.

    IF LS_AREA-SIGN NE 'I'
       OR ( LS_AREA-OPTION NE 'EQ' AND LS_AREA-OPTION NE 'CP' ).

      LV_TEXT = LCL_VIZITE_TEXT=>PICK(
        IV_EN = `Personnel areas: include, single values or patterns`
        IV_TR = `Personel alanı: yalnız dahil, tek değer ya da desen` ).
      MESSAGE LV_TEXT TYPE 'E'.

    ENDIF.

  ENDLOOP.

  IF P_ISY CN '0123456789 '.

    LV_TEXT = LCL_VIZITE_TEXT=>PICK(
      IV_EN = `Workplace code: digits only`
      IV_TR = `İşyeri kodu yalnız rakam` ).
    MESSAGE LV_TEXT TYPE 'E'.

  ENDIF.

ENDFORM.

*&---------------------------------------------------------------------*
*&      Form  SET_TEXTS
*&---------------------------------------------------------------------*
FORM SET_TEXTS.

  DATA: LT_TEXTS TYPE STANDARD TABLE OF RSSELTEXTS.

  T_ACT = LCL_VIZITE_TEXT=>PICK( IV_EN = 'What to do'
                                 IV_TR = 'Ne yapılsın' ).
  T_ID = LCL_VIZITE_TEXT=>PICK( IV_EN = 'Where is the TC number'
                                IV_TR = 'TC numarası nerede' ).
  T_AW = LCL_VIZITE_TEXT=>PICK(
           IV_EN = 'Absence type per case'
           IV_TR = 'Vaka başına devamsızlık türü' ).
  T_WP = LCL_VIZITE_TEXT=>PICK(
           IV_EN = 'Workplace (SGK) and personnel areas'
           IV_TR = 'İşyeri (SGK) ve personel alanları' ).
  T_DEF = LCL_VIZITE_TEXT=>PICK( IV_EN = 'Defaults'
                                 IV_TR = 'Varsayılanlar' ).

  PERFORM ADD_TEXT USING:
    'R_SHOW' 'P' 'Show settings and checks'
             'Ayarları, denetimleri göster' CHANGING LT_TEXTS,
    'R_SAVE' 'P' 'Save (TVARVC and SM59)' 'Kaydet (TVARVC ve SM59)'
             CHANGING LT_TEXTS,
    'R_TEST' 'P' 'Test the SGK logon' 'SGK girişini dene'
             CHANGING LT_TEXTS,
    'R_ID1' 'P' 'PA0770-MERNI' 'PA0770-MERNI' CHANGING LT_TEXTS,
    'R_ID2' 'P' 'PA0002-PERID' 'PA0002-PERID' CHANGING LT_TEXTS,
    'R_ID3' 'P' 'Other table and field' 'Başka tablo ve alan'
            CHANGING LT_TEXTS,
    'P_IDTAB' 'P' 'Table' 'Tablo' CHANGING LT_TEXTS,
    'P_IDFLD' 'P' 'Field' 'Alan' CHANGING LT_TEXTS,
    'P_AW1' 'P' 'Work accident' 'İş kazası' CHANGING LT_TEXTS,
    'P_AW2' 'P' 'Occupational disease' 'Meslek hastalığı'
            CHANGING LT_TEXTS,
    'P_AW3' 'P' 'Illness' 'Hastalık' CHANGING LT_TEXTS,
    'P_AW4' 'P' 'Maternity' 'Analık' CHANGING LT_TEXTS,
    'P_ISY' 'P' 'SGK workplace code' 'SGK işyeri kodu'
            CHANGING LT_TEXTS,
    'P_USER' 'P' 'Vizite user (else kept)'
             'Vizite kullanıcısı' CHANGING LT_TEXTS,
    'P_PASS' 'P' 'Password (else kept)' 'Şifre (boşsa korunur)'
             CHANGING LT_TEXTS,
    'S_AREA' 'S' 'Pers.area+subarea, ie 1000*'
             'Pers.alanı+alt alan, ör 1000*' CHANGING LT_TEXTS,
    'P_CLOSE' 'P' 'Close written reports at SGK'
              'Yazılan raporu SGK''da kapat' CHANGING LT_TEXTS,
    'P_ENDR' 'P' 'Absence end' 'Devamsızlık bitişi' CHANGING LT_TEXTS,
    'P_OVLP' 'P' 'Existing absences' 'Var olan devamsızlık'
             CHANGING LT_TEXTS,
    'P_LANG' 'P' 'Language' 'Dil' CHANGING LT_TEXTS,
    'P_MAX' 'P' 'Notices per run, at most'
            'Çalıştırmada en çok bildirim' CHANGING LT_TEXTS,
    'P_FULL' 'P' 'Allow full TC in lists'
             'Listede tam TC''ye izin ver' CHANGING LT_TEXTS,
    'P_DEST' 'P' 'SM59 SGK destination' 'SM59 SGK hedefi'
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
* Testler: TVARVC ve SM59'a dokunmaz
*----------------------------------------------------------------------*
CLASS LTC_SETUP DEFINITION FINAL FOR TESTING.
  "#AU Risk_Level Harmless
  "#AU Duration Short

  PRIVATE SECTION.

    METHODS ROWS_FOR_SETTINGS FOR TESTING.
    METHODS CLOSE_OFF_IS_KEPT FOR TESTING.
    METHODS KEEPS_OTHER_WORKPLACES FOR TESTING.
    METHODS AREA_ROWS_NUMBERED FOR TESTING.
    METHODS PREFIX_KEEPS_PASSWORD FOR TESTING.
    METHODS PREFIX_RULES FOR TESTING.
    METHODS KEY_NAMES FOR TESTING.
    METHODS REJECTS_BAD_SETTINGS FOR TESTING.

    METHODS SETTINGS
      RETURNING
        VALUE(RS_SET) TYPE LCL_VIZITE_SETUP=>TY_SETTINGS .

ENDCLASS.

CLASS LTC_SETUP IMPLEMENTATION.

  METHOD SETTINGS.

    RS_SET-ID_TABLE = 'PA0770'.
    RS_SET-ID_FIELD = 'MERNI'.
    RS_SET-AW3 = '0200'.
    RS_SET-END_RULE = 'END'.
    RS_SET-OVERLAP = 'SKIP'.
    RS_SET-CLOSE = 'X'.
    RS_SET-MAX = 10.
    RS_SET-DEST = 'ZCHE_VIZITE'.

  ENDMETHOD.

  METHOD ROWS_FOR_SETTINGS.

    DATA: LT_ROWS TYPE LCL_VIZITE_CONFIG=>TY_ROWS.

    DATA: LS_SET TYPE LCL_VIZITE_SETUP=>TY_SETTINGS.

    DATA: LV_VALUE TYPE STRING,
          LV_LINES TYPE I.

    LS_SET = SETTINGS( ).
    LT_ROWS = LCL_VIZITE_SETUP=>BUILD_ROWS( LS_SET ).

    LV_LINES = LINES( LT_ROWS ).
    CL_AUNIT_ASSERT=>ASSERT_EQUALS( ACT = LV_LINES
                                    EXP = 13 ).

    " okuyan taraf ayni degerleri gorur
    LCL_VIZITE_CONFIG=>SET_ROWS( LT_ROWS ).

    LV_VALUE = LCL_VIZITE_CONFIG=>GET(
                 LCL_VIZITE_CONFIG=>NAME-AWART_3 ).
    CL_AUNIT_ASSERT=>ASSERT_EQUALS( ACT = LV_VALUE
                                    EXP = `0200` ).

    LV_VALUE = LCL_VIZITE_CONFIG=>GET( LCL_VIZITE_CONFIG=>NAME-MAX ).
    CL_AUNIT_ASSERT=>ASSERT_EQUALS( ACT = LV_VALUE
                                    EXP = `10` ).

    LV_VALUE = LCL_VIZITE_CONFIG=>GET(
                 IV_NAME    = LCL_VIZITE_CONFIG=>NAME-CLOSE
                 IV_DEFAULT = 'X' ).
    CL_AUNIT_ASSERT=>ASSERT_EQUALS( ACT = LV_VALUE
                                    EXP = `X` ).

  ENDMETHOD.

  METHOD CLOSE_OFF_IS_KEPT.

    DATA: LT_ROWS TYPE LCL_VIZITE_CONFIG=>TY_ROWS.

    DATA: LS_SET TYPE LCL_VIZITE_SETUP=>TY_SETTINGS.

    DATA: LV_VALUE TYPE STRING.

    " kapali secim bos kalirsa varsayilan X geri gelirdi
    LS_SET = SETTINGS( ).
    CLEAR LS_SET-CLOSE.
    LT_ROWS = LCL_VIZITE_SETUP=>BUILD_ROWS( LS_SET ).
    LCL_VIZITE_CONFIG=>SET_ROWS( LT_ROWS ).

    LV_VALUE = LCL_VIZITE_CONFIG=>GET(
                 IV_NAME    = LCL_VIZITE_CONFIG=>NAME-CLOSE
                 IV_DEFAULT = 'X' ).

    IF LV_VALUE EQ 'X'.

      CL_AUNIT_ASSERT=>FAIL( MSG = 'close off lost' ).

    ENDIF.

  ENDMETHOD.

  METHOD KEEPS_OTHER_WORKPLACES.

    DATA: LT_OLD  TYPE LCL_VIZITE_CONFIG=>TY_WORKPLACES,
          LT_ROWS TYPE LCL_VIZITE_CONFIG=>TY_ROWS,
          LT_WP   TYPE LCL_VIZITE_CONFIG=>TY_WORKPLACES.

    DATA: LS_WP TYPE LCL_VIZITE_CONFIG=>TY_WORKPLACE.

    DATA: LV_LINES TYPE I,
          LV_DEST  TYPE RFCDEST.

    LS_WP-CODE = '1234'.
    LS_WP-KEY_DEST = 'ZCHE_VIZITE_KEY_1234'.
    APPEND LS_WP TO LT_OLD.
    LS_WP-CODE = '5678'.
    LS_WP-KEY_DEST = 'ESKI'.
    APPEND LS_WP TO LT_OLD.

    LT_ROWS = LCL_VIZITE_SETUP=>MERGE_WORKPLACE(
                IT_OLD      = LT_OLD
                IV_CODE     = '5678'
                IV_KEY_DEST = 'ZCHE_VIZITE_KEY_5678' ).

    LCL_VIZITE_CONFIG=>SET_ROWS( LT_ROWS ).
    LT_WP = LCL_VIZITE_CONFIG=>WORKPLACES( ).

    LV_LINES = LINES( LT_WP ).
    CL_AUNIT_ASSERT=>ASSERT_EQUALS( ACT = LV_LINES
                                    EXP = 2 ).

    LV_DEST = LCL_VIZITE_CONFIG=>KEY_DEST( '5678' ).
    CL_AUNIT_ASSERT=>ASSERT_EQUALS( ACT = LV_DEST
                                    EXP = 'ZCHE_VIZITE_KEY_5678' ).

    LV_DEST = LCL_VIZITE_CONFIG=>KEY_DEST( '1234' ).
    CL_AUNIT_ASSERT=>ASSERT_EQUALS( ACT = LV_DEST
                                    EXP = 'ZCHE_VIZITE_KEY_1234' ).

  ENDMETHOD.

  METHOD AREA_ROWS_NUMBERED.

    DATA: LT_AREAS TYPE LCL_VIZITE_CONFIG=>TY_AREAS,
          LT_ROWS  TYPE LCL_VIZITE_CONFIG=>TY_ROWS.

    DATA: LS_ROW TYPE LCL_VIZITE_CONFIG=>TY_ROW.

    DATA: LV_AREA TYPE LCL_VIZITE_CONFIG=>TY_AREA.

    LV_AREA = '1000*'.
    APPEND LV_AREA TO LT_AREAS.
    LV_AREA = '20000003'.
    APPEND LV_AREA TO LT_AREAS.

    LT_ROWS = LCL_VIZITE_SETUP=>AREA_ROWS( IV_CODE  = '1234'
                                           IT_AREAS = LT_AREAS ).

    READ TABLE LT_ROWS
         INTO LS_ROW
         INDEX 2.

    CL_AUNIT_ASSERT=>ASSERT_EQUALS( ACT = LS_ROW-NAME
                                    EXP = 'ZCHE_VIZITE_WP_1234' ).
    CL_AUNIT_ASSERT=>ASSERT_EQUALS( ACT = LS_ROW-NUMB
                                    EXP = '0001' ).
    CL_AUNIT_ASSERT=>ASSERT_EQUALS( ACT = LS_ROW-KIND
                                    EXP = 'S' ).
    CL_AUNIT_ASSERT=>ASSERT_EQUALS( ACT = LS_ROW-OPTI
                                    EXP = 'EQ' ).

  ENDMETHOD.

  METHOD PREFIX_KEEPS_PASSWORD.

    DATA: LV_PREFIX TYPE STRING,
          LV_ERROR  TYPE STRING.

    " yeni sifre yok: eskisi korunur, kullanici degisebilir
    CALL METHOD LCL_VIZITE_SETUP=>BUILD_PREFIX
      EXPORTING
        IV_USER      = '22222222220'
        IV_WORKPLACE = '1234'
        IV_PASSWORD  = ''
        IV_OLD       = '/11111111110/1234/es/ki'
      IMPORTING
        EV_PREFIX    = LV_PREFIX
        EV_ERROR     = LV_ERROR.

    CL_AUNIT_ASSERT=>ASSERT_INITIAL( LV_ERROR ).
    CL_AUNIT_ASSERT=>ASSERT_EQUALS( ACT = LV_PREFIX
                                    EXP = `/22222222220/1234/es/ki` ).

    " kullanici da bos: eskisi
    CALL METHOD LCL_VIZITE_SETUP=>BUILD_PREFIX
      EXPORTING
        IV_USER      = ''
        IV_WORKPLACE = '1234'
        IV_PASSWORD  = 'yeni'
        IV_OLD       = '/11111111110/1234/es/ki'
      IMPORTING
        EV_PREFIX    = LV_PREFIX
        EV_ERROR     = LV_ERROR.

    CL_AUNIT_ASSERT=>ASSERT_EQUALS( ACT = LV_PREFIX
                                    EXP = `/11111111110/1234/yeni` ).

  ENDMETHOD.

  METHOD PREFIX_RULES.

    DATA: LV_PREFIX TYPE STRING,
          LV_ERROR  TYPE STRING.

    " ilk kurulum, sifre yok
    CALL METHOD LCL_VIZITE_SETUP=>BUILD_PREFIX
      EXPORTING
        IV_USER      = '11111111110'
        IV_WORKPLACE = '1234'
        IV_PASSWORD  = ''
        IV_OLD       = ''
      IMPORTING
        EV_PREFIX    = LV_PREFIX
        EV_ERROR     = LV_ERROR.

    CL_AUNIT_ASSERT=>ASSERT_INITIAL( LV_PREFIX ).

    IF LV_ERROR IS INITIAL.

      CL_AUNIT_ASSERT=>FAIL( MSG = 'no password accepted' ).

    ENDIF.

    CALL METHOD LCL_VIZITE_SETUP=>BUILD_PREFIX
      EXPORTING
        IV_USER      = '111/1'
        IV_WORKPLACE = '1234'
        IV_PASSWORD  = 'x'
        IV_OLD       = ''
      IMPORTING
        EV_PREFIX    = LV_PREFIX
        EV_ERROR     = LV_ERROR.

    CL_AUNIT_ASSERT=>ASSERT_INITIAL( LV_PREFIX ).

    IF LV_ERROR IS INITIAL.

      CL_AUNIT_ASSERT=>FAIL( MSG = 'slash in user accepted' ).

    ENDIF.

  ENDMETHOD.

  METHOD KEY_NAMES.

    DATA: LV_DEST TYPE RFCDEST.

    LV_DEST = LCL_VIZITE_SETUP=>KEY_DEST_NAME( ' 1234 ' ).
    CL_AUNIT_ASSERT=>ASSERT_EQUALS( ACT = LV_DEST
                                    EXP = 'ZCHE_VIZITE_KEY_1234' ).

    LV_DEST = LCL_VIZITE_SETUP=>KEY_DEST_NAME( '' ).
    CL_AUNIT_ASSERT=>ASSERT_EQUALS( ACT = LV_DEST
                                    EXP = 'ZCHE_VIZITE_KEY' ).

  ENDMETHOD.

  METHOD REJECTS_BAD_SETTINGS.

    DATA: LS_SET TYPE LCL_VIZITE_SETUP=>TY_SETTINGS.

    DATA: LV_TEXT TYPE STRING.

    LS_SET = SETTINGS( ).
    LV_TEXT = LCL_VIZITE_SETUP=>CHECK_SETTINGS( LS_SET ).
    CL_AUNIT_ASSERT=>ASSERT_INITIAL( LV_TEXT ).

    " dinamik SELECT'e girecek ad
    LS_SET-ID_FIELD = 'MERNI OR 1'.
    LV_TEXT = LCL_VIZITE_SETUP=>CHECK_SETTINGS( LS_SET ).

    IF LV_TEXT IS INITIAL.

      CL_AUNIT_ASSERT=>FAIL( MSG = 'bad field name accepted' ).

    ENDIF.

    LS_SET = SETTINGS( ).
    LS_SET-MAX = 99.
    LV_TEXT = LCL_VIZITE_SETUP=>CHECK_SETTINGS( LS_SET ).

    IF LV_TEXT IS INITIAL.

      CL_AUNIT_ASSERT=>FAIL( MSG = 'max 99 accepted' ).

    ENDIF.

  ENDMETHOD.

ENDCLASS.
