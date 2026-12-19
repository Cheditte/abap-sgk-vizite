*&---------------------------------------------------------------------*
*& ZCHE_VIZITE_CORE: SGK Vizite web servisi, ortak cekirdek (INCLUDE)
*& abap-sgk-vizite 0.1.2, https://github.com/Cheditte/abap-sgk-vizite
*& MIT License, Copyright (c) 2026 Ali Emre Altuntas
*&---------------------------------------------------------------------*
*& Kurulum: SE38'de ZCHE_VIZITE_CORE adli "Include program" acin, bu
*& kaynagi yapistirip kaydedin. Raporlar INCLUDE zche_vizite_core ile
*& baslar: ZCHE_VIZITE (liste), ZCHE_VIZITE_HR (PA2001),
*& ZCHE_VIZITE_ONAY (calismazlik bildirimi). Hangisi lazimsa o kurulur.
*&
*& Servis: https://uyg.sgk.gov.tr/Ws_Vizite/services/ViziteGonder
*& SOAP 1.1, XML elle kurulur; proxy ve WSDL gerekmez.
*&
*& SM59, isyeri basina iki hedef (tur G):
*&   ZCHE_VIZITE      host uyg.sgk.gov.tr, port 443, SSL etkin,
*&                    path prefix /Ws_Vizite/services/ViziteGonder
*&   ZCHE_VIZITE_KEY  host vizite-key.invalid (hic cagrilmaz),
*&                    path prefix /<kullanici adi>/<isyeri kodu>/
*&                    <isyeri sifresi>
*& SGK sifreyi SOAP govdesinde ister, SM59 parola alani okunamaz.
*& Bu yuzden sifre kasa hedefinin path prefix'indedir (RFCDES'te duz
*& metin, SM59/SE16 yetkisi olan gorebilir). Istenirse sifre her
*& calistirmada ekrandan girilir, hicbir yere yazilmaz.
*& Yetki: S_ICF, ICF_FIELD = DEST, ICF_VALUE = kasa hedefinin adi.
*& SGK'ya yazmak icin ayrica ZCHE_VIZITE_ONAY / ZCHE_VIZITE_CLOSE.
*&
*& Klasik ABAP 7.00: satir ici tanim, kurucu ifade, string template
*& yok; satirlar 72 karakteri gecmez.
*&---------------------------------------------------------------------*

*----------------------------------------------------------------------*
* Tipler ve sabitler
*----------------------------------------------------------------------*
INTERFACE LIF_VIZITE.

  CONSTANTS: VERSION                 TYPE STRING VALUE `0.1.2`,
             DEFAULT_DESTINATION     TYPE RFCDEST VALUE 'ZCHE_VIZITE',
             DEFAULT_KEY_DESTINATION TYPE RFCDEST
                                     VALUE 'ZCHE_VIZITE_KEY',
             AUTH_SEND               TYPE STRING
                                     VALUE `ZCHE_VIZITE_ONAY`,
             AUTH_CLOSE              TYPE STRING
                                     VALUE `ZCHE_VIZITE_CLOSE`,
             NAMESPACE               TYPE STRING
                                     VALUE `http://service.com`,
             SGK_HOST                TYPE STRING
                                     VALUE `uyg.sgk.gov.tr`,
             SGK_PATH                TYPE STRING
               VALUE `/Ws_Vizite/services/ViziteGonder`,
             MAX_ROWS                TYPE I VALUE 100,
             TOKEN_SECONDS           TYPE I VALUE 1500.

  " SGK'nin kodlari (sonucKod) ve programin kendi kodlari
  CONSTANTS: BEGIN OF CODE,
               OK        TYPE STRING VALUE `0`,
               LOGIN     TYPE STRING VALUE `105`,
               EXPIRED   TYPE STRING VALUE `106`,
               PAID      TYPE STRING VALUE `905`,
               NO_DEST   TYPE STRING VALUE `NO_DEST`,
               NO_AUTH   TYPE STRING VALUE `NO_AUTH`,
               NO_KEY    TYPE STRING VALUE `NO_KEY`,
               NO_CONN   TYPE STRING VALUE `NO_CONN`,
               NO_TRUST  TYPE STRING VALUE `NO_TRUST`,
               BAD_HOST  TYPE STRING VALUE `BAD_HOST`,
               HTTP      TYPE STRING VALUE `HTTP_ERROR`,
               BAD_REPLY TYPE STRING VALUE `BAD_REPLY`,
               BAD_INPUT TYPE STRING VALUE `BAD_INPUT`,
             END OF CODE.

  TYPES: BEGIN OF TY_FIELD,
           NAME  TYPE STRING,
           VALUE TYPE STRING,
         END OF TY_FIELD,
         TY_FIELDS TYPE STANDARD TABLE OF TY_FIELD
                   WITH DEFAULT KEY,
         TY_ROWS   TYPE STANDARD TABLE OF TY_FIELDS
                   WITH DEFAULT KEY.

  TYPES: BEGIN OF TY_ANSWER,
           CODE    TYPE STRING,
           MESSAGE TYPE STRING,
         END OF TY_ANSWER.

  TYPES: BEGIN OF TY_HTTP,
           STATUS TYPE I,
           REASON TYPE STRING,
           BODY   TYPE STRING,
         END OF TY_HTTP.

  TYPES: BEGIN OF TY_CREDENTIALS,
           USER      TYPE STRING,
           WORKPLACE TYPE STRING,
           PASSWORD  TYPE STRING,
         END OF TY_CREDENTIALS.

  " Fields from open and approved report responses
  TYPES: BEGIN OF TY_REPORT,
           TCKN          TYPE STRING,
           AD            TYPE STRING,
           SOYAD         TYPE STRING,
           MEDULA_ID     TYPE STRING,
           TAKIP_NO      TYPE STRING,
           SIRA_NO       TYPE STRING,
           POL_DATE      TYPE D,
           YAT_BEGIN     TYPE D,
           YAT_END       TYPE D,
           AYK_BEGIN     TYPE D,
           AYK_END       TYPE D,
           KONTROL_DATE  TYPE D,
           DOGUM_ONCE    TYPE D,
           KAZA_DATE     TYPE D,
           RAPOR_END     TYPE D,
           BILDIRIM_DATE TYPE D,
           BASHEKIM_DATE TYPE D,
           STATUS        TYPE STRING,
           VAKA          TYPE STRING,
           VAKA_TEXT     TYPE STRING,
           TESIS_KODU    TYPE STRING,
           TESIS         TYPE STRING,
           ARSIV         TYPE STRING,
         END OF TY_REPORT,
         TY_REPORTS TYPE STANDARD TABLE OF TY_REPORT
                    WITH DEFAULT KEY.

  " onayliRaporlarDetay: bir raporun bildirimleri
  TYPES: BEGIN OF TY_DETAIL,
           MEDULA_ID   TYPE STRING,
           BILDIRIM_ID TYPE STRING,
           BEGIN       TYPE D,
           END         TYPE D,
           CALISTI     TYPE STRING,
           ISLEM_DATE  TYPE D,
           ODEME       TYPE STRING,
         END OF TY_DETAIL,
         TY_DETAILS TYPE STANDARD TABLE OF TY_DETAIL
                    WITH DEFAULT KEY.

  " raporOnay ve personelimDegildir icin
  TYPES: BEGIN OF TY_NOTICE,
           TCKN      TYPE STRING,
           VAKA      TYPE STRING,
           MEDULA_ID TYPE STRING,
           NITELIK   TYPE STRING,
           DATE      TYPE D,
         END OF TY_NOTICE.

ENDINTERFACE.

*----------------------------------------------------------------------*
* Hata: kod ve okunur metin
*----------------------------------------------------------------------*
CLASS LCX_VIZITE DEFINITION INHERITING FROM CX_STATIC_CHECK FINAL.

  PUBLIC SECTION.

    DATA: CODE TYPE STRING READ-ONLY,
          TEXT TYPE STRING READ-ONLY.

    METHODS CONSTRUCTOR
      IMPORTING
        !CODE TYPE STRING OPTIONAL
        !TEXT TYPE STRING OPTIONAL .
    METHODS IF_MESSAGE~GET_TEXT REDEFINITION .

ENDCLASS.

CLASS LCX_VIZITE IMPLEMENTATION.

  METHOD CONSTRUCTOR.

    SUPER->CONSTRUCTOR( ).
    ME->CODE = CODE.
    ME->TEXT = TEXT.

  ENDMETHOD.

  METHOD IF_MESSAGE~GET_TEXT.

    RESULT = TEXT.

  ENDMETHOD.

ENDCLASS.

*----------------------------------------------------------------------*
* Metinler: SGK yalniz Turkiye'de, metinler Turkce
*----------------------------------------------------------------------*
CLASS LCL_VIZITE_TEXT DEFINITION FINAL.

  PUBLIC SECTION.

    CLASS-METHODS GET
      IMPORTING
        !IV_KEY        TYPE CSEQUENCE
        !IV_1          TYPE CSEQUENCE OPTIONAL
        !IV_2          TYPE CSEQUENCE OPTIONAL
      RETURNING
        VALUE(RV_TEXT) TYPE STRING .

ENDCLASS.

CLASS LCL_VIZITE_TEXT IMPLEMENTATION.

  METHOD GET.

    DATA: LV_TR    TYPE STRING,
          LV_VALUE TYPE STRING.

    CASE IV_KEY.

      WHEN 'NO_DEST'.

        LV_TR = `SM59 hedefi &1 yok ya da G tipinde değil`.

      WHEN 'NO_AUTH'.

        LV_TR = `Yetki yok: S_ICF, DEST, &1`.

      WHEN 'NO_KEY'.

        LV_TR = `&1 path prefix'i /kullanıcı/işyeri kodu/şifre olmalı`.

      WHEN 'NO_CONN'.

        LV_TR = `SGK'dan cevap gelmedi: &1`.

      WHEN 'NO_TRUST'.

        CONCATENATE `STRUST uyg.sgk.gov.tr'ye güvenmiyor: kök`
                    ` sertifikasını STRUST'ta SSL istemci Anonim`
                    ` PSE'sine ekleyin`
                    INTO LV_TR.

      WHEN 'BAD_TLS'.

        CONCATENATE `&1 SSL ve 443 portu değil;`
                    ` şifre gönderilmedi`
                    INTO LV_TR.

      WHEN 'BAD_HOST'.

        CONCATENATE `&1 uyg.sgk.gov.tr'yi göstermiyor (&2);`
                    ` şifre gönderilmedi`
                    INTO LV_TR.

      WHEN 'HTTP'.

        LV_TR = `SGK HTTP &1 &2 döndü`.

      WHEN 'BAD_REPLY'.

        LV_TR = `SGK'nın cevabı okunamadı: &1`.

      WHEN 'SGK'.

        LV_TR = `SGK &1: &2`.

      WHEN 'UNSURE'.

        CONCATENATE `SGK işlemiş olabilir; yeniden göndermeden`
                    ` önce Vizite'de bakın. Durduruldu.`
                    INTO LV_TR.

      WHEN 'LOGIN'.

        CONCATENATE `SGK 105: kullanıcı, işyeri kodu ya da şifre`
                    ` hatalı; tekrar denenmedi`
                    INTO LV_TR.

      WHEN OTHERS.

        LV_TR = IV_KEY.

    ENDCASE.

    RV_TEXT = LV_TR.

    LV_VALUE = IV_1.
    REPLACE ALL OCCURRENCES OF '&1' IN RV_TEXT WITH LV_VALUE.
    LV_VALUE = IV_2.
    REPLACE ALL OCCURRENCES OF '&2' IN RV_TEXT WITH LV_VALUE.

  ENDMETHOD.

ENDCLASS.

*----------------------------------------------------------------------*
* Yardimcilar: TC kimlik no, maskeleme, tarih, kod metinleri, kasa
*----------------------------------------------------------------------*
CLASS LCL_VIZITE_UTIL DEFINITION FINAL.

  PUBLIC SECTION.

    CLASS-METHODS IS_VALID_TCKN
      IMPORTING
        !IV_TCKN      TYPE CSEQUENCE
      RETURNING
        VALUE(RV_YES) TYPE ABAP_BOOL .
    CLASS-METHODS MASK_TCKN
      IMPORTING
        !IV_TCKN       TYPE CSEQUENCE
      RETURNING
        VALUE(RV_TEXT) TYPE STRING .
    CLASS-METHODS TO_SGK_DATE
      IMPORTING
        !IV_DATE       TYPE D
      RETURNING
        VALUE(RV_TEXT) TYPE STRING .
    CLASS-METHODS FROM_SGK_DATE
      IMPORTING
        !IV_TEXT       TYPE CSEQUENCE
      RETURNING
        VALUE(RV_DATE) TYPE D .
    CLASS-METHODS VAKA_TEXT
      IMPORTING
        !IV_VAKA       TYPE CSEQUENCE
      RETURNING
        VALUE(RV_TEXT) TYPE STRING .
    CLASS-METHODS STATUS_TEXT
      IMPORTING
        !IV_STATUS     TYPE CSEQUENCE
      RETURNING
        VALUE(RV_TEXT) TYPE STRING .
    CLASS-METHODS NITELIK_TEXT
      IMPORTING
        !IV_NITELIK    TYPE CSEQUENCE
      RETURNING
        VALUE(RV_TEXT) TYPE STRING .
    CLASS-METHODS PARSE_KEY
      IMPORTING
        !IV_PREFIX     TYPE CSEQUENCE
        !IV_DEST       TYPE CSEQUENCE OPTIONAL
      RETURNING
        VALUE(RS_CRED) TYPE LIF_VIZITE=>TY_CREDENTIALS
      RAISING
        LCX_VIZITE .

ENDCLASS.

CLASS LCL_VIZITE_UTIL IMPLEMENTATION.

  METHOD IS_VALID_TCKN.

    DATA: LV_TCKN  TYPE C LENGTH 11,
          LV_DIGIT TYPE I,
          LV_ODD   TYPE I,
          LV_EVEN  TYPE I,
          LV_SUM   TYPE I,
          LV_CHECK TYPE I,
          LV_POS   TYPE I.

    IF STRLEN( IV_TCKN ) NE 11.

      RETURN.

    ENDIF.

    LV_TCKN = IV_TCKN.

    IF LV_TCKN CN '0123456789' OR LV_TCKN(1) EQ '0'.

      RETURN.

    ENDIF.

    " 1,3,5,7,9. haneler ve 2,4,6,8. haneler
    DO 9 TIMES.

      LV_POS = SY-INDEX - 1.
      LV_DIGIT = LV_TCKN+LV_POS(1).

      IF SY-INDEX MOD 2 EQ 1.

        LV_ODD = LV_ODD + LV_DIGIT.

      ELSE.

        LV_EVEN = LV_EVEN + LV_DIGIT.

      ENDIF.

    ENDDO.

    LV_CHECK = ( LV_ODD * 7 - LV_EVEN ) MOD 10.
    LV_DIGIT = LV_TCKN+9(1).

    IF LV_CHECK NE LV_DIGIT.

      RETURN.

    ENDIF.

    LV_SUM = LV_ODD + LV_EVEN + LV_DIGIT.
    LV_CHECK = LV_SUM MOD 10.
    LV_DIGIT = LV_TCKN+10(1).

    IF LV_CHECK EQ LV_DIGIT.

      RV_YES = ABAP_TRUE.

    ENDIF.

  ENDMETHOD.

  METHOD MASK_TCKN.

    DATA: LV_TCKN TYPE STRING,
          LV_LEN  TYPE I,
          LV_REST TYPE I,
          LV_STAR TYPE I.

    LV_TCKN = IV_TCKN.
    CONDENSE LV_TCKN NO-GAPS.
    LV_LEN = STRLEN( LV_TCKN ).

    IF LV_LEN LT 6.

      " kisa ya da bos: hic gosterme
      IF LV_LEN GT 0.

        RV_TEXT = `***`.

      ENDIF.

      RETURN.

    ENDIF.

    LV_REST = LV_LEN - 2.
    LV_STAR = LV_REST - 3.
    RV_TEXT = LV_TCKN(3).

    DO LV_STAR TIMES.

      CONCATENATE RV_TEXT '*' INTO RV_TEXT.

    ENDDO.

    CONCATENATE RV_TEXT LV_TCKN+LV_REST(2) INTO RV_TEXT.

  ENDMETHOD.

  METHOD TO_SGK_DATE.

    IF IV_DATE IS INITIAL.

      RETURN.

    ENDIF.

    CONCATENATE IV_DATE+6(2) '.' IV_DATE+4(2) '.' IV_DATE(4)
                INTO RV_TEXT.

  ENDMETHOD.

  METHOD FROM_SGK_DATE.

    DATA: LV_TEXT  TYPE STRING,
          LV_DAY   TYPE N LENGTH 2,
          LV_MONTH TYPE N LENGTH 2,
          LV_YEAR  TYPE N LENGTH 4,
          LV_D     TYPE STRING,
          LV_M     TYPE STRING,
          LV_Y     TYPE STRING,
          LV_DATE  TYPE D.

    LV_TEXT = IV_TEXT.
    CONDENSE LV_TEXT.

    " 03.11.2026, 3.11.2026, ardinda saat olabilir
    FIND REGEX '^(\d{1,2})\.(\d{1,2})\.(\d{4})' IN LV_TEXT
         SUBMATCHES LV_D LV_M LV_Y.

    IF SY-SUBRC NE 0.

      " 2026-11-03, 2026-11-03T00:00:00+03:00, 2026-11-03 00:00:00.0
      FIND REGEX '^(\d{4})-(\d{1,2})-(\d{1,2})' IN LV_TEXT
           SUBMATCHES LV_Y LV_M LV_D.

    ENDIF.

    IF SY-SUBRC NE 0.

      RETURN.

    ENDIF.

    LV_DAY = LV_D.
    LV_MONTH = LV_M.
    LV_YEAR = LV_Y.
    CONCATENATE LV_YEAR LV_MONTH LV_DAY INTO LV_DATE.

    CALL FUNCTION 'DATE_CHECK_PLAUSIBILITY'
      EXPORTING
        DATE                      = LV_DATE
      EXCEPTIONS
        PLAUSIBILITY_CHECK_FAILED = 1
        OTHERS                    = 2.
    IF SY-SUBRC EQ 0.

      RV_DATE = LV_DATE.

    ENDIF.

  ENDMETHOD.

  METHOD VAKA_TEXT.

    CASE IV_VAKA.

      WHEN '1'.

        RV_TEXT = `İş kazası`.

      WHEN '2'.

        RV_TEXT = `Meslek hastalığı`.

      WHEN '3'.

        RV_TEXT = `Hastalık`.

      WHEN '4'.

        RV_TEXT = `Analık`.

      WHEN OTHERS.

        RV_TEXT = IV_VAKA.

    ENDCASE.

  ENDMETHOD.

  METHOD STATUS_TEXT.

    DATA: LV_TR TYPE STRING.

    " SGK kilavuzu, "Rapor durumu" tablosu
    CASE IV_STATUS.

      WHEN '1'.

        LV_TR = `Çalışır`.

      WHEN '2'.

        LV_TR = `Kontrol`.

      WHEN '3'.

        LV_TR = `Devamı verildi`.

      WHEN '4'.

        LV_TR = `Sevkli`.

      WHEN '5'.

        LV_TR = `Hastane kapattı`.

      WHEN '6'.

        LV_TR = `Çalışır olup çakışma var`.

      WHEN '7'.

        LV_TR = `Kontrol olup çakışma var`.

      WHEN '8'.

        LV_TR = `Maluliyet azaltılabilir çalışır`.

      WHEN '9'.

        LV_TR = `Maluliyet sevk çalışır`.

      WHEN '10'.

        LV_TR = `Analık doğum öncesi çalışır`.

      WHEN '11'.

        LV_TR = `Analık doğum öncesi çalışamaz`.

      WHEN '12'.

        LV_TR = `Analık doğum sonrası`.

      WHEN '13'.

        LV_TR = `Maluliyet azaltılır kontrol`.

      WHEN '14'.

        LV_TR = `Maluliyet sevk kontrol`.

      WHEN '15'.

        LV_TR = `Maluliyet azaltılır kontrol devam verildi`.

      WHEN '16'.

        LV_TR = `Maluliyet sevk kontrol devam verildi`.

      WHEN OTHERS.

        LV_TR = IV_STATUS.

    ENDCASE.

    RV_TEXT = LV_TR.

  ENDMETHOD.

  METHOD NITELIK_TEXT.

    " raporOnay: 0 calismamistir, 1 calismistir
    CASE IV_NITELIK.

      WHEN '0'.

        RV_TEXT = `ÇALIŞMADI`.

      WHEN '1'.

        RV_TEXT = `ÇALIŞTI`.

      WHEN OTHERS.

        RV_TEXT = `?`.

    ENDCASE.

  ENDMETHOD.

  METHOD PARSE_KEY.

    DATA: LV_PREFIX TYPE STRING,
          LV_TEXT   TYPE STRING,
          LV_DEST   TYPE STRING.

    LV_PREFIX = IV_PREFIX.

    IF LV_PREFIX IS NOT INITIAL AND LV_PREFIX(1) EQ '/'.

      SHIFT LV_PREFIX LEFT BY 1 PLACES.

    ENDIF.

    " sifrede / olabilir, o yuzden yalniz ilk iki / bolunur
    SPLIT LV_PREFIX AT '/'
          INTO RS_CRED-USER RS_CRED-WORKPLACE RS_CRED-PASSWORD.

    IF RS_CRED-USER IS INITIAL
       OR RS_CRED-WORKPLACE IS INITIAL
       OR RS_CRED-PASSWORD IS INITIAL.

      CLEAR RS_CRED.
      LV_DEST = IV_DEST.
      LV_TEXT = LCL_VIZITE_TEXT=>GET( IV_KEY = 'NO_KEY'
                                      IV_1   = LV_DEST ).
      RAISE EXCEPTION TYPE LCX_VIZITE
        EXPORTING
          CODE = LIF_VIZITE=>CODE-NO_KEY
          TEXT = LV_TEXT.

    ENDIF.

  ENDMETHOD.

ENDCLASS.

*----------------------------------------------------------------------*
* Sistem ayarlari: TVARVC (STVARV), ZCHE_VIZITE_SETUP yazar.
* Oncelik: calistirmanin ekrani > TVARVC > yerlesik varsayilan.
* Sifre burada hic durmaz (yalniz SM59 kasa hedefinde).
*----------------------------------------------------------------------*
CLASS LCL_VIZITE_CONFIG DEFINITION FINAL.

  PUBLIC SECTION.

    TYPES: BEGIN OF TY_ROW,
             NAME TYPE C LENGTH 30,
             KIND TYPE C LENGTH 1,
             NUMB TYPE N LENGTH 4,
             SIGN TYPE C LENGTH 1,
             OPTI TYPE C LENGTH 2,
             LOW  TYPE C LENGTH 255,
             HIGH TYPE C LENGTH 255,
           END OF TY_ROW,
           TY_ROWS TYPE STANDARD TABLE OF TY_ROW WITH DEFAULT KEY.

    TYPES: BEGIN OF TY_WORKPLACE,
             CODE     TYPE C LENGTH 10,
             KEY_DEST TYPE RFCDEST,
           END OF TY_WORKPLACE,
           TY_WORKPLACES TYPE STANDARD TABLE OF TY_WORKPLACE
                         WITH DEFAULT KEY.

    " personel alani + alt alani deseni, ornek 1000* ya da 10000001
    TYPES: TY_AREA  TYPE C LENGTH 8,
           TY_AREAS TYPE STANDARD TABLE OF TY_AREA WITH DEFAULT KEY.

    CONSTANTS: BEGIN OF NAME,
                 DEST     TYPE C LENGTH 30 VALUE 'ZCHE_VIZITE_DEST',
                 ID_TABLE TYPE C LENGTH 30 VALUE 'ZCHE_VIZITE_ID_TABLE',
                 ID_FIELD TYPE C LENGTH 30 VALUE 'ZCHE_VIZITE_ID_FIELD',
                 AWART_1  TYPE C LENGTH 30 VALUE 'ZCHE_VIZITE_AWART_1',
                 AWART_2  TYPE C LENGTH 30 VALUE 'ZCHE_VIZITE_AWART_2',
                 AWART_3  TYPE C LENGTH 30 VALUE 'ZCHE_VIZITE_AWART_3',
                 AWART_4  TYPE C LENGTH 30 VALUE 'ZCHE_VIZITE_AWART_4',
                 END_RULE TYPE C LENGTH 30 VALUE 'ZCHE_VIZITE_END_RULE',
                 OVERLAP  TYPE C LENGTH 30 VALUE 'ZCHE_VIZITE_OVERLAP',
                 CLOSE    TYPE C LENGTH 30 VALUE 'ZCHE_VIZITE_CLOSE',
                 MAX      TYPE C LENGTH 30 VALUE 'ZCHE_VIZITE_MAX',
                 FULL_TC  TYPE C LENGTH 30 VALUE 'ZCHE_VIZITE_FULL_TC',
                 WP       TYPE C LENGTH 30 VALUE 'ZCHE_VIZITE_WP',
               END OF NAME.

    CONSTANTS: BEGIN OF SOURCE,
                 SETUP   TYPE C LENGTH 10 VALUE 'KURULUM',
                 DEFAULT TYPE C LENGTH 10 VALUE 'VARSAYILAN',
                 SCREEN  TYPE C LENGTH 10 VALUE 'EKRAN',
               END OF SOURCE.

    CLASS-METHODS LOAD .
    CLASS-METHODS SET_ROWS
      IMPORTING
        !IT_ROWS TYPE TY_ROWS .
    CLASS-METHODS ROWS
      RETURNING
        VALUE(RT_ROWS) TYPE TY_ROWS .
    CLASS-METHODS GET
      IMPORTING
        !IV_NAME        TYPE CSEQUENCE
        !IV_DEFAULT     TYPE CSEQUENCE OPTIONAL
      RETURNING
        VALUE(RV_VALUE) TYPE STRING .
    CLASS-METHODS SOURCE_OF
      IMPORTING
        !IV_NAME         TYPE CSEQUENCE
      RETURNING
        VALUE(RV_SOURCE) TYPE STRING .
    CLASS-METHODS WORKPLACES
      RETURNING
        VALUE(RT_WORKPLACES) TYPE TY_WORKPLACES .
    CLASS-METHODS AREAS
      IMPORTING
        !IV_CODE        TYPE CSEQUENCE
      RETURNING
        VALUE(RT_AREAS) TYPE TY_AREAS .
    " hic isyeri kurulmamissa ZCHE_VIZITE_KEY; isyeri bossa ve tek
    " isyeri varsa o; bulunamazsa bos (tahmin yok)
    CLASS-METHODS KEY_DEST
      IMPORTING
        !IV_CODE       TYPE CSEQUENCE OPTIONAL
      RETURNING
        VALUE(RV_DEST) TYPE RFCDEST .
    " kasa hedefinden isyeri kodu; bulunamazsa bos
    CLASS-METHODS WORKPLACE_OF
      IMPORTING
        !IV_KEY_DEST   TYPE RFCDEST
      RETURNING
        VALUE(RV_CODE) TYPE STRING .
    CLASS-METHODS AREA_MATCH
      IMPORTING
        !IV_WERKS     TYPE CSEQUENCE
        !IV_BTRTL     TYPE CSEQUENCE
        !IT_AREAS     TYPE TY_AREAS
      RETURNING
        VALUE(RV_YES) TYPE ABAP_BOOL .
    CLASS-METHODS WP_NAME
      IMPORTING
        !IV_CODE       TYPE CSEQUENCE
      RETURNING
        VALUE(RV_NAME) TYPE STRING .

  PRIVATE SECTION.

    CLASS-DATA: GT_ROWS TYPE TY_ROWS.

    CLASS-DATA: GV_LOADED TYPE ABAP_BOOL.

ENDCLASS.

CLASS LCL_VIZITE_CONFIG IMPLEMENTATION.

  METHOD LOAD.

    DATA: LO_ERROR TYPE REF TO CX_ROOT.

    IF GV_LOADED EQ ABAP_TRUE.

      RETURN.

    ENDIF.

    GV_LOADED = ABAP_TRUE.
    CLEAR GT_ROWS.

    TRY.

        SELECT NAME TYPE NUMB SIGN OPTI LOW HIGH
          FROM TVARVC
          INTO TABLE GT_ROWS
          WHERE NAME LIKE 'ZCHE_VIZITE%'.

      CATCH CX_SY_OPEN_SQL_DB INTO LO_ERROR.

        " okunamazsa yerlesik varsayilanlar gecerli
        CLEAR GT_ROWS.

    ENDTRY.

    SORT GT_ROWS BY NAME KIND NUMB.

  ENDMETHOD.

  METHOD SET_ROWS.

    GT_ROWS = IT_ROWS.
    SORT GT_ROWS BY NAME KIND NUMB.
    GV_LOADED = ABAP_TRUE.

  ENDMETHOD.

  METHOD ROWS.

    LOAD( ).
    RT_ROWS = GT_ROWS.

  ENDMETHOD.

  METHOD GET.

    DATA: LS_ROW TYPE TY_ROW.

    DATA: LV_NAME TYPE C LENGTH 30.

    LOAD( ).

    LV_NAME = IV_NAME.
    CLEAR LS_ROW.

    READ TABLE GT_ROWS
         INTO LS_ROW
         WITH KEY NAME = LV_NAME
                  KIND = 'P'.
    IF SY-SUBRC EQ 0 AND LS_ROW-LOW IS NOT INITIAL.

      RV_VALUE = LS_ROW-LOW.
      CONDENSE RV_VALUE.

    ELSE.

      RV_VALUE = IV_DEFAULT.

    ENDIF.

  ENDMETHOD.

  METHOD SOURCE_OF.

    DATA: LS_ROW TYPE TY_ROW.

    DATA: LV_NAME TYPE C LENGTH 30.

    LOAD( ).

    LV_NAME = IV_NAME.
    CLEAR LS_ROW.

    READ TABLE GT_ROWS
         INTO LS_ROW
         WITH KEY NAME = LV_NAME.
    IF SY-SUBRC EQ 0
       AND ( LS_ROW-LOW IS NOT INITIAL OR LS_ROW-KIND EQ 'S' ).

      RV_SOURCE = SOURCE-SETUP.

    ELSE.

      RV_SOURCE = SOURCE-DEFAULT.

    ENDIF.

  ENDMETHOD.

  METHOD WORKPLACES.

    DATA: LS_ROW       TYPE TY_ROW,
          LS_WORKPLACE TYPE TY_WORKPLACE.

    LOAD( ).

    LOOP AT GT_ROWS INTO LS_ROW
         WHERE NAME EQ NAME-WP
           AND KIND EQ 'S'.

      CLEAR LS_WORKPLACE.

      LS_WORKPLACE-CODE = LS_ROW-LOW.
      CONDENSE LS_WORKPLACE-CODE NO-GAPS.
      LS_WORKPLACE-KEY_DEST = LS_ROW-HIGH.

      IF LS_WORKPLACE-CODE IS NOT INITIAL.

        APPEND LS_WORKPLACE TO RT_WORKPLACES.

      ENDIF.

      CLEAR: LS_ROW.

    ENDLOOP.

  ENDMETHOD.

  METHOD WP_NAME.

    DATA: LV_CODE TYPE STRING.

    LV_CODE = IV_CODE.
    CONDENSE LV_CODE NO-GAPS.
    CONCATENATE NAME-WP '_' LV_CODE INTO RV_NAME.

  ENDMETHOD.

  METHOD AREAS.

    DATA: LS_ROW TYPE TY_ROW.

    DATA: LV_NAME TYPE C LENGTH 30,
          LV_AREA TYPE TY_AREA.

    LOAD( ).

    LV_NAME = WP_NAME( IV_CODE ).

    LOOP AT GT_ROWS INTO LS_ROW
         WHERE NAME EQ LV_NAME
           AND KIND EQ 'S'.

      LV_AREA = LS_ROW-LOW.

      IF LV_AREA IS NOT INITIAL.

        APPEND LV_AREA TO RT_AREAS.

      ENDIF.

      CLEAR: LS_ROW, LV_AREA.

    ENDLOOP.

  ENDMETHOD.

  METHOD KEY_DEST.

    DATA: LT_WORKPLACES TYPE TY_WORKPLACES.

    DATA: LS_WORKPLACE TYPE TY_WORKPLACE.

    DATA: LV_CODE TYPE C LENGTH 10.

    LT_WORKPLACES = WORKPLACES( ).
    LV_CODE = IV_CODE.
    CONDENSE LV_CODE NO-GAPS.
    CLEAR LS_WORKPLACE.

    IF LV_CODE IS NOT INITIAL.

      READ TABLE LT_WORKPLACES
           INTO LS_WORKPLACE
           WITH KEY CODE = LV_CODE.

    ELSEIF LINES( LT_WORKPLACES ) EQ 1.

      READ TABLE LT_WORKPLACES
           INTO LS_WORKPLACE
           INDEX 1.

    ENDIF.

    IF LT_WORKPLACES IS INITIAL.

      RV_DEST = LIF_VIZITE=>DEFAULT_KEY_DESTINATION.

    ELSE.

      RV_DEST = LS_WORKPLACE-KEY_DEST.

    ENDIF.

  ENDMETHOD.

  METHOD WORKPLACE_OF.

    DATA: LT_WORKPLACES TYPE TY_WORKPLACES.

    DATA: LS_WORKPLACE TYPE TY_WORKPLACE.

    LT_WORKPLACES = WORKPLACES( ).
    CLEAR LS_WORKPLACE.

    READ TABLE LT_WORKPLACES
         INTO LS_WORKPLACE
         WITH KEY KEY_DEST = IV_KEY_DEST.
    IF SY-SUBRC EQ 0.

      RV_CODE = LS_WORKPLACE-CODE.

    ENDIF.

  ENDMETHOD.

  METHOD AREA_MATCH.

    DATA: LV_AREA    TYPE TY_AREA,
          LV_PATTERN TYPE STRING,
          LV_VALUE   TYPE C LENGTH 8.

    IF IT_AREAS IS INITIAL.

      " eslesme verilmemis: her personel alani gecer
      RV_YES = ABAP_TRUE.
      RETURN.

    ENDIF.

    LV_VALUE = IV_WERKS.
    LV_VALUE+4(4) = IV_BTRTL.

    LOOP AT IT_AREAS INTO LV_AREA.

      LV_PATTERN = LV_AREA.

      IF LV_VALUE CP LV_PATTERN.

        RV_YES = ABAP_TRUE.
        EXIT.

      ENDIF.

      CLEAR: LV_AREA.

    ENDLOOP.

  ENDMETHOD.

ENDCLASS.

*----------------------------------------------------------------------*
* SOAP: istek zarfi kurar, cevabi okur
* Cevapta ogeler yerel adlariyla okunur (onek ve ad alani yok sayilir).
* ...Return altindaki yaprak ogeler sonucKod, sonucAciklama, wsToken;
* alt ogesi olan her oge bir dizidir, dizinin her alt ogesi bir satir
* (adi item da olsa tip adi da olsa).
*----------------------------------------------------------------------*
CLASS LCL_VIZITE_SOAP DEFINITION FINAL.

  PUBLIC SECTION.

    CLASS-METHODS BUILD
      IMPORTING
        !IV_METHOD     TYPE CSEQUENCE
        !IT_FIELDS     TYPE LIF_VIZITE=>TY_FIELDS
      RETURNING
        VALUE(RV_XML)  TYPE STRING .
    CLASS-METHODS MASK
      IMPORTING
        !IV_XML        TYPE STRING
      RETURNING
        VALUE(RV_XML)  TYPE STRING .
    CLASS-METHODS PARSE
      IMPORTING
        !IV_XML    TYPE STRING
      EXPORTING
        !ES_ANSWER TYPE LIF_VIZITE=>TY_ANSWER
        !EV_TOKEN  TYPE STRING
        !ET_ROWS   TYPE LIF_VIZITE=>TY_ROWS
      RAISING
        LCX_VIZITE .

  PRIVATE SECTION.

    CLASS-METHODS ESCAPE
      IMPORTING
        !IV_TEXT       TYPE CSEQUENCE
      RETURNING
        VALUE(RV_TEXT) TYPE STRING .
    CLASS-METHODS HIDE
      IMPORTING
        !IV_NAME TYPE CSEQUENCE
        !IV_WITH TYPE CSEQUENCE
      CHANGING
        !CV_XML  TYPE STRING .
    CLASS-METHODS LOCAL_NAME
      IMPORTING
        !IO_NODE       TYPE REF TO IF_IXML_NODE
      RETURNING
        VALUE(RV_NAME) TYPE STRING .
    CLASS-METHODS HAS_ELEMENTS
      IMPORTING
        !IO_NODE      TYPE REF TO IF_IXML_NODE
      RETURNING
        VALUE(RV_YES) TYPE ABAP_BOOL .
    CLASS-METHODS FIND_ELEMENT
      IMPORTING
        !IO_NODE       TYPE REF TO IF_IXML_NODE
        !IV_PATTERN    TYPE CSEQUENCE
      RETURNING
        VALUE(RO_NODE) TYPE REF TO IF_IXML_NODE .
    " SGK bos dizi ogesini xsi:nil ile gonderebilir (WSDL nillable)
    CLASS-METHODS ROW_EMPTY
      IMPORTING
        !IT_FIELDS    TYPE LIF_VIZITE=>TY_FIELDS
      RETURNING
        VALUE(RV_YES) TYPE ABAP_BOOL .
    CLASS-METHODS READ_ROW
      IMPORTING
        !IO_NODE         TYPE REF TO IF_IXML_NODE
      RETURNING
        VALUE(RT_FIELDS) TYPE LIF_VIZITE=>TY_FIELDS .
    CLASS-METHODS BAD_REPLY
      IMPORTING
        !IV_WHY TYPE CSEQUENCE
      RAISING
        LCX_VIZITE .

ENDCLASS.

CLASS LCL_VIZITE_SOAP IMPLEMENTATION.

  METHOD BUILD.

    DATA: LS_FIELD TYPE LIF_VIZITE=>TY_FIELD.

    DATA: LV_VALUE TYPE STRING.

    CONCATENATE '<soapenv:Envelope xmlns:soapenv='
                '"http://schemas.xmlsoap.org/soap/envelope/"'
                ' xmlns:ser="' LIF_VIZITE=>NAMESPACE '">'
                '<soapenv:Header/><soapenv:Body>'
                '<ser:' IV_METHOD '>'
                INTO RV_XML.

    LOOP AT IT_FIELDS INTO LS_FIELD.

      LV_VALUE = ESCAPE( LS_FIELD-VALUE ).

      CONCATENATE RV_XML
                  '<' LS_FIELD-NAME '>' LV_VALUE
                  '</' LS_FIELD-NAME '>'
                  INTO RV_XML.

      CLEAR: LS_FIELD.

    ENDLOOP.

    CONCATENATE RV_XML '</ser:' IV_METHOD '>'
                '</soapenv:Body></soapenv:Envelope>'
                INTO RV_XML.

  ENDMETHOD.

  METHOD MASK.

    DATA: LV_TCKN   TYPE STRING,
          LV_MASKED TYPE STRING.

    RV_XML = IV_XML.

    HIDE( EXPORTING IV_NAME = 'isyeriSifresi'
                    IV_WITH = '***'
          CHANGING  CV_XML  = RV_XML ).
    HIDE( EXPORTING IV_NAME = 'wsToken'
                    IV_WITH = '***'
          CHANGING  CV_XML  = RV_XML ).
    HIDE( EXPORTING IV_NAME = 'kullaniciAdi'
                    IV_WITH = '***'
          CHANGING  CV_XML  = RV_XML ).

    FIND REGEX '<tckNo>([^<]*)</tckNo>' IN RV_XML
         SUBMATCHES LV_TCKN.

    IF SY-SUBRC EQ 0.

      LV_MASKED = LCL_VIZITE_UTIL=>MASK_TCKN( LV_TCKN ).

      HIDE( EXPORTING IV_NAME = 'tckNo'
                      IV_WITH = LV_MASKED
            CHANGING  CV_XML  = RV_XML ).

    ENDIF.

  ENDMETHOD.

  METHOD HIDE.

    DATA: LV_REGEX TYPE STRING,
          LV_NEW   TYPE STRING.

    CONCATENATE '<' IV_NAME '>[^<]*</' IV_NAME '>' INTO LV_REGEX.
    CONCATENATE '<' IV_NAME '>' IV_WITH '</' IV_NAME '>' INTO LV_NEW.

    REPLACE ALL OCCURRENCES OF REGEX LV_REGEX IN CV_XML
            WITH LV_NEW.

  ENDMETHOD.

  METHOD ESCAPE.

    RV_TEXT = IV_TEXT.

    REPLACE ALL OCCURRENCES OF '&' IN RV_TEXT WITH '&amp;'.
    REPLACE ALL OCCURRENCES OF '<' IN RV_TEXT WITH '&lt;'.
    REPLACE ALL OCCURRENCES OF '>' IN RV_TEXT WITH '&gt;'.
    REPLACE ALL OCCURRENCES OF '"' IN RV_TEXT WITH '&quot;'.
    REPLACE ALL OCCURRENCES OF `'` IN RV_TEXT WITH '&apos;'.

  ENDMETHOD.

  METHOD PARSE.

    DATA: LO_IXML    TYPE REF TO IF_IXML,
          LO_FACTORY TYPE REF TO IF_IXML_STREAM_FACTORY,
          LO_STREAM  TYPE REF TO IF_IXML_ISTREAM,
          LO_DOC     TYPE REF TO IF_IXML_DOCUMENT,
          LO_PARSER  TYPE REF TO IF_IXML_PARSER,
          LO_ROOT    TYPE REF TO IF_IXML_NODE,
          LO_RETURN  TYPE REF TO IF_IXML_NODE,
          LO_FAULT   TYPE REF TO IF_IXML_NODE,
          LO_CHILD   TYPE REF TO IF_IXML_NODE,
          LO_ITEM    TYPE REF TO IF_IXML_NODE.

    DATA: LT_FIELDS TYPE LIF_VIZITE=>TY_FIELDS.

    DATA: LV_XML    TYPE STRING,
          LV_REST   TYPE STRING,
          LV_BODY   TYPE STRING,
          LV_NESTED TYPE ABAP_BOOL,
          LV_EMPTY  TYPE ABAP_BOOL,
          LV_NAME   TYPE STRING,
          LV_VALUE  TYPE STRING,
          LV_ELEM   TYPE ABAP_BOOL,
          LV_RESULT TYPE I.

    CLEAR: ES_ANSWER, EV_TOKEN, ET_ROWS.

    LV_XML = IV_XML.

    " XML bildirimi atilir; metin zaten karakter, kodlamasi yok
    IF LV_XML CS '<?xml'.

      SPLIT LV_XML AT '?>' INTO LV_REST LV_BODY.
      LV_XML = LV_BODY.

    ENDIF.

    IF LV_XML NA '<'.

      BAD_REPLY( IV_WHY = 'XML değil' ).

    ENDIF.

    LO_IXML = CL_IXML=>CREATE( ).
    LO_FACTORY = LO_IXML->CREATE_STREAM_FACTORY( ).
    LO_STREAM = LO_FACTORY->CREATE_ISTREAM_STRING( LV_XML ).
    LO_DOC = LO_IXML->CREATE_DOCUMENT( ).
    LO_PARSER = LO_IXML->CREATE_PARSER( STREAM_FACTORY = LO_FACTORY
                                        ISTREAM        = LO_STREAM
                                        DOCUMENT       = LO_DOC ).
    LV_RESULT = LO_PARSER->PARSE( ).
    LO_STREAM->CLOSE( ).

    IF LV_RESULT NE 0.

      BAD_REPLY( IV_WHY = 'XML okunamadı' ).

    ENDIF.

    LO_ROOT = LO_DOC->GET_ROOT_ELEMENT( ).

    IF LO_ROOT IS NOT BOUND.

      BAD_REPLY( IV_WHY = 'XML okunamadı' ).

    ENDIF.

    " SOAP Fault: sunucu istegi hic islemedi
    LO_FAULT = FIND_ELEMENT( IO_NODE    = LO_ROOT
                             IV_PATTERN = 'Fault' ).

    IF LO_FAULT IS BOUND.

      LO_CHILD = FIND_ELEMENT( IO_NODE    = LO_FAULT
                               IV_PATTERN = 'faultstring' ).

      IF LO_CHILD IS BOUND.

        LV_VALUE = LO_CHILD->GET_VALUE( ).

      ENDIF.

      CONCATENATE 'SOAP Fault' LV_VALUE INTO LV_VALUE
                  SEPARATED BY SPACE.
      BAD_REPLY( IV_WHY = LV_VALUE ).

    ENDIF.

    LO_RETURN = FIND_ELEMENT( IO_NODE    = LO_ROOT
                              IV_PATTERN = '*Return' ).

    IF LO_RETURN IS NOT BOUND.

      BAD_REPLY( IV_WHY = '...Return öğesi yok' ).

    ENDIF.

    LO_CHILD = LO_RETURN->GET_FIRST_CHILD( ).

    WHILE LO_CHILD IS BOUND.

      IF LO_CHILD->GET_TYPE( ) EQ IF_IXML_NODE=>CO_NODE_ELEMENT.

        LV_NAME = LOCAL_NAME( LO_CHILD ).
        LV_ELEM = HAS_ELEMENTS( LO_CHILD ).

        IF LV_ELEM EQ ABAP_TRUE.

          " dizi: her alt oge bir satir; alt ogeleri yaprak ise
          " (item sarmalayicisi yok) dizi ogesinin kendisi satirdir
          CLEAR LV_NESTED.
          LO_ITEM = LO_CHILD->GET_FIRST_CHILD( ).

          WHILE LO_ITEM IS BOUND AND LV_NESTED EQ ABAP_FALSE.

            LV_NESTED = HAS_ELEMENTS( LO_ITEM ).
            LO_ITEM = LO_ITEM->GET_NEXT( ).

          ENDWHILE.

          IF LV_NESTED EQ ABAP_FALSE.

            LT_FIELDS = READ_ROW( LO_CHILD ).
            LV_EMPTY = ROW_EMPTY( LT_FIELDS ).

            IF LV_EMPTY EQ ABAP_FALSE.

              APPEND LT_FIELDS TO ET_ROWS.

            ENDIF.

            CLEAR LT_FIELDS.

          ENDIF.

          LO_ITEM = LO_CHILD->GET_FIRST_CHILD( ).

          WHILE LO_ITEM IS BOUND AND LV_NESTED EQ ABAP_TRUE.

            IF LO_ITEM->GET_TYPE( ) EQ IF_IXML_NODE=>CO_NODE_ELEMENT.

              LT_FIELDS = READ_ROW( LO_ITEM ).
              LV_EMPTY = ROW_EMPTY( LT_FIELDS ).

              IF LV_EMPTY EQ ABAP_FALSE.

                APPEND LT_FIELDS TO ET_ROWS.

              ENDIF.

              CLEAR LT_FIELDS.

            ENDIF.

            LO_ITEM = LO_ITEM->GET_NEXT( ).

          ENDWHILE.

        ELSE.

          LV_VALUE = LO_CHILD->GET_VALUE( ).

          CASE LV_NAME.

            WHEN 'sonucKod'.

              ES_ANSWER-CODE = LV_VALUE.
              CONDENSE ES_ANSWER-CODE.

            WHEN 'sonucAciklama'.

              ES_ANSWER-MESSAGE = LV_VALUE.

            WHEN 'wsToken'.

              EV_TOKEN = LV_VALUE.
              CONDENSE EV_TOKEN.

            WHEN OTHERS.

          ENDCASE.

        ENDIF.

      ENDIF.

      LO_CHILD = LO_CHILD->GET_NEXT( ).

    ENDWHILE.

    IF ES_ANSWER-CODE IS INITIAL.

      BAD_REPLY( IV_WHY = 'sonucKod yok' ).

    ENDIF.

  ENDMETHOD.

  METHOD ROW_EMPTY.

    DATA: LS_FIELD TYPE LIF_VIZITE=>TY_FIELD.

    DATA: LV_VALUE TYPE STRING.

    RV_YES = ABAP_TRUE.

    LOOP AT IT_FIELDS INTO LS_FIELD.

      LV_VALUE = LS_FIELD-VALUE.
      CONDENSE LV_VALUE.

      IF LV_VALUE IS NOT INITIAL.

        RV_YES = ABAP_FALSE.
        EXIT.

      ENDIF.

      CLEAR: LS_FIELD.

    ENDLOOP.

  ENDMETHOD.

  METHOD READ_ROW.

    DATA: LO_FIELD TYPE REF TO IF_IXML_NODE.

    DATA: LS_FIELD TYPE LIF_VIZITE=>TY_FIELD.

    LO_FIELD = IO_NODE->GET_FIRST_CHILD( ).

    WHILE LO_FIELD IS BOUND.

      IF LO_FIELD->GET_TYPE( ) EQ IF_IXML_NODE=>CO_NODE_ELEMENT.

        CLEAR LS_FIELD.

        LS_FIELD-NAME = LOCAL_NAME( LO_FIELD ).
        LS_FIELD-VALUE = LO_FIELD->GET_VALUE( ).
        APPEND LS_FIELD TO RT_FIELDS.

      ENDIF.

      LO_FIELD = LO_FIELD->GET_NEXT( ).

    ENDWHILE.

  ENDMETHOD.

  METHOD LOCAL_NAME.

    DATA: LV_PREFIX TYPE STRING.

    RV_NAME = IO_NODE->GET_NAME( ).

    IF RV_NAME CS ':'.

      SPLIT RV_NAME AT ':' INTO LV_PREFIX RV_NAME.

    ENDIF.

  ENDMETHOD.

  METHOD HAS_ELEMENTS.

    DATA: LO_CHILD TYPE REF TO IF_IXML_NODE.

    LO_CHILD = IO_NODE->GET_FIRST_CHILD( ).

    WHILE LO_CHILD IS BOUND.

      IF LO_CHILD->GET_TYPE( ) EQ IF_IXML_NODE=>CO_NODE_ELEMENT.

        RV_YES = ABAP_TRUE.
        RETURN.

      ENDIF.

      LO_CHILD = LO_CHILD->GET_NEXT( ).

    ENDWHILE.

  ENDMETHOD.

  METHOD FIND_ELEMENT.

    DATA: LO_CHILD TYPE REF TO IF_IXML_NODE.

    DATA: LV_NAME TYPE STRING.

    IF IO_NODE->GET_TYPE( ) EQ IF_IXML_NODE=>CO_NODE_ELEMENT.

      LV_NAME = LOCAL_NAME( IO_NODE ).

      IF LV_NAME CP IV_PATTERN.

        RO_NODE = IO_NODE.
        RETURN.

      ENDIF.

    ENDIF.

    LO_CHILD = IO_NODE->GET_FIRST_CHILD( ).

    WHILE LO_CHILD IS BOUND.

      RO_NODE = FIND_ELEMENT( IO_NODE    = LO_CHILD
                              IV_PATTERN = IV_PATTERN ).

      IF RO_NODE IS BOUND.

        RETURN.

      ENDIF.

      LO_CHILD = LO_CHILD->GET_NEXT( ).

    ENDWHILE.

  ENDMETHOD.

  METHOD BAD_REPLY.

    DATA: LV_TEXT TYPE STRING.

    LV_TEXT = LCL_VIZITE_TEXT=>GET( IV_KEY = 'BAD_REPLY'
                                    IV_1   = IV_WHY ).
    RAISE EXCEPTION TYPE LCX_VIZITE
      EXPORTING
        CODE = LIF_VIZITE=>CODE-BAD_REPLY
        TEXT = LV_TEXT.

  ENDMETHOD.

ENDCLASS.

*----------------------------------------------------------------------*
* SAP tarafi: yetki, SM59, HTTP. Testlerde LTD_VIZITE_BACKEND gecer.
*----------------------------------------------------------------------*
INTERFACE LIF_VIZITE_BACKEND.

  METHODS HAS_AUTHORITY
    IMPORTING
      !IV_VALUE     TYPE CSEQUENCE
    RETURNING
      VALUE(RV_YES) TYPE ABAP_BOOL .
  METHODS DESTINATION_TYPE
    IMPORTING
      !IV_DESTINATION TYPE RFCDEST
    RETURNING
      VALUE(RV_TYPE)  TYPE RFCDES-RFCTYPE .
  METHODS READ_PREFIX
    IMPORTING
      !IV_DESTINATION  TYPE RFCDEST
    RETURNING
      VALUE(RV_PREFIX) TYPE STRING
    RAISING
      LCX_VIZITE .
  METHODS READ_HOST
    IMPORTING
      !IV_DESTINATION TYPE RFCDEST
    RETURNING
      VALUE(RV_HOST)  TYPE STRING
    RAISING
      LCX_VIZITE .
  " SSL etkin ve port 443 mu
  METHODS READ_TLS
    IMPORTING
      !IV_DESTINATION TYPE RFCDEST
    RETURNING
      VALUE(RV_OK)    TYPE ABAP_BOOL .
  " Yalniz cevap hic gelmediyse hata verir
  METHODS CALL
    IMPORTING
      !IV_DESTINATION TYPE RFCDEST
      !IV_ACTION      TYPE CSEQUENCE
      !IV_BODY        TYPE STRING
    RETURNING
      VALUE(RS_HTTP)  TYPE LIF_VIZITE=>TY_HTTP
    RAISING
      LCX_VIZITE .

ENDINTERFACE.

CLASS LCL_VIZITE_BACKEND DEFINITION FINAL.

  PUBLIC SECTION.

    INTERFACES LIF_VIZITE_BACKEND .

ENDCLASS.

CLASS LCL_VIZITE_BACKEND IMPLEMENTATION.

  METHOD LIF_VIZITE_BACKEND~HAS_AUTHORITY.

    DATA: LV_VALUE TYPE C LENGTH 30.

    LV_VALUE = IV_VALUE.

    AUTHORITY-CHECK OBJECT 'S_ICF'
      ID 'ICF_FIELD' FIELD 'DEST'
      ID 'ICF_VALUE' FIELD LV_VALUE.
    IF SY-SUBRC EQ 0.

      RV_YES = ABAP_TRUE.

    ENDIF.

  ENDMETHOD.

  METHOD LIF_VIZITE_BACKEND~DESTINATION_TYPE.

    SELECT SINGLE RFCTYPE
      FROM RFCDES
      INTO RV_TYPE
      WHERE RFCDEST EQ IV_DESTINATION.
    IF SY-SUBRC NE 0.

      CLEAR RV_TYPE.

    ENDIF.

  ENDMETHOD.

  METHOD LIF_VIZITE_BACKEND~READ_PREFIX.

    DATA: LV_TEXT TYPE STRING.

    " S_ICF cagiran tarafta denetlendi; SM59 goruntuleme yetkisi
    " (S_RFC_ADM) burada istenmez
    CALL FUNCTION 'RFC_READ_HTTP_DESTINATION'
      EXPORTING
        DESTINATION             = IV_DESTINATION
        AUTHORITY_CHECK         = SPACE
      IMPORTING
        PATH_PREFIX             = RV_PREFIX
      EXCEPTIONS
        AUTHORITY_NOT_AVAILABLE = 1
        DESTINATION_NOT_EXIST   = 2
        INFORMATION_FAILURE     = 3
        INTERNAL_FAILURE        = 4
        NO_HTTP_DESTINATION     = 5
        OTHERS                  = 6.
    IF SY-SUBRC NE 0.

      LV_TEXT = LCL_VIZITE_TEXT=>GET( IV_KEY = 'NO_DEST'
                                      IV_1   = IV_DESTINATION ).
      RAISE EXCEPTION TYPE LCX_VIZITE
        EXPORTING
          CODE = LIF_VIZITE=>CODE-NO_DEST
          TEXT = LV_TEXT.

    ENDIF.

  ENDMETHOD.

  METHOD LIF_VIZITE_BACKEND~READ_HOST.

    DATA: LV_HOST TYPE RFCHOST_EXT,
          LV_TEXT TYPE STRING.

    CALL FUNCTION 'RFC_READ_HTTP_DESTINATION'
      EXPORTING
        DESTINATION             = IV_DESTINATION
        AUTHORITY_CHECK         = SPACE
      IMPORTING
        SERVER                  = LV_HOST
      EXCEPTIONS
        AUTHORITY_NOT_AVAILABLE = 1
        DESTINATION_NOT_EXIST   = 2
        INFORMATION_FAILURE     = 3
        INTERNAL_FAILURE        = 4
        NO_HTTP_DESTINATION     = 5
        OTHERS                  = 6.
    IF SY-SUBRC NE 0.

      LV_TEXT = LCL_VIZITE_TEXT=>GET( IV_KEY = 'NO_DEST'
                                      IV_1   = IV_DESTINATION ).
      RAISE EXCEPTION TYPE LCX_VIZITE
        EXPORTING
          CODE = LIF_VIZITE=>CODE-NO_DEST
          TEXT = LV_TEXT.

    ENDIF.

    RV_HOST = LV_HOST.

  ENDMETHOD.

  METHOD LIF_VIZITE_BACKEND~READ_TLS.

    DATA: LV_SSL  TYPE RFCSNC,
          LV_PORT TYPE RFCSYSID.

    CALL FUNCTION 'RFC_READ_HTTP_DESTINATION'
      EXPORTING
        DESTINATION             = IV_DESTINATION
        AUTHORITY_CHECK         = SPACE
      IMPORTING
        SERVICENR               = LV_PORT
        SSL                     = LV_SSL
      EXCEPTIONS
        AUTHORITY_NOT_AVAILABLE = 1
        DESTINATION_NOT_EXIST   = 2
        INFORMATION_FAILURE     = 3
        INTERNAL_FAILURE        = 4
        NO_HTTP_DESTINATION     = 5
        OTHERS                  = 6.
    IF SY-SUBRC EQ 0 AND LV_SSL IS NOT INITIAL
       AND LV_PORT EQ '443'.

      RV_OK = ABAP_TRUE.

    ENDIF.

  ENDMETHOD.

  METHOD LIF_VIZITE_BACKEND~CALL.

    DATA: LO_CLIENT TYPE REF TO IF_HTTP_CLIENT,
          LO_OUT    TYPE REF TO CL_ABAP_CONV_OUT_CE,
          LO_IN     TYPE REF TO CL_ABAP_CONV_IN_CE.

    DATA: LV_DATA    TYPE XSTRING,
          LV_CODE    TYPE I,
          LV_MESSAGE TYPE STRING,
          LV_REST    TYPE STRING,
          LV_ACTION  TYPE STRING,
          LV_TEXT    TYPE STRING.

    CALL METHOD CL_HTTP_CLIENT=>CREATE_BY_DESTINATION
      EXPORTING
        DESTINATION              = IV_DESTINATION
      IMPORTING
        CLIENT                   = LO_CLIENT
      EXCEPTIONS
        ARGUMENT_NOT_FOUND       = 1
        DESTINATION_NOT_FOUND    = 2
        DESTINATION_NO_AUTHORITY = 3
        PLUGIN_NOT_ACTIVE        = 4
        INTERNAL_ERROR           = 5
        OTHERS                   = 6.
    IF SY-SUBRC EQ 3.

      LV_TEXT = LCL_VIZITE_TEXT=>GET( IV_KEY = 'NO_AUTH'
                                      IV_1   = IV_DESTINATION ).
      RAISE EXCEPTION TYPE LCX_VIZITE
        EXPORTING
          CODE = LIF_VIZITE=>CODE-NO_AUTH
          TEXT = LV_TEXT.

    ELSEIF SY-SUBRC NE 0.

      LV_TEXT = LCL_VIZITE_TEXT=>GET( IV_KEY = 'NO_DEST'
                                      IV_1   = IV_DESTINATION ).
      RAISE EXCEPTION TYPE LCX_VIZITE
        EXPORTING
          CODE = LIF_VIZITE=>CODE-NO_DEST
          TEXT = LV_TEXT.

    ENDIF.

    " arka plan isinde giris penceresine cevap verecek kimse yok
    LO_CLIENT->PROPERTYTYPE_LOGON_POPUP = IF_HTTP_CLIENT=>CO_DISABLED.
    " yonlendirme izlenmez: sifreli govde baska adrese gitmesin
    LO_CLIENT->PROPERTYTYPE_REDIRECT = IF_HTTP_CLIENT=>CO_DISABLED.
    LO_CLIENT->REQUEST->SET_METHOD( 'POST' ).

    CONCATENATE '"' IV_ACTION '"' INTO LV_ACTION.

    LO_CLIENT->REQUEST->SET_HEADER_FIELD( NAME  = 'SOAPAction'
                                          VALUE = LV_ACTION ).
    LO_CLIENT->REQUEST->SET_HEADER_FIELD(
      NAME  = 'Content-Type'
      VALUE = 'text/xml; charset=utf-8' ).

    LO_OUT = CL_ABAP_CONV_OUT_CE=>CREATE( ENCODING = 'UTF-8' ).
    LO_OUT->CONVERT( EXPORTING DATA   = IV_BODY
                     IMPORTING BUFFER = LV_DATA ).
    LO_CLIENT->REQUEST->SET_DATA( LV_DATA ).

    LO_CLIENT->SEND(
      EXCEPTIONS
        HTTP_COMMUNICATION_FAILURE = 1
        HTTP_INVALID_STATE         = 2
        HTTP_PROCESSING_FAILED     = 3
        HTTP_INVALID_TIMEOUT       = 4
        OTHERS                     = 5 ).
    IF SY-SUBRC EQ 0.

      LO_CLIENT->RECEIVE(
        EXCEPTIONS
          HTTP_COMMUNICATION_FAILURE = 1
          HTTP_INVALID_STATE         = 2
          HTTP_PROCESSING_FAILED     = 3
          OTHERS                     = 4 ).

    ENDIF.

    IF SY-SUBRC NE 0.

      LO_CLIENT->GET_LAST_ERROR( IMPORTING MESSAGE = LV_MESSAGE ).
      LO_CLIENT->CLOSE( ).

      IF LV_MESSAGE CS 'PEER_CERT_UNTRUSTED'.

        LV_TEXT = LCL_VIZITE_TEXT=>GET( 'NO_TRUST' ).
        RAISE EXCEPTION TYPE LCX_VIZITE
          EXPORTING
            CODE = LIF_VIZITE=>CODE-NO_TRUST
            TEXT = LV_TEXT.

      ENDIF.

      SPLIT LV_MESSAGE AT CL_ABAP_CHAR_UTILITIES=>NEWLINE
            INTO LV_MESSAGE LV_REST.
      LV_TEXT = LCL_VIZITE_TEXT=>GET( IV_KEY = 'NO_CONN'
                                      IV_1   = LV_MESSAGE ).
      RAISE EXCEPTION TYPE LCX_VIZITE
        EXPORTING
          CODE = LIF_VIZITE=>CODE-NO_CONN
          TEXT = LV_TEXT.

    ENDIF.

    LO_CLIENT->RESPONSE->GET_STATUS(
      IMPORTING
        CODE   = LV_CODE
        REASON = RS_HTTP-REASON ).
    RS_HTTP-STATUS = LV_CODE.
    LV_DATA = LO_CLIENT->RESPONSE->GET_DATA( ).
    LO_CLIENT->CLOSE( ).

    IF LV_DATA IS NOT INITIAL.

      TRY.

          LO_IN = CL_ABAP_CONV_IN_CE=>CREATE( ENCODING = 'UTF-8'
                                              INPUT    = LV_DATA ).
          LO_IN->READ( IMPORTING DATA = RS_HTTP-BODY ).

        CATCH CX_ROOT.

          RS_HTTP-BODY = `(UTF-8 değil)`.

      ENDTRY.

    ENDIF.

  ENDMETHOD.

ENDCLASS.

*----------------------------------------------------------------------*
* Vizite istemcisi: giris, token, metotlar
* Token 25 dakika kullanilir; 106 gelirse bir kez yeniden giris
* yapilip ayni cagri tekrarlanir (106'da SGK istegi islememistir).
* 105'te tekrar denenmez, hesap kilitlenmesin.
* Cevap hic gelmediyse yazma cagrilari tekrarlanmaz.
*----------------------------------------------------------------------*
CLASS LCL_VIZITE_CLIENT DEFINITION FINAL.

  PUBLIC SECTION.

    " Raw row limit of the latest date search, before local filtering
    DATA: MV_LOGINS    TYPE I READ-ONLY,
          MV_LIMIT_HIT TYPE ABAP_BOOL READ-ONLY.

    METHODS CONSTRUCTOR
      IMPORTING
        !IO_BACKEND         TYPE REF TO LIF_VIZITE_BACKEND OPTIONAL
        !IV_DESTINATION     TYPE RFCDEST
        !IV_KEY_DESTINATION TYPE RFCDEST
        !IS_SCREEN          TYPE LIF_VIZITE=>TY_CREDENTIALS
                            OPTIONAL .
    METHODS SEARCH_BY_DATE
      IMPORTING
        !IV_DATE          TYPE D
        !IV_TCKN          TYPE CSEQUENCE OPTIONAL
      RETURNING
        VALUE(RT_REPORTS) TYPE LIF_VIZITE=>TY_REPORTS
      RAISING
        LCX_VIZITE .
    METHODS APPROVED
      IMPORTING
        !IV_FROM          TYPE D
        !IV_TO            TYPE D
      RETURNING
        VALUE(RT_REPORTS) TYPE LIF_VIZITE=>TY_REPORTS
      RAISING
        LCX_VIZITE .
    METHODS APPROVED_DETAIL
      IMPORTING
        !IV_MEDULA_ID     TYPE CSEQUENCE
      RETURNING
        VALUE(RT_DETAILS) TYPE LIF_VIZITE=>TY_DETAILS
      RAISING
        LCX_VIZITE .
    METHODS CLOSE_REPORT
      IMPORTING
        !IV_MEDULA_ID    TYPE CSEQUENCE
      RETURNING
        VALUE(RS_ANSWER) TYPE LIF_VIZITE=>TY_ANSWER
      RAISING
        LCX_VIZITE .
    METHODS CONFIRM
      IMPORTING
        !IS_NOTICE       TYPE LIF_VIZITE=>TY_NOTICE
      RETURNING
        VALUE(RS_ANSWER) TYPE LIF_VIZITE=>TY_ANSWER
      RAISING
        LCX_VIZITE .
    METHODS NOT_MY_EMPLOYEE
      IMPORTING
        !IS_NOTICE       TYPE LIF_VIZITE=>TY_NOTICE
      RETURNING
        VALUE(RS_ANSWER) TYPE LIF_VIZITE=>TY_ANSWER
      RAISING
        LCX_VIZITE .
    METHODS CANCEL
      IMPORTING
        !IV_MEDULA_ID    TYPE CSEQUENCE
        !IV_BILDIRIM_ID  TYPE CSEQUENCE
      RETURNING
        VALUE(RS_ANSWER) TYPE LIF_VIZITE=>TY_ANSWER
      RAISING
        LCX_VIZITE .
    " Gonderilecek istegin maskeli hali, onizleme icin
    METHODS PREVIEW
      IMPORTING
        !IV_METHOD    TYPE CSEQUENCE
        !IS_NOTICE    TYPE LIF_VIZITE=>TY_NOTICE OPTIONAL
        !IV_BILDIRIM  TYPE CSEQUENCE OPTIONAL
      RETURNING
        VALUE(RV_XML) TYPE STRING .
    METHODS HAS_AUTHORITY
      IMPORTING
        !IV_VALUE     TYPE CSEQUENCE
      RETURNING
        VALUE(RV_YES) TYPE ABAP_BOOL .
    " yalniz wsLogin: veri okumaz, yazmaz (kurulum testi)
    METHODS TEST_LOGIN
      RAISING
        LCX_VIZITE .
    CLASS-METHODS TO_REPORTS
      IMPORTING
        !IT_ROWS          TYPE LIF_VIZITE=>TY_ROWS
      RETURNING
        VALUE(RT_REPORTS) TYPE LIF_VIZITE=>TY_REPORTS .
    CLASS-METHODS TO_DETAILS
      IMPORTING
        !IT_ROWS          TYPE LIF_VIZITE=>TY_ROWS
      RETURNING
        VALUE(RT_DETAILS) TYPE LIF_VIZITE=>TY_DETAILS .
    CLASS-METHODS NOTICE_FIELDS
      IMPORTING
        !IV_METHOD       TYPE CSEQUENCE
        !IS_NOTICE       TYPE LIF_VIZITE=>TY_NOTICE
      RETURNING
        VALUE(RT_FIELDS) TYPE LIF_VIZITE=>TY_FIELDS .

  PRIVATE SECTION.

    TYPES: TY_SECONDS TYPE P LENGTH 16 DECIMALS 0.

    DATA: MO_BACKEND TYPE REF TO LIF_VIZITE_BACKEND.

    DATA: MS_SCREEN TYPE LIF_VIZITE=>TY_CREDENTIALS,
          MS_CRED   TYPE LIF_VIZITE=>TY_CREDENTIALS.

    DATA: MV_LOCKED   TYPE ABAP_BOOL,
          MV_DEST     TYPE RFCDEST,
          MV_KEY_DEST TYPE RFCDEST,
          MV_TOKEN    TYPE STRING,
          MV_TOKEN_AT TYPE TY_SECONDS.

    METHODS LOGIN
      RAISING
        LCX_VIZITE .
    METHODS READ_CREDENTIALS
      RAISING
        LCX_VIZITE .
    METHODS EXECUTE
      IMPORTING
        !IV_METHOD TYPE CSEQUENCE
        !IT_FIELDS TYPE LIF_VIZITE=>TY_FIELDS
      EXPORTING
        !ES_ANSWER TYPE LIF_VIZITE=>TY_ANSWER
        !ET_ROWS   TYPE LIF_VIZITE=>TY_ROWS
      RAISING
        LCX_VIZITE .
    METHODS READ_ROWS
      IMPORTING
        !IV_METHOD     TYPE CSEQUENCE
        !IT_FIELDS     TYPE LIF_VIZITE=>TY_FIELDS
      RETURNING
        VALUE(RT_ROWS) TYPE LIF_VIZITE=>TY_ROWS
      RAISING
        LCX_VIZITE .
    METHODS SEND
      IMPORTING
        !IV_METHOD     TYPE CSEQUENCE
        !IV_BODY       TYPE STRING
      RETURNING
        VALUE(RV_BODY) TYPE STRING
      RAISING
        LCX_VIZITE .
    CLASS-METHODS ADD
      IMPORTING
        !IV_NAME   TYPE CSEQUENCE
        !IV_VALUE  TYPE CSEQUENCE
      CHANGING
        !CT_FIELDS TYPE LIF_VIZITE=>TY_FIELDS .
    CLASS-METHODS NOW
      RETURNING
        VALUE(RV_SECONDS) TYPE TY_SECONDS .
    CLASS-METHODS FIELD
      IMPORTING
        !IT_FIELDS      TYPE LIF_VIZITE=>TY_FIELDS
        !IV_NAME        TYPE CSEQUENCE
      RETURNING
        VALUE(RV_VALUE) TYPE STRING .

ENDCLASS.

CLASS LCL_VIZITE_CLIENT IMPLEMENTATION.

  METHOD CONSTRUCTOR.

    IF IO_BACKEND IS BOUND.

      MO_BACKEND = IO_BACKEND.

    ELSE.

      CREATE OBJECT MO_BACKEND TYPE LCL_VIZITE_BACKEND.

    ENDIF.

    MV_DEST = IV_DESTINATION.
    MV_KEY_DEST = IV_KEY_DESTINATION.
    MS_SCREEN = IS_SCREEN.

  ENDMETHOD.

  METHOD TEST_LOGIN.

    CLEAR MV_TOKEN.
    LOGIN( ).

  ENDMETHOD.

  METHOD HAS_AUTHORITY.

    RV_YES = MO_BACKEND->HAS_AUTHORITY( IV_VALUE ).

  ENDMETHOD.

  METHOD SEARCH_BY_DATE.

    DATA: LT_FIELDS TYPE LIF_VIZITE=>TY_FIELDS,
          LT_ROWS   TYPE LIF_VIZITE=>TY_ROWS.

    DATA: LV_DATE TYPE STRING,
          LV_YES  TYPE ABAP_BOOL,
          LV_TCKN TYPE STRING.

    CLEAR MV_LIMIT_HIT.

    CALL FUNCTION 'DATE_CHECK_PLAUSIBILITY'
      EXPORTING
        DATE                      = IV_DATE
      EXCEPTIONS
        PLAUSIBILITY_CHECK_FAILED = 1
        OTHERS                    = 2.

    IF SY-SUBRC NE 0 OR IV_DATE IS INITIAL.

      RAISE EXCEPTION TYPE LCX_VIZITE
        EXPORTING
          CODE = LIF_VIZITE=>CODE-BAD_INPUT
          TEXT = `Geçerli bir poliklinik kesim tarihi girin`.

    ENDIF.

    IF IV_TCKN IS SUPPLIED.

      LV_YES = LCL_VIZITE_UTIL=>IS_VALID_TCKN( IV_TCKN ).

      IF LV_YES EQ ABAP_FALSE.

        RAISE EXCEPTION TYPE LCX_VIZITE
          EXPORTING
            CODE = LIF_VIZITE=>CODE-BAD_INPUT
            TEXT = `Geçerli bir TC kimlik numarası değil`.

      ENDIF.

      LV_TCKN = IV_TCKN.

    ENDIF.

    LV_DATE = LCL_VIZITE_UTIL=>TO_SGK_DATE( IV_DATE ).

    ADD( EXPORTING IV_NAME   = 'tarih'
                   IV_VALUE  = LV_DATE
         CHANGING  CT_FIELDS = LT_FIELDS ).

    LT_ROWS = READ_ROWS( IV_METHOD = 'raporAramaTarihile'
                         IT_FIELDS = LT_FIELDS ).

    IF LINES( LT_ROWS ) GE LIF_VIZITE=>MAX_ROWS.

      MV_LIMIT_HIT = ABAP_TRUE.

    ENDIF.

    RT_REPORTS = TO_REPORTS( LT_ROWS ).

    IF IV_TCKN IS SUPPLIED.

      DELETE RT_REPORTS WHERE TCKN NE LV_TCKN.

    ENDIF.

  ENDMETHOD.

  METHOD APPROVED.

    DATA: LT_FIELDS TYPE LIF_VIZITE=>TY_FIELDS,
          LT_ROWS   TYPE LIF_VIZITE=>TY_ROWS.

    DATA: LV_DATE TYPE STRING.

    LV_DATE = LCL_VIZITE_UTIL=>TO_SGK_DATE( IV_FROM ).

    ADD( EXPORTING IV_NAME   = 'tarih1'
                   IV_VALUE  = LV_DATE
         CHANGING  CT_FIELDS = LT_FIELDS ).

    LV_DATE = LCL_VIZITE_UTIL=>TO_SGK_DATE( IV_TO ).

    ADD( EXPORTING IV_NAME   = 'tarih2'
                   IV_VALUE  = LV_DATE
         CHANGING  CT_FIELDS = LT_FIELDS ).

    LT_ROWS = READ_ROWS( IV_METHOD = 'onayliRaporlarTarihile'
                         IT_FIELDS = LT_FIELDS ).
    RT_REPORTS = TO_REPORTS( LT_ROWS ).

  ENDMETHOD.

  METHOD APPROVED_DETAIL.

    DATA: LT_FIELDS TYPE LIF_VIZITE=>TY_FIELDS,
          LT_ROWS   TYPE LIF_VIZITE=>TY_ROWS.

    ADD( EXPORTING IV_NAME   = 'medulaRaporId'
                   IV_VALUE  = IV_MEDULA_ID
         CHANGING  CT_FIELDS = LT_FIELDS ).

    LT_ROWS = READ_ROWS( IV_METHOD = 'onayliRaporlarDetay'
                         IT_FIELDS = LT_FIELDS ).
    RT_DETAILS = TO_DETAILS( LT_ROWS ).

  ENDMETHOD.

  METHOD CLOSE_REPORT.

    DATA: LT_FIELDS TYPE LIF_VIZITE=>TY_FIELDS.

    ADD( EXPORTING IV_NAME   = 'medulaRaporId'
                   IV_VALUE  = IV_MEDULA_ID
         CHANGING  CT_FIELDS = LT_FIELDS ).

    CALL METHOD EXECUTE
      EXPORTING
        IV_METHOD = 'raporOkunduKapat'
        IT_FIELDS = LT_FIELDS
      IMPORTING
        ES_ANSWER = RS_ANSWER.

  ENDMETHOD.

  METHOD CONFIRM.

    DATA: LT_FIELDS TYPE LIF_VIZITE=>TY_FIELDS.

    LT_FIELDS = NOTICE_FIELDS( IV_METHOD = 'raporOnay'
                               IS_NOTICE = IS_NOTICE ).

    CALL METHOD EXECUTE
      EXPORTING
        IV_METHOD = 'raporOnay'
        IT_FIELDS = LT_FIELDS
      IMPORTING
        ES_ANSWER = RS_ANSWER.

  ENDMETHOD.

  METHOD NOT_MY_EMPLOYEE.

    DATA: LT_FIELDS TYPE LIF_VIZITE=>TY_FIELDS.

    LT_FIELDS = NOTICE_FIELDS( IV_METHOD = 'personelimDegildir'
                               IS_NOTICE = IS_NOTICE ).

    CALL METHOD EXECUTE
      EXPORTING
        IV_METHOD = 'personelimDegildir'
        IT_FIELDS = LT_FIELDS
      IMPORTING
        ES_ANSWER = RS_ANSWER.

  ENDMETHOD.

  METHOD CANCEL.

    DATA: LT_FIELDS TYPE LIF_VIZITE=>TY_FIELDS.

    " kilavuz yalniz medulaRaporId diyor, WSDL bildirimId de istiyor
    ADD( EXPORTING IV_NAME   = 'medulaRaporId'
                   IV_VALUE  = IV_MEDULA_ID
         CHANGING  CT_FIELDS = LT_FIELDS ).
    ADD( EXPORTING IV_NAME   = 'bildirimId'
                   IV_VALUE  = IV_BILDIRIM_ID
         CHANGING  CT_FIELDS = LT_FIELDS ).

    CALL METHOD EXECUTE
      EXPORTING
        IV_METHOD = 'onaylIptal'
        IT_FIELDS = LT_FIELDS
      IMPORTING
        ES_ANSWER = RS_ANSWER.

  ENDMETHOD.

  METHOD NOTICE_FIELDS.

    DATA: LV_DATE TYPE STRING.

    " alan sirasi WSDL'deki gibi
    ADD( EXPORTING IV_NAME   = 'tckNo'
                   IV_VALUE  = IS_NOTICE-TCKN
         CHANGING  CT_FIELDS = RT_FIELDS ).
    ADD( EXPORTING IV_NAME   = 'vaka'
                   IV_VALUE  = IS_NOTICE-VAKA
         CHANGING  CT_FIELDS = RT_FIELDS ).
    ADD( EXPORTING IV_NAME   = 'medulaRaporId'
                   IV_VALUE  = IS_NOTICE-MEDULA_ID
         CHANGING  CT_FIELDS = RT_FIELDS ).

    IF IV_METHOD EQ 'raporOnay'.

      LV_DATE = LCL_VIZITE_UTIL=>TO_SGK_DATE( IS_NOTICE-DATE ).

      ADD( EXPORTING IV_NAME   = 'nitelikDurumu'
                     IV_VALUE  = IS_NOTICE-NITELIK
           CHANGING  CT_FIELDS = RT_FIELDS ).
      ADD( EXPORTING IV_NAME   = 'tarih'
                     IV_VALUE  = LV_DATE
           CHANGING  CT_FIELDS = RT_FIELDS ).

    ENDIF.

  ENDMETHOD.

  METHOD PREVIEW.

    DATA: LT_FIELDS TYPE LIF_VIZITE=>TY_FIELDS,
          LT_ALL    TYPE LIF_VIZITE=>TY_FIELDS.

    DATA: LV_XML TYPE STRING.

    CASE IV_METHOD.

      WHEN 'onaylIptal'.

        ADD( EXPORTING IV_NAME   = 'medulaRaporId'
                       IV_VALUE  = IS_NOTICE-MEDULA_ID
             CHANGING  CT_FIELDS = LT_FIELDS ).
        ADD( EXPORTING IV_NAME   = 'bildirimId'
                       IV_VALUE  = IV_BILDIRIM
             CHANGING  CT_FIELDS = LT_FIELDS ).

      WHEN OTHERS.

        LT_FIELDS = NOTICE_FIELDS( IV_METHOD = IV_METHOD
                                   IS_NOTICE = IS_NOTICE ).

    ENDCASE.

    " kimlik alanlari onizlemede hic doldurulmaz
    ADD( EXPORTING IV_NAME   = 'kullaniciAdi'
                   IV_VALUE  = '***'
         CHANGING  CT_FIELDS = LT_ALL ).
    ADD( EXPORTING IV_NAME   = 'isyeriKodu'
                   IV_VALUE  = '***'
         CHANGING  CT_FIELDS = LT_ALL ).
    ADD( EXPORTING IV_NAME   = 'wsToken'
                   IV_VALUE  = '***'
         CHANGING  CT_FIELDS = LT_ALL ).

    APPEND LINES OF LT_FIELDS TO LT_ALL.

    LV_XML = LCL_VIZITE_SOAP=>BUILD( IV_METHOD = IV_METHOD
                                     IT_FIELDS = LT_ALL ).
    RV_XML = LCL_VIZITE_SOAP=>MASK( LV_XML ).

  ENDMETHOD.

  METHOD READ_CREDENTIALS.

    DATA: LS_KEY TYPE LIF_VIZITE=>TY_CREDENTIALS.

    DATA: LV_PREFIX TYPE STRING,
          LV_HOST   TYPE STRING,
          LV_DEST   TYPE STRING,
          LV_TYPE   TYPE RFCDES-RFCTYPE,
          LV_TEXT   TYPE STRING,
          LV_YES    TYPE ABAP_BOOL.

    IF MS_CRED IS NOT INITIAL.

      RETURN.

    ENDIF.

    " kasa hedefini kullanamayan Vizite'ye hic baglanamaz
    LV_YES = MO_BACKEND->HAS_AUTHORITY( MV_KEY_DEST ).

    IF LV_YES EQ ABAP_FALSE.

      LV_TEXT = LCL_VIZITE_TEXT=>GET( IV_KEY = 'NO_AUTH'
                                      IV_1   = MV_KEY_DEST ).
      RAISE EXCEPTION TYPE LCX_VIZITE
        EXPORTING
          CODE = LIF_VIZITE=>CODE-NO_AUTH
          TEXT = LV_TEXT.

    ENDIF.

    LV_TYPE = MO_BACKEND->DESTINATION_TYPE( MV_DEST ).

    " sifre yalniz SGK'ya gider: hedef baska host'u gosteriyorsa dur
    IF LV_TYPE EQ 'G'.

      LV_HOST = MO_BACKEND->READ_HOST( MV_DEST ).
      TRANSLATE LV_HOST TO LOWER CASE.
      CONDENSE LV_HOST NO-GAPS.

      LV_DEST = MV_DEST.

      IF LV_HOST NE LIF_VIZITE=>SGK_HOST.

        LV_TEXT = LCL_VIZITE_TEXT=>GET( IV_KEY = 'BAD_HOST'
                                        IV_1   = LV_DEST
                                        IV_2   = LV_HOST ).
        RAISE EXCEPTION TYPE LCX_VIZITE
          EXPORTING
            CODE = LIF_VIZITE=>CODE-BAD_HOST
            TEXT = LV_TEXT.

      ENDIF.

      " sifre duz HTTP ile gitmesin
      LV_YES = MO_BACKEND->READ_TLS( MV_DEST ).

      IF LV_YES EQ ABAP_FALSE.

        LV_TEXT = LCL_VIZITE_TEXT=>GET( IV_KEY = 'BAD_TLS'
                                        IV_1   = LV_DEST ).
        RAISE EXCEPTION TYPE LCX_VIZITE
          EXPORTING
            CODE = LIF_VIZITE=>CODE-BAD_HOST
            TEXT = LV_TEXT.

      ENDIF.

    ENDIF.

    IF LV_TYPE NE 'G'.

      LV_TEXT = LCL_VIZITE_TEXT=>GET( IV_KEY = 'NO_DEST'
                                      IV_1   = MV_DEST ).
      RAISE EXCEPTION TYPE LCX_VIZITE
        EXPORTING
          CODE = LIF_VIZITE=>CODE-NO_DEST
          TEXT = LV_TEXT.

    ENDIF.

    IF MS_SCREEN-USER IS NOT INITIAL
       AND MS_SCREEN-WORKPLACE IS NOT INITIAL
       AND MS_SCREEN-PASSWORD IS NOT INITIAL.

      " hepsi ekrandan: kasa hedefi gerekmez
      MS_CRED = MS_SCREEN.
      RETURN.

    ENDIF.

    LV_PREFIX = MO_BACKEND->READ_PREFIX( MV_KEY_DEST ).
    LS_KEY = LCL_VIZITE_UTIL=>PARSE_KEY( IV_PREFIX = LV_PREFIX
                                         IV_DEST   = MV_KEY_DEST ).
    MS_CRED = LS_KEY.

    " ekrandan girilen deger kasadakini ezer
    IF MS_SCREEN-USER IS NOT INITIAL.

      MS_CRED-USER = MS_SCREEN-USER.

    ENDIF.

    IF MS_SCREEN-WORKPLACE IS NOT INITIAL.

      MS_CRED-WORKPLACE = MS_SCREEN-WORKPLACE.

    ENDIF.

    IF MS_SCREEN-PASSWORD IS NOT INITIAL.

      MS_CRED-PASSWORD = MS_SCREEN-PASSWORD.

    ENDIF.

    CLEAR: LS_KEY, LV_PREFIX.

  ENDMETHOD.

  METHOD LOGIN.

    DATA: LT_FIELDS TYPE LIF_VIZITE=>TY_FIELDS,
          LT_ROWS   TYPE LIF_VIZITE=>TY_ROWS.

    DATA: LS_ANSWER TYPE LIF_VIZITE=>TY_ANSWER.

    DATA: LV_XML   TYPE STRING,
          LV_BODY  TYPE STRING,
          LV_TOKEN TYPE STRING,
          LV_TEXT  TYPE STRING.

    " bir kez 105 geldiyse ayni bilgilerle bir daha denenmez
    IF MV_LOCKED EQ ABAP_TRUE.

      LV_TEXT = LCL_VIZITE_TEXT=>GET( 'LOGIN' ).
      RAISE EXCEPTION TYPE LCX_VIZITE
        EXPORTING
          CODE = LIF_VIZITE=>CODE-LOGIN
          TEXT = LV_TEXT.

    ENDIF.

    READ_CREDENTIALS( ).

    ADD( EXPORTING IV_NAME   = 'kullaniciAdi'
                   IV_VALUE  = MS_CRED-USER
         CHANGING  CT_FIELDS = LT_FIELDS ).
    ADD( EXPORTING IV_NAME   = 'isyeriKodu'
                   IV_VALUE  = MS_CRED-WORKPLACE
         CHANGING  CT_FIELDS = LT_FIELDS ).
    ADD( EXPORTING IV_NAME   = 'isyeriSifresi'
                   IV_VALUE  = MS_CRED-PASSWORD
         CHANGING  CT_FIELDS = LT_FIELDS ).

    LV_XML = LCL_VIZITE_SOAP=>BUILD( IV_METHOD = 'wsLogin'
                                     IT_FIELDS = LT_FIELDS ).
    CLEAR LT_FIELDS.

    MV_LOGINS = MV_LOGINS + 1.

    LV_BODY = SEND( IV_METHOD = 'wsLogin'
                    IV_BODY   = LV_XML ).
    CLEAR LV_XML.

    CALL METHOD LCL_VIZITE_SOAP=>PARSE
      EXPORTING
        IV_XML    = LV_BODY
      IMPORTING
        ES_ANSWER = LS_ANSWER
        EV_TOKEN  = LV_TOKEN
        ET_ROWS   = LT_ROWS.

    IF LS_ANSWER-CODE EQ LIF_VIZITE=>CODE-LOGIN.

      MV_LOCKED = ABAP_TRUE.
      LV_TEXT = LCL_VIZITE_TEXT=>GET( 'LOGIN' ).
      RAISE EXCEPTION TYPE LCX_VIZITE
        EXPORTING
          CODE = LS_ANSWER-CODE
          TEXT = LV_TEXT.

    ENDIF.

    IF LS_ANSWER-CODE NE LIF_VIZITE=>CODE-OK OR LV_TOKEN IS INITIAL.

      LV_TEXT = LCL_VIZITE_TEXT=>GET( IV_KEY = 'SGK'
                                      IV_1   = LS_ANSWER-CODE
                                      IV_2   = LS_ANSWER-MESSAGE ).
      RAISE EXCEPTION TYPE LCX_VIZITE
        EXPORTING
          CODE = LS_ANSWER-CODE
          TEXT = LV_TEXT.

    ENDIF.

    MV_TOKEN = LV_TOKEN.
    MV_TOKEN_AT = NOW( ).

  ENDMETHOD.

  METHOD EXECUTE.

    DATA: LT_ALL TYPE LIF_VIZITE=>TY_FIELDS.

    DATA: LV_XML  TYPE STRING,
          LV_BODY TYPE STRING,
          LV_AGE  TYPE TY_SECONDS,
          LV_TRY  TYPE I.

    CLEAR: ES_ANSWER, ET_ROWS.

    DO 2 TIMES.

      LV_TRY = SY-INDEX.

      IF MV_TOKEN IS NOT INITIAL.

        LV_AGE = NOW( ) - MV_TOKEN_AT.

        IF LV_AGE GT LIF_VIZITE=>TOKEN_SECONDS.

          CLEAR MV_TOKEN.

        ENDIF.

      ENDIF.

      IF MV_TOKEN IS INITIAL.

        LOGIN( ).

      ENDIF.

      CLEAR LT_ALL.

      ADD( EXPORTING IV_NAME   = 'kullaniciAdi'
                     IV_VALUE  = MS_CRED-USER
           CHANGING  CT_FIELDS = LT_ALL ).
      ADD( EXPORTING IV_NAME   = 'isyeriKodu'
                     IV_VALUE  = MS_CRED-WORKPLACE
           CHANGING  CT_FIELDS = LT_ALL ).
      ADD( EXPORTING IV_NAME   = 'wsToken'
                     IV_VALUE  = MV_TOKEN
           CHANGING  CT_FIELDS = LT_ALL ).

      APPEND LINES OF IT_FIELDS TO LT_ALL.

      LV_XML = LCL_VIZITE_SOAP=>BUILD( IV_METHOD = IV_METHOD
                                       IT_FIELDS = LT_ALL ).
      LV_BODY = SEND( IV_METHOD = IV_METHOD
                      IV_BODY   = LV_XML ).

      CALL METHOD LCL_VIZITE_SOAP=>PARSE
        EXPORTING
          IV_XML    = LV_BODY
        IMPORTING
          ES_ANSWER = ES_ANSWER
          ET_ROWS   = ET_ROWS.

      " token suresi dolmus: SGK istegi islemedi, bir kez daha
      IF ES_ANSWER-CODE EQ LIF_VIZITE=>CODE-EXPIRED AND LV_TRY EQ 1.

        CLEAR: MV_TOKEN, ES_ANSWER, ET_ROWS.
        CONTINUE.

      ENDIF.

      EXIT.

    ENDDO.

  ENDMETHOD.

  METHOD READ_ROWS.

    DATA: LS_ANSWER TYPE LIF_VIZITE=>TY_ANSWER.

    DATA: LV_TEXT TYPE STRING.

    CALL METHOD EXECUTE
      EXPORTING
        IV_METHOD = IV_METHOD
        IT_FIELDS = IT_FIELDS
      IMPORTING
        ES_ANSWER = LS_ANSWER
        ET_ROWS   = RT_ROWS.

    CASE LS_ANSWER-CODE.

      WHEN LIF_VIZITE=>CODE-OK.

      WHEN '501' OR '502' OR '503' OR '504' OR '505'.

        " kayit bulunamadi: bos liste
        CLEAR RT_ROWS.

      WHEN OTHERS.

        LV_TEXT = LCL_VIZITE_TEXT=>GET( IV_KEY = 'SGK'
                                        IV_1   = LS_ANSWER-CODE
                                        IV_2   = LS_ANSWER-MESSAGE ).
        RAISE EXCEPTION TYPE LCX_VIZITE
          EXPORTING
            CODE = LS_ANSWER-CODE
            TEXT = LV_TEXT.

    ENDCASE.

  ENDMETHOD.

  METHOD SEND.

    DATA: LS_HTTP TYPE LIF_VIZITE=>TY_HTTP.

    DATA: LV_STATUS TYPE STRING,
          LV_TEXT   TYPE STRING.

    LS_HTTP = MO_BACKEND->CALL( IV_DESTINATION = MV_DEST
                                IV_ACTION      = IV_METHOD
                                IV_BODY        = IV_BODY ).

    " SOAP hatalari 500 ile gelir ama govdede zarf vardir
    IF LS_HTTP-STATUS NE 200 AND LS_HTTP-BODY NS 'Envelope'.

      LV_STATUS = LS_HTTP-STATUS.
      CONDENSE LV_STATUS.
      LV_TEXT = LCL_VIZITE_TEXT=>GET( IV_KEY = 'HTTP'
                                      IV_1   = LV_STATUS
                                      IV_2   = LS_HTTP-REASON ).
      RAISE EXCEPTION TYPE LCX_VIZITE
        EXPORTING
          CODE = LIF_VIZITE=>CODE-HTTP
          TEXT = LV_TEXT.

    ENDIF.

    RV_BODY = LS_HTTP-BODY.

  ENDMETHOD.

  METHOD TO_REPORTS.

    DATA: LT_FIELDS TYPE LIF_VIZITE=>TY_FIELDS.

    DATA: LS_REPORT TYPE LIF_VIZITE=>TY_REPORT,
          LS_FIELD  TYPE LIF_VIZITE=>TY_FIELD.

    DATA: LV_OFF  TYPE I,
          LV_NEXT TYPE I.

    LOOP AT IT_ROWS INTO LT_FIELDS.

      CLEAR LS_REPORT.

      LOOP AT LT_FIELDS INTO LS_FIELD.

        CASE LS_FIELD-NAME.

          WHEN 'TCKIMLIKNO'.

            LS_REPORT-TCKN = LS_FIELD-VALUE.

          WHEN 'AD'.

            LS_REPORT-AD = LS_FIELD-VALUE.

          WHEN 'SOYAD'.

            LS_REPORT-SOYAD = LS_FIELD-VALUE.

          WHEN 'SIGORTALIADSOYAD'.

            " kilavuzdaki eski bicim: ad ve soyad tek alanda
            IF LS_REPORT-AD IS INITIAL.

              LS_REPORT-AD = LS_FIELD-VALUE.

            ENDIF.

          WHEN 'MEDULARAPORID'.

            LS_REPORT-MEDULA_ID = LS_FIELD-VALUE.

          WHEN 'RAPORTAKIPNO'.

            LS_REPORT-TAKIP_NO = LS_FIELD-VALUE.

          WHEN 'RAPORSIRANO'.

            LS_REPORT-SIRA_NO = LS_FIELD-VALUE.

          WHEN 'POLIKLINIKTAR'.

            LS_REPORT-POL_DATE =
              LCL_VIZITE_UTIL=>FROM_SGK_DATE( LS_FIELD-VALUE ).

          WHEN 'YATRAPBASTAR'.

            LS_REPORT-YAT_BEGIN =
              LCL_VIZITE_UTIL=>FROM_SGK_DATE( LS_FIELD-VALUE ).

          WHEN 'YATRAPBITTAR'.

            LS_REPORT-YAT_END =
              LCL_VIZITE_UTIL=>FROM_SGK_DATE( LS_FIELD-VALUE ).

          WHEN 'ABASTAR'.

            LS_REPORT-AYK_BEGIN =
              LCL_VIZITE_UTIL=>FROM_SGK_DATE( LS_FIELD-VALUE ).

          WHEN 'ABITTAR'.

            LS_REPORT-AYK_END =
              LCL_VIZITE_UTIL=>FROM_SGK_DATE( LS_FIELD-VALUE ).

          WHEN 'ISBASKONTTAR'.

            LS_REPORT-KONTROL_DATE =
              LCL_VIZITE_UTIL=>FROM_SGK_DATE( LS_FIELD-VALUE ).

          WHEN 'DOGUMONCBASTAR'.

            LS_REPORT-DOGUM_ONCE =
              LCL_VIZITE_UTIL=>FROM_SGK_DATE( LS_FIELD-VALUE ).

          WHEN 'ISKAZASITARIHI'.

            LS_REPORT-KAZA_DATE =
              LCL_VIZITE_UTIL=>FROM_SGK_DATE( LS_FIELD-VALUE ).

          WHEN 'RAPORBITTAR'.

            LS_REPORT-RAPOR_END =
              LCL_VIZITE_UTIL=>FROM_SGK_DATE( LS_FIELD-VALUE ).

          WHEN 'ISVERENEBILDIRILDIGITARIH'.

            LS_REPORT-BILDIRIM_DATE =
              LCL_VIZITE_UTIL=>FROM_SGK_DATE( LS_FIELD-VALUE ).

          WHEN 'BASHEKIMONAYTARIHI'.

            LS_REPORT-BASHEKIM_DATE =
              LCL_VIZITE_UTIL=>FROM_SGK_DATE( LS_FIELD-VALUE ).

          WHEN 'RAPORDURUMU'.

            LS_REPORT-STATUS = LS_FIELD-VALUE.
            CONDENSE LS_REPORT-STATUS.

          WHEN 'VAKA'.

            LS_REPORT-VAKA = LS_FIELD-VALUE.
            CONDENSE LS_REPORT-VAKA.

          WHEN 'VAKAADI'.

            LS_REPORT-VAKA_TEXT = LS_FIELD-VALUE.

          WHEN 'TESISKODU'.

            LS_REPORT-TESIS_KODU = LS_FIELD-VALUE.

          WHEN 'TESISADI'.

            LS_REPORT-TESIS = LS_FIELD-VALUE.

          WHEN 'ARSIV'.

            LS_REPORT-ARSIV = LS_FIELD-VALUE.

          WHEN OTHERS.

        ENDCASE.

        CLEAR: LS_FIELD.

      ENDLOOP.

      CONDENSE LS_REPORT-TCKN NO-GAPS.
      CONDENSE LS_REPORT-MEDULA_ID NO-GAPS.

      " SIGORTALIADSOYAD tek basinaysa son kelime soyaddir
      IF LS_REPORT-SOYAD IS INITIAL.

        CONDENSE LS_REPORT-AD.
        CLEAR LV_OFF.
        FIND ALL OCCURRENCES OF ` ` IN LS_REPORT-AD
             MATCH OFFSET LV_OFF.
        IF SY-SUBRC EQ 0 AND LV_OFF GT 0.

          LV_NEXT = LV_OFF + 1.
          LS_REPORT-SOYAD = LS_REPORT-AD+LV_NEXT.
          LS_REPORT-AD = LS_REPORT-AD(LV_OFF).

        ENDIF.

      ENDIF.

      IF LS_REPORT-VAKA_TEXT IS INITIAL.

        LS_REPORT-VAKA_TEXT =
          LCL_VIZITE_UTIL=>VAKA_TEXT( LS_REPORT-VAKA ).

      ENDIF.

      APPEND LS_REPORT TO RT_REPORTS.

      CLEAR: LT_FIELDS.

    ENDLOOP.

    CLEAR: LT_FIELDS, LS_REPORT, LS_FIELD.

  ENDMETHOD.

  METHOD TO_DETAILS.

    DATA: LT_FIELDS TYPE LIF_VIZITE=>TY_FIELDS.

    DATA: LS_DETAIL TYPE LIF_VIZITE=>TY_DETAIL.

    DATA: LV_VALUE TYPE STRING.

    LOOP AT IT_ROWS INTO LT_FIELDS.

      CLEAR LS_DETAIL.

      LS_DETAIL-MEDULA_ID = FIELD( IT_FIELDS = LT_FIELDS
                                   IV_NAME   = 'MEDULARAPOR_ID' ).
      LS_DETAIL-BILDIRIM_ID = FIELD( IT_FIELDS = LT_FIELDS
                                     IV_NAME   = 'BILDIRIM_ID' ).
      LV_VALUE = FIELD( IT_FIELDS = LT_FIELDS
                        IV_NAME   = 'BASTAR' ).
      LS_DETAIL-BEGIN = LCL_VIZITE_UTIL=>FROM_SGK_DATE( LV_VALUE ).
      LV_VALUE = FIELD( IT_FIELDS = LT_FIELDS
                        IV_NAME   = 'BITTAR' ).
      LS_DETAIL-END = LCL_VIZITE_UTIL=>FROM_SGK_DATE( LV_VALUE ).
      LS_DETAIL-CALISTI = FIELD( IT_FIELDS = LT_FIELDS
                                 IV_NAME   = 'CALISTI_CALISMADI' ).
      LV_VALUE = FIELD( IT_FIELDS = LT_FIELDS
                        IV_NAME   = 'ISLEM_TARIHI' ).
      LS_DETAIL-ISLEM_DATE =
        LCL_VIZITE_UTIL=>FROM_SGK_DATE( LV_VALUE ).
      LS_DETAIL-ODEME = FIELD( IT_FIELDS = LT_FIELDS
                               IV_NAME   = 'ODEMECIKTIMI' ).

      CONDENSE LS_DETAIL-BILDIRIM_ID NO-GAPS.
      CONDENSE LS_DETAIL-MEDULA_ID NO-GAPS.

      APPEND LS_DETAIL TO RT_DETAILS.

      CLEAR: LT_FIELDS.

    ENDLOOP.

    CLEAR: LT_FIELDS, LS_DETAIL.

  ENDMETHOD.

  METHOD FIELD.

    DATA: LS_FIELD TYPE LIF_VIZITE=>TY_FIELD.

    CLEAR LS_FIELD.

    READ TABLE IT_FIELDS
         INTO LS_FIELD
         WITH KEY NAME = IV_NAME.
    IF SY-SUBRC EQ 0.

      RV_VALUE = LS_FIELD-VALUE.

    ENDIF.

  ENDMETHOD.

  METHOD ADD.

    DATA: LS_FIELD TYPE LIF_VIZITE=>TY_FIELD.

    LS_FIELD-NAME = IV_NAME.
    LS_FIELD-VALUE = IV_VALUE.
    APPEND LS_FIELD TO CT_FIELDS.

  ENDMETHOD.

  METHOD NOW.

    DATA: LV_DAYS TYPE P LENGTH 16 DECIMALS 0,
          LV_SECS TYPE I.

    " saniye: gunler * 86400 + gunun saniyesi
    GET TIME.
    LV_DAYS = SY-DATUM.
    LV_SECS = SY-UZEIT.
    RV_SECONDS = LV_DAYS * 86400 + LV_SECS.

  ENDMETHOD.

ENDCLASS.

*----------------------------------------------------------------------*
* Test ikizi ve ornek SGK cevaplari (yalniz ABAP Unit icin)
* TC numaralari sagalamayi gecen bilinen test numaralaridir,
* adlar uydurmadir.
*----------------------------------------------------------------------*
CLASS LTD_VIZITE_BACKEND DEFINITION FINAL FOR TESTING.

  PUBLIC SECTION.

    INTERFACES LIF_VIZITE_BACKEND .

    DATA: MT_REPLIES TYPE STRING_TABLE,
          MT_ACTIONS TYPE STRING_TABLE,
          MT_BODIES  TYPE STRING_TABLE,
          MT_DENIED  TYPE STRING_TABLE.

    DATA: MV_TLS    TYPE ABAP_BOOL VALUE ABAP_TRUE,
          MV_HOST   TYPE STRING VALUE `uyg.sgk.gov.tr`,
          MV_TYPE   TYPE RFCDES-RFCTYPE VALUE 'G',
          MV_PREFIX TYPE STRING VALUE `/11111111110/1234/gizli`,
          MV_STATUS TYPE I VALUE 200.

ENDCLASS.

CLASS LTD_VIZITE_BACKEND IMPLEMENTATION.

  METHOD LIF_VIZITE_BACKEND~HAS_AUTHORITY.

    DATA: LV_VALUE TYPE STRING.

    LV_VALUE = IV_VALUE.

    READ TABLE MT_DENIED
         WITH KEY TABLE_LINE = LV_VALUE
         TRANSPORTING NO FIELDS.
    IF SY-SUBRC NE 0.

      RV_YES = ABAP_TRUE.

    ENDIF.

  ENDMETHOD.

  METHOD LIF_VIZITE_BACKEND~DESTINATION_TYPE.

    RV_TYPE = MV_TYPE.

  ENDMETHOD.

  METHOD LIF_VIZITE_BACKEND~READ_PREFIX.

    RV_PREFIX = MV_PREFIX.

  ENDMETHOD.

  METHOD LIF_VIZITE_BACKEND~READ_HOST.

    RV_HOST = MV_HOST.

  ENDMETHOD.

  METHOD LIF_VIZITE_BACKEND~READ_TLS.

    RV_OK = MV_TLS.

  ENDMETHOD.

  METHOD LIF_VIZITE_BACKEND~CALL.

    DATA: LV_ACTION TYPE STRING.

    LV_ACTION = IV_ACTION.
    APPEND LV_ACTION TO MT_ACTIONS.
    APPEND IV_BODY TO MT_BODIES.

    READ TABLE MT_REPLIES
         INTO RS_HTTP-BODY
         INDEX 1.
    IF SY-SUBRC NE 0.

      RAISE EXCEPTION TYPE LCX_VIZITE
        EXPORTING
          CODE = LIF_VIZITE=>CODE-NO_CONN
          TEXT = `timeout`.

    ENDIF.

    DELETE MT_REPLIES INDEX 1.
    RS_HTTP-STATUS = MV_STATUS.

  ENDMETHOD.

ENDCLASS.

CLASS LTH_VIZITE DEFINITION FINAL FOR TESTING.

  PUBLIC SECTION.

    " <ns1:<method>Response><<method>Return>...
    CLASS-METHODS ENVELOPE
      IMPORTING
        !IV_METHOD     TYPE CSEQUENCE
        !IV_INNER      TYPE CSEQUENCE
      RETURNING
        VALUE(RV_XML)  TYPE STRING .
    CLASS-METHODS ANSWER
      IMPORTING
        !IV_METHOD     TYPE CSEQUENCE
        !IV_CODE       TYPE CSEQUENCE
        !IV_MESSAGE    TYPE CSEQUENCE OPTIONAL
      RETURNING
        VALUE(RV_XML)  TYPE STRING .
    CLASS-METHODS LOGIN_OK
      RETURNING
        VALUE(RV_XML)  TYPE STRING .
    " iki rapor; item adi ve onek secilebilir
    CLASS-METHODS TWO_REPORTS
      IMPORTING
        !IV_METHOD     TYPE CSEQUENCE
        !IV_ITEM       TYPE CSEQUENCE DEFAULT 'item'
        !IV_PREFIX     TYPE CSEQUENCE OPTIONAL
      RETURNING
        VALUE(RV_XML)  TYPE STRING .

ENDCLASS.

CLASS LTH_VIZITE IMPLEMENTATION.

  METHOD ENVELOPE.

    CONCATENATE '<?xml version="1.0" encoding="utf-8"?>'
                '<soapenv:Envelope xmlns:soapenv='
                '"http://schemas.xmlsoap.org/soap/envelope/"'
                ' xmlns:xsi='
                '"http://www.w3.org/2001/XMLSchema-instance">'
                '<soapenv:Body>'
                '<ns1:' IV_METHOD 'Response'
                ' xmlns:ns1="http://service.com">'
                '<' IV_METHOD 'Return>'
                IV_INNER
                '</' IV_METHOD 'Return>'
                '</ns1:' IV_METHOD 'Response>'
                '</soapenv:Body></soapenv:Envelope>'
                INTO RV_XML.

  ENDMETHOD.

  METHOD ANSWER.

    DATA: LV_INNER TYPE STRING.

    CONCATENATE '<sonucAciklama>' IV_MESSAGE '</sonucAciklama>'
                '<sonucKod>' IV_CODE '</sonucKod>'
                INTO LV_INNER.

    RV_XML = ENVELOPE( IV_METHOD = IV_METHOD
                       IV_INNER  = LV_INNER ).

  ENDMETHOD.

  METHOD LOGIN_OK.

    RV_XML = ENVELOPE(
      IV_METHOD = 'wsLogin'
      IV_INNER  = '<sonucKod>0</sonucKod><wsToken>T-1</wsToken>' ).

  ENDMETHOD.

  METHOD TWO_REPORTS.

    DATA: LV_ROW   TYPE STRING,
          LV_ROWS  TYPE STRING,
          LV_INNER TYPE STRING,
          LV_OPEN  TYPE STRING,
          LV_CLOSE TYPE STRING.

    CONCATENATE '<' IV_PREFIX IV_ITEM '>' INTO LV_OPEN.
    CONCATENATE '</' IV_PREFIX IV_ITEM '>' INTO LV_CLOSE.

    CONCATENATE LV_OPEN
                '<TCKIMLIKNO>10000000146</TCKIMLIKNO>'
                '<SIGORTALIADSOYAD>AYSE DENEME</SIGORTALIADSOYAD>'
                '<MEDULARAPORID>900000000000000001</MEDULARAPORID>'
                '<POLIKLINIKTAR>03.11.2026</POLIKLINIKTAR>'
                '<ABASTAR>03.11.2026</ABASTAR>'
                '<ABITTAR>05.11.2026</ABITTAR>'
                '<YATRAPBASTAR xsi:nil="true"/>'
                '<RAPORDURUMU>1</RAPORDURUMU>'
                '<VAKA>3</VAKA><VAKAADI>HASTALIK</VAKAADI>'
                '<YENIALAN>x</YENIALAN>'
                LV_CLOSE
                INTO LV_ROW.
    LV_ROWS = LV_ROW.

    CONCATENATE LV_OPEN
                '<TCKIMLIKNO>22222222220</TCKIMLIKNO>'
                '<SIGORTALIADSOYAD>ALI ORNEK</SIGORTALIADSOYAD>'
                '<MEDULARAPORID>900000000000000002</MEDULARAPORID>'
                '<POLIKLINIKTAR>2026-11-10T00:00:00+03:00'
                '</POLIKLINIKTAR>'
                '<YATRAPBASTAR>10.11.2026</YATRAPBASTAR>'
                '<YATRAPBITTAR>14.11.2026</YATRAPBITTAR>'
                '<VAKA>1</VAKA>'
                LV_CLOSE
                INTO LV_ROW.
    CONCATENATE LV_ROWS LV_ROW INTO LV_ROWS.

    CONCATENATE '<raporAramaTarihileBeanArray>' LV_ROWS
                '</raporAramaTarihileBeanArray>'
                '<sonucAciklama>Başarılı</sonucAciklama>'
                '<sonucKod>0</sonucKod>'
                INTO LV_INNER.

    RV_XML = ENVELOPE( IV_METHOD = IV_METHOD
                       IV_INNER  = LV_INNER ).

  ENDMETHOD.

ENDCLASS.

CLASS LTC_UTIL DEFINITION FINAL FOR TESTING.
  "#AU Risk_Level Harmless
  "#AU Duration Short

  PRIVATE SECTION.

    METHODS TCKN_CHECKSUM FOR TESTING.
    METHODS TCKN_MASK FOR TESTING.
    METHODS DATES FOR TESTING.
    METHODS CODE_TEXTS FOR TESTING.
    METHODS KEY_PREFIX FOR TESTING.
    METHODS KEY_BROKEN FOR TESTING.

ENDCLASS.

CLASS LTC_UTIL IMPLEMENTATION.

  METHOD TCKN_CHECKSUM.

    DATA: LV_YES TYPE ABAP_BOOL.

    LV_YES = LCL_VIZITE_UTIL=>IS_VALID_TCKN( '10000000146' ).
    CL_AUNIT_ASSERT=>ASSERT_EQUALS( ACT = LV_YES
                                    EXP = ABAP_TRUE ).

    LV_YES = LCL_VIZITE_UTIL=>IS_VALID_TCKN( '22222222220' ).
    CL_AUNIT_ASSERT=>ASSERT_EQUALS( ACT = LV_YES
                                    EXP = ABAP_TRUE ).

    LV_YES = LCL_VIZITE_UTIL=>IS_VALID_TCKN( '10000000147' ).
    CL_AUNIT_ASSERT=>ASSERT_EQUALS( ACT = LV_YES
                                    EXP = ABAP_FALSE ).

    LV_YES = LCL_VIZITE_UTIL=>IS_VALID_TCKN( '1000000014' ).
    CL_AUNIT_ASSERT=>ASSERT_EQUALS( ACT = LV_YES
                                    EXP = ABAP_FALSE ).

    LV_YES = LCL_VIZITE_UTIL=>IS_VALID_TCKN( '1000000014A' ).
    CL_AUNIT_ASSERT=>ASSERT_EQUALS( ACT = LV_YES
                                    EXP = ABAP_FALSE ).

    LV_YES = LCL_VIZITE_UTIL=>IS_VALID_TCKN( '01000000146' ).
    CL_AUNIT_ASSERT=>ASSERT_EQUALS( ACT = LV_YES
                                    EXP = ABAP_FALSE ).

  ENDMETHOD.

  METHOD TCKN_MASK.

    DATA: LV_TEXT TYPE STRING.

    LV_TEXT = LCL_VIZITE_UTIL=>MASK_TCKN( '10000000146' ).
    CL_AUNIT_ASSERT=>ASSERT_EQUALS( ACT = LV_TEXT
                                    EXP = `100******46` ).

    LV_TEXT = LCL_VIZITE_UTIL=>MASK_TCKN( '123' ).
    CL_AUNIT_ASSERT=>ASSERT_EQUALS( ACT = LV_TEXT
                                    EXP = `***` ).

    LV_TEXT = LCL_VIZITE_UTIL=>MASK_TCKN( '' ).
    CL_AUNIT_ASSERT=>ASSERT_INITIAL( LV_TEXT ).

  ENDMETHOD.

  METHOD DATES.

    DATA: LV_TEXT TYPE STRING,
          LV_DATE TYPE D.

    LV_TEXT = LCL_VIZITE_UTIL=>TO_SGK_DATE( '20261103' ).
    CL_AUNIT_ASSERT=>ASSERT_EQUALS( ACT = LV_TEXT
                                    EXP = `03.11.2026` ).

    LV_DATE = LCL_VIZITE_UTIL=>FROM_SGK_DATE( '03.11.2026' ).
    CL_AUNIT_ASSERT=>ASSERT_EQUALS( ACT = LV_DATE
                                    EXP = '20261103' ).

    LV_DATE = LCL_VIZITE_UTIL=>FROM_SGK_DATE( '3.11.2026' ).
    CL_AUNIT_ASSERT=>ASSERT_EQUALS( ACT = LV_DATE
                                    EXP = '20261103' ).

    LV_DATE = LCL_VIZITE_UTIL=>FROM_SGK_DATE( '2026-11-03' ).
    CL_AUNIT_ASSERT=>ASSERT_EQUALS( ACT = LV_DATE
                                    EXP = '20261103' ).

    LV_DATE = LCL_VIZITE_UTIL=>FROM_SGK_DATE(
                '2026-11-03T00:00:00+03:00' ).
    CL_AUNIT_ASSERT=>ASSERT_EQUALS( ACT = LV_DATE
                                    EXP = '20261103' ).

    LV_DATE = LCL_VIZITE_UTIL=>FROM_SGK_DATE(
                '03.11.2026 00:00:00' ).
    CL_AUNIT_ASSERT=>ASSERT_EQUALS( ACT = LV_DATE
                                    EXP = '20261103' ).

    LV_DATE = LCL_VIZITE_UTIL=>FROM_SGK_DATE( '31.02.2026' ).
    CL_AUNIT_ASSERT=>ASSERT_INITIAL( LV_DATE ).

    LV_DATE = LCL_VIZITE_UTIL=>FROM_SGK_DATE( 'yok' ).
    CL_AUNIT_ASSERT=>ASSERT_INITIAL( LV_DATE ).

    LV_DATE = LCL_VIZITE_UTIL=>FROM_SGK_DATE( '' ).
    CL_AUNIT_ASSERT=>ASSERT_INITIAL( LV_DATE ).

  ENDMETHOD.

  METHOD CODE_TEXTS.

    DATA: LV_TEXT TYPE STRING.

    LV_TEXT = LCL_VIZITE_UTIL=>VAKA_TEXT( '3' ).
    IF LV_TEXT NE `Hastalık`.

      CL_AUNIT_ASSERT=>FAIL( MSG = 'vaka 3' ).

    ENDIF.

    LV_TEXT = LCL_VIZITE_UTIL=>VAKA_TEXT( '9' ).
    CL_AUNIT_ASSERT=>ASSERT_EQUALS( ACT = LV_TEXT
                                    EXP = `9` ).

    LV_TEXT = LCL_VIZITE_UTIL=>NITELIK_TEXT( '0' ).
    IF LV_TEXT NE `ÇALIŞMADI`.

      CL_AUNIT_ASSERT=>FAIL( MSG = 'nitelik 0' ).

    ENDIF.

    LV_TEXT = LCL_VIZITE_UTIL=>NITELIK_TEXT( '' ).
    CL_AUNIT_ASSERT=>ASSERT_EQUALS( ACT = LV_TEXT
                                    EXP = `?` ).

    LV_TEXT = LCL_VIZITE_UTIL=>STATUS_TEXT( '16' ).
    CL_AUNIT_ASSERT=>ASSERT_CHAR_CP( ACT = LV_TEXT
                                     EXP = '*ontrol*' ).

  ENDMETHOD.

  METHOD KEY_PREFIX.

    DATA: LS_CRED TYPE LIF_VIZITE=>TY_CREDENTIALS.

    DATA: LO_ERROR TYPE REF TO LCX_VIZITE.

    TRY.

        LS_CRED = LCL_VIZITE_UTIL=>PARSE_KEY(
                    '/11111111110/1234/pa/ss' ).

      CATCH LCX_VIZITE INTO LO_ERROR.

        CL_AUNIT_ASSERT=>FAIL( MSG = 'key' ).

    ENDTRY.

    CL_AUNIT_ASSERT=>ASSERT_EQUALS( ACT = LS_CRED-USER
                                    EXP = `11111111110` ).
    CL_AUNIT_ASSERT=>ASSERT_EQUALS( ACT = LS_CRED-WORKPLACE
                                    EXP = `1234` ).
    CL_AUNIT_ASSERT=>ASSERT_EQUALS( ACT = LS_CRED-PASSWORD
                                    EXP = `pa/ss` ).

  ENDMETHOD.

  METHOD KEY_BROKEN.

    DATA: LO_ERROR TYPE REF TO LCX_VIZITE.

    DATA: LS_CRED TYPE LIF_VIZITE=>TY_CREDENTIALS.

    TRY.

        LS_CRED = LCL_VIZITE_UTIL=>PARSE_KEY( '/x' ).
        CL_AUNIT_ASSERT=>FAIL( MSG = 'no error' ).

      CATCH LCX_VIZITE INTO LO_ERROR.

        CL_AUNIT_ASSERT=>ASSERT_EQUALS( ACT = LO_ERROR->CODE
                                        EXP = LIF_VIZITE=>CODE-NO_KEY ).

    ENDTRY.

    CL_AUNIT_ASSERT=>ASSERT_INITIAL( LS_CRED ).

  ENDMETHOD.

ENDCLASS.

CLASS LTC_SOAP DEFINITION FINAL FOR TESTING.
  "#AU Risk_Level Harmless
  "#AU Duration Short

  PRIVATE SECTION.

    METHODS BUILDS_LOGIN FOR TESTING.
    METHODS MASKS_SECRETS FOR TESTING.
    METHODS READS_LOGIN FOR TESTING RAISING LCX_VIZITE.
    METHODS READS_ERROR FOR TESTING RAISING LCX_VIZITE.
    METHODS READS_ITEMS FOR TESTING RAISING LCX_VIZITE.
    METHODS READS_TYPED_ITEMS FOR TESTING RAISING LCX_VIZITE.
    METHODS READS_FLAT_ARRAY FOR TESTING RAISING LCX_VIZITE.
    METHODS SKIPS_NIL_ITEMS FOR TESTING RAISING LCX_VIZITE.
    METHODS SPLITS_FULL_NAME FOR TESTING.
    METHODS READS_FAULT FOR TESTING.
    METHODS REJECTS_TEXT FOR TESTING.

    METHODS FIELDS
      RETURNING
        VALUE(RT_FIELDS) TYPE LIF_VIZITE=>TY_FIELDS .

ENDCLASS.

CLASS LTC_SOAP IMPLEMENTATION.

  METHOD FIELDS.

    DATA: LS_FIELD TYPE LIF_VIZITE=>TY_FIELD.

    LS_FIELD-NAME = 'kullaniciAdi'.
    LS_FIELD-VALUE = '11111111110'.
    APPEND LS_FIELD TO RT_FIELDS.

    LS_FIELD-NAME = 'isyeriKodu'.
    LS_FIELD-VALUE = '1234'.
    APPEND LS_FIELD TO RT_FIELDS.

    LS_FIELD-NAME = 'isyeriSifresi'.
    LS_FIELD-VALUE = 'p<&>'.
    APPEND LS_FIELD TO RT_FIELDS.

  ENDMETHOD.

  METHOD BUILDS_LOGIN.

    DATA: LT_FIELDS TYPE LIF_VIZITE=>TY_FIELDS.

    DATA: LV_XML TYPE STRING,
          LV_EXP TYPE STRING.

    LT_FIELDS = FIELDS( ).
    LV_XML = LCL_VIZITE_SOAP=>BUILD( IV_METHOD = 'wsLogin'
                                     IT_FIELDS = LT_FIELDS ).

    CONCATENATE '<soapenv:Envelope xmlns:soapenv='
                '"http://schemas.xmlsoap.org/soap/envelope/"'
                ' xmlns:ser="http://service.com">'
                '<soapenv:Header/><soapenv:Body><ser:wsLogin>'
                '<kullaniciAdi>11111111110</kullaniciAdi>'
                '<isyeriKodu>1234</isyeriKodu>'
                '<isyeriSifresi>p&lt;&amp;&gt;</isyeriSifresi>'
                '</ser:wsLogin></soapenv:Body></soapenv:Envelope>'
                INTO LV_EXP.

    CL_AUNIT_ASSERT=>ASSERT_EQUALS( ACT = LV_XML
                                    EXP = LV_EXP ).

  ENDMETHOD.

  METHOD MASKS_SECRETS.

    DATA: LT_FIELDS TYPE LIF_VIZITE=>TY_FIELDS.

    DATA: LS_FIELD TYPE LIF_VIZITE=>TY_FIELD.

    DATA: LV_XML TYPE STRING.

    LT_FIELDS = FIELDS( ).

    LS_FIELD-NAME = 'wsToken'.
    LS_FIELD-VALUE = 'T-1'.
    APPEND LS_FIELD TO LT_FIELDS.

    LS_FIELD-NAME = 'tckNo'.
    LS_FIELD-VALUE = '10000000146'.
    APPEND LS_FIELD TO LT_FIELDS.

    LV_XML = LCL_VIZITE_SOAP=>BUILD( IV_METHOD = 'raporOnay'
                                     IT_FIELDS = LT_FIELDS ).
    LV_XML = LCL_VIZITE_SOAP=>MASK( LV_XML ).

    CL_AUNIT_ASSERT=>ASSERT_CHAR_CP(
      ACT = LV_XML
      EXP = '*<isyeriSifresi>#*#*#*</isyeriSifresi>*' ).
    CL_AUNIT_ASSERT=>ASSERT_CHAR_CP(
      ACT = LV_XML
      EXP = '*<wsToken>#*#*#*</wsToken>*' ).
    CL_AUNIT_ASSERT=>ASSERT_CHAR_CP(
      ACT = LV_XML
      EXP = '*<tckNo>100#*#*#*#*#*#*46</tckNo>*' ).

    IF LV_XML CS '10000000146' OR LV_XML CS 'T-1'
       OR LV_XML CS '11111111110'.

      CL_AUNIT_ASSERT=>FAIL( MSG = 'secret visible' ).

    ENDIF.

  ENDMETHOD.

  METHOD READS_LOGIN.

    DATA: LS_ANSWER TYPE LIF_VIZITE=>TY_ANSWER.

    DATA: LV_XML   TYPE STRING,
          LV_TOKEN TYPE STRING.

    LV_XML = LTH_VIZITE=>LOGIN_OK( ).

    CALL METHOD LCL_VIZITE_SOAP=>PARSE
      EXPORTING
        IV_XML    = LV_XML
      IMPORTING
        ES_ANSWER = LS_ANSWER
        EV_TOKEN  = LV_TOKEN.

    CL_AUNIT_ASSERT=>ASSERT_EQUALS( ACT = LS_ANSWER-CODE
                                    EXP = `0` ).
    CL_AUNIT_ASSERT=>ASSERT_EQUALS( ACT = LV_TOKEN
                                    EXP = `T-1` ).

  ENDMETHOD.

  METHOD READS_ERROR.

    DATA: LS_ANSWER TYPE LIF_VIZITE=>TY_ANSWER.

    DATA: LV_XML TYPE STRING.

    LV_XML = LTH_VIZITE=>ANSWER( IV_METHOD  = 'wsLogin'
                                 IV_CODE    = '105'
                                 IV_MESSAGE = 'Şifre hatalı' ).

    CALL METHOD LCL_VIZITE_SOAP=>PARSE
      EXPORTING
        IV_XML    = LV_XML
      IMPORTING
        ES_ANSWER = LS_ANSWER.

    CL_AUNIT_ASSERT=>ASSERT_EQUALS( ACT = LS_ANSWER-CODE
                                    EXP = `105` ).
    CL_AUNIT_ASSERT=>ASSERT_EQUALS( ACT = LS_ANSWER-MESSAGE
                                    EXP = `Şifre hatalı` ).

  ENDMETHOD.

  METHOD READS_ITEMS.

    DATA: LT_ROWS    TYPE LIF_VIZITE=>TY_ROWS,
          LT_REPORTS TYPE LIF_VIZITE=>TY_REPORTS.

    DATA: LS_REPORT TYPE LIF_VIZITE=>TY_REPORT.

    DATA: LV_XML   TYPE STRING,
          LV_LINES TYPE I.

    LV_XML = LTH_VIZITE=>TWO_REPORTS(
               IV_METHOD = 'raporAramaTarihile' ).

    CALL METHOD LCL_VIZITE_SOAP=>PARSE
      EXPORTING
        IV_XML  = LV_XML
      IMPORTING
        ET_ROWS = LT_ROWS.

    LV_LINES = LINES( LT_ROWS ).
    CL_AUNIT_ASSERT=>ASSERT_EQUALS( ACT = LV_LINES
                                    EXP = 2 ).

    LT_REPORTS = LCL_VIZITE_CLIENT=>TO_REPORTS( LT_ROWS ).

    READ TABLE LT_REPORTS
         INTO LS_REPORT
         INDEX 1.

    CL_AUNIT_ASSERT=>ASSERT_EQUALS( ACT = LS_REPORT-TCKN
                                    EXP = `10000000146` ).
    CL_AUNIT_ASSERT=>ASSERT_EQUALS( ACT = LS_REPORT-AYK_END
                                    EXP = '20261105' ).
    CL_AUNIT_ASSERT=>ASSERT_INITIAL( LS_REPORT-YAT_BEGIN ).
    CL_AUNIT_ASSERT=>ASSERT_EQUALS( ACT = LS_REPORT-VAKA_TEXT
                                    EXP = `HASTALIK` ).

    CLEAR LS_REPORT.

    READ TABLE LT_REPORTS
         INTO LS_REPORT
         INDEX 2.

    CL_AUNIT_ASSERT=>ASSERT_EQUALS( ACT = LS_REPORT-POL_DATE
                                    EXP = '20261110' ).
    CL_AUNIT_ASSERT=>ASSERT_EQUALS( ACT = LS_REPORT-YAT_END
                                    EXP = '20261114' ).
    CL_AUNIT_ASSERT=>ASSERT_EQUALS( ACT = LS_REPORT-MEDULA_ID
                                    EXP = `900000000000000002` ).

  ENDMETHOD.

  METHOD READS_TYPED_ITEMS.

    DATA: LT_ROWS TYPE LIF_VIZITE=>TY_ROWS.

    DATA: LV_XML   TYPE STRING,
          LV_LINES TYPE I.

    " dizi ogesi tip adiyla ve onekle gelirse de okunur
    LV_XML = LTH_VIZITE=>TWO_REPORTS(
               IV_METHOD = 'raporAramaTarihile'
               IV_ITEM   = 'RaporAramaTarihleBean'
               IV_PREFIX = 'ns2:' ).

    REPLACE ALL OCCURRENCES OF '<ns2:RaporAramaTarihleBean>'
            IN LV_XML
            WITH '<ns2:RaporAramaTarihleBean xmlns:ns2="urn:b">'.

    CALL METHOD LCL_VIZITE_SOAP=>PARSE
      EXPORTING
        IV_XML  = LV_XML
      IMPORTING
        ET_ROWS = LT_ROWS.

    LV_LINES = LINES( LT_ROWS ).
    CL_AUNIT_ASSERT=>ASSERT_EQUALS( ACT = LV_LINES
                                    EXP = 2 ).

  ENDMETHOD.

  METHOD READS_FLAT_ARRAY.

    DATA: LT_ROWS TYPE LIF_VIZITE=>TY_ROWS.

    DATA: LV_XML   TYPE STRING,
          LV_LINES TYPE I.

    " item sarmalayicisi olmadan tekrar eden dizi ogesi
    CONCATENATE '<raporAramaTarihileBeanArray>'
                '<TCKIMLIKNO>10000000146</TCKIMLIKNO>'
                '<VAKA>3</VAKA></raporAramaTarihileBeanArray>'
                '<raporAramaTarihileBeanArray>'
                '<TCKIMLIKNO>22222222220</TCKIMLIKNO>'
                '<VAKA>1</VAKA></raporAramaTarihileBeanArray>'
                '<sonucKod>0</sonucKod>'
                INTO LV_XML.
    LV_XML = LTH_VIZITE=>ENVELOPE( IV_METHOD = 'raporAramaTarihile'
                                   IV_INNER  = LV_XML ).

    CALL METHOD LCL_VIZITE_SOAP=>PARSE
      EXPORTING
        IV_XML  = LV_XML
      IMPORTING
        ET_ROWS = LT_ROWS.

    LV_LINES = LINES( LT_ROWS ).
    CL_AUNIT_ASSERT=>ASSERT_EQUALS( ACT = LV_LINES
                                    EXP = 2 ).

  ENDMETHOD.

  METHOD SKIPS_NIL_ITEMS.

    DATA: LT_ROWS TYPE LIF_VIZITE=>TY_ROWS.

    DATA: LV_XML   TYPE STRING,
          LV_LINES TYPE I.

    " WSDL: dizi ogeleri nillable; bos oge satir sayilmaz
    CONCATENATE '<raporAramaTarihileBeanArray>'
                '<RaporAramaTarihileBean xsi:nil="true"/>'
                '<RaporAramaTarihileBean>'
                '<TCKIMLIKNO>10000000146</TCKIMLIKNO>'
                '<VAKA>3</VAKA></RaporAramaTarihileBean>'
                '</raporAramaTarihileBeanArray>'
                '<tarihSorguBean><TarihSorguBean xsi:nil="true"/>'
                '</tarihSorguBean>'
                '<sonucKod>0</sonucKod>'
                INTO LV_XML.
    LV_XML = LTH_VIZITE=>ENVELOPE( IV_METHOD = 'raporAramaTarihile'
                                   IV_INNER  = LV_XML ).

    CALL METHOD LCL_VIZITE_SOAP=>PARSE
      EXPORTING
        IV_XML  = LV_XML
      IMPORTING
        ET_ROWS = LT_ROWS.

    LV_LINES = LINES( LT_ROWS ).
    CL_AUNIT_ASSERT=>ASSERT_EQUALS( ACT = LV_LINES
                                    EXP = 1 ).

  ENDMETHOD.

  METHOD SPLITS_FULL_NAME.

    DATA: LT_ROWS    TYPE LIF_VIZITE=>TY_ROWS,
          LT_FIELDS  TYPE LIF_VIZITE=>TY_FIELDS,
          LT_REPORTS TYPE LIF_VIZITE=>TY_REPORTS.

    DATA: LS_FIELD  TYPE LIF_VIZITE=>TY_FIELD,
          LS_REPORT TYPE LIF_VIZITE=>TY_REPORT.

    LS_FIELD-NAME = 'SIGORTALIADSOYAD'.
    LS_FIELD-VALUE = 'AYSE NUR DENEME'.
    APPEND LS_FIELD TO LT_FIELDS.
    APPEND LT_FIELDS TO LT_ROWS.

    " tek kelime: soyad bos kalir, ad bozulmaz
    CLEAR LT_FIELDS.
    LS_FIELD-VALUE = 'TEK'.
    APPEND LS_FIELD TO LT_FIELDS.
    APPEND LT_FIELDS TO LT_ROWS.

    " ad hic yok
    CLEAR LT_FIELDS.
    LS_FIELD-NAME = 'VAKA'.
    LS_FIELD-VALUE = '3'.
    APPEND LS_FIELD TO LT_FIELDS.
    APPEND LT_FIELDS TO LT_ROWS.

    LT_REPORTS = LCL_VIZITE_CLIENT=>TO_REPORTS( LT_ROWS ).

    READ TABLE LT_REPORTS
         INTO LS_REPORT
         INDEX 1.

    CL_AUNIT_ASSERT=>ASSERT_EQUALS( ACT = LS_REPORT-AD
                                    EXP = `AYSE NUR` ).
    CL_AUNIT_ASSERT=>ASSERT_EQUALS( ACT = LS_REPORT-SOYAD
                                    EXP = `DENEME` ).

    CLEAR LS_REPORT.

    READ TABLE LT_REPORTS
         INTO LS_REPORT
         INDEX 2.

    CL_AUNIT_ASSERT=>ASSERT_EQUALS( ACT = LS_REPORT-AD
                                    EXP = `TEK` ).
    CL_AUNIT_ASSERT=>ASSERT_INITIAL( LS_REPORT-SOYAD ).

    CLEAR LS_REPORT.

    READ TABLE LT_REPORTS
         INTO LS_REPORT
         INDEX 3.

    CL_AUNIT_ASSERT=>ASSERT_INITIAL( LS_REPORT-AD ).
    CL_AUNIT_ASSERT=>ASSERT_INITIAL( LS_REPORT-SOYAD ).

  ENDMETHOD.

  METHOD READS_FAULT.

    DATA: LO_ERROR TYPE REF TO LCX_VIZITE.

    DATA: LV_XML TYPE STRING.

    CONCATENATE '<soapenv:Envelope xmlns:soapenv='
                '"http://schemas.xmlsoap.org/soap/envelope/">'
                '<soapenv:Body><soapenv:Fault>'
                '<faultcode>soapenv:Server</faultcode>'
                '<faultstring>NullPointerException</faultstring>'
                '</soapenv:Fault></soapenv:Body></soapenv:Envelope>'
                INTO LV_XML.

    TRY.

        LCL_VIZITE_SOAP=>PARSE( IV_XML = LV_XML ).
        CL_AUNIT_ASSERT=>FAIL( MSG = 'no error' ).

      CATCH LCX_VIZITE INTO LO_ERROR.

        CL_AUNIT_ASSERT=>ASSERT_EQUALS(
          ACT = LO_ERROR->CODE
          EXP = LIF_VIZITE=>CODE-BAD_REPLY ).
        CL_AUNIT_ASSERT=>ASSERT_CHAR_CP(
          ACT = LO_ERROR->TEXT
          EXP = '*NullPointerException*' ).

    ENDTRY.

  ENDMETHOD.

  METHOD REJECTS_TEXT.

    DATA: LO_ERROR TYPE REF TO LCX_VIZITE.

    TRY.

        LCL_VIZITE_SOAP=>PARSE( IV_XML = `Service Unavailable` ).
        CL_AUNIT_ASSERT=>FAIL( MSG = 'no error' ).

      CATCH LCX_VIZITE INTO LO_ERROR.

        CL_AUNIT_ASSERT=>ASSERT_EQUALS(
          ACT = LO_ERROR->CODE
          EXP = LIF_VIZITE=>CODE-BAD_REPLY ).

    ENDTRY.

  ENDMETHOD.

ENDCLASS.

CLASS LTC_CLIENT DEFINITION FINAL FOR TESTING.
  "#AU Risk_Level Harmless
  "#AU Duration Short

  PRIVATE SECTION.

    DATA: MO_DOUBLE TYPE REF TO LTD_VIZITE_BACKEND,
          MO_CUT    TYPE REF TO LCL_VIZITE_CLIENT.

    METHODS SETUP.
    METHODS ONE_LOGIN_TWO_CALLS FOR TESTING RAISING LCX_VIZITE.
    METHODS FILTER_MISS_AND_LIMIT FOR TESTING RAISING LCX_VIZITE.
    METHODS INVALID_SEARCH_INPUT FOR TESTING.
    METHODS QUOTA_ERRORS_NO_RETRY FOR TESTING.
    METHODS EXPIRED_TOKEN_ONCE FOR TESTING RAISING LCX_VIZITE.
    METHODS EXPIRED_TOKEN_TWICE FOR TESTING.
    METHODS WRONG_PASSWORD FOR TESTING.
    METHODS NOT_FOUND_IS_EMPTY FOR TESTING RAISING LCX_VIZITE.
    METHODS OTHER_CODE_RAISES FOR TESTING.
    METHODS NO_AUTHORITY FOR TESTING.
    METHODS BROKEN_KEY FOR TESTING.
    METHODS CONFIRM_BODY FOR TESTING RAISING LCX_VIZITE.
    METHODS CANCEL_BODY FOR TESTING RAISING LCX_VIZITE.
    METHODS SCREEN_PASSWORD FOR TESTING RAISING LCX_VIZITE.
    METHODS HTTP_ERROR FOR TESTING.
    METHODS OTHER_HOST_GETS_NOTHING FOR TESTING.
    METHODS PREVIEW_HIDES FOR TESTING.

    METHODS REPLY
      IMPORTING
        !IV_XML TYPE STRING .
    METHODS BODY
      IMPORTING
        !IV_INDEX      TYPE I
      RETURNING
        VALUE(RV_BODY) TYPE STRING .

ENDCLASS.

CLASS LTC_CLIENT IMPLEMENTATION.

  METHOD SETUP.

    CREATE OBJECT MO_DOUBLE.

    CREATE OBJECT MO_CUT
      EXPORTING
        IO_BACKEND         = MO_DOUBLE
        IV_DESTINATION     = 'ZCHE_VIZITE'
        IV_KEY_DESTINATION = 'ZCHE_VIZITE_KEY'.

  ENDMETHOD.

  METHOD REPLY.

    APPEND IV_XML TO MO_DOUBLE->MT_REPLIES.

  ENDMETHOD.

  METHOD BODY.

    READ TABLE MO_DOUBLE->MT_BODIES
         INTO RV_BODY
         INDEX IV_INDEX.

  ENDMETHOD.

  METHOD ONE_LOGIN_TWO_CALLS.

    DATA: LT_REPORTS TYPE LIF_VIZITE=>TY_REPORTS.

    DATA: LS_REPORT TYPE LIF_VIZITE=>TY_REPORT.

    DATA: LV_XML    TYPE STRING,
          LV_LINES  TYPE I,
          LV_BODY   TYPE STRING,
          LV_ACTION TYPE STRING.

    LV_XML = LTH_VIZITE=>LOGIN_OK( ).
    REPLY( LV_XML ).
    LV_XML = LTH_VIZITE=>TWO_REPORTS(
               IV_METHOD = 'raporAramaTarihile' ).
    REPLY( LV_XML ).
    REPLACE '22222222220' IN LV_XML WITH '10000005646'.
    REPLY( LV_XML ).

    LT_REPORTS = MO_CUT->SEARCH_BY_DATE( '20261201' ).
    CL_AUNIT_ASSERT=>ASSERT_EQUALS( ACT = LINES( LT_REPORTS )
                                    EXP = 2 ).

    LT_REPORTS = MO_CUT->SEARCH_BY_DATE(
                   IV_DATE = '20261201'
                   IV_TCKN = '10000000146' ).

    LV_LINES = LINES( LT_REPORTS ).
    CL_AUNIT_ASSERT=>ASSERT_EQUALS( ACT = LV_LINES
                                    EXP = 1 ).

    CLEAR LS_REPORT.

    READ TABLE LT_REPORTS
         INTO LS_REPORT
         INDEX 1.

    CL_AUNIT_ASSERT=>ASSERT_EQUALS( ACT = LS_REPORT-TCKN
                                    EXP = `10000000146` ).
    CL_AUNIT_ASSERT=>ASSERT_EQUALS( ACT = LS_REPORT-MEDULA_ID
                                    EXP = `900000000000000001` ).
    CL_AUNIT_ASSERT=>ASSERT_EQUALS( ACT = MO_CUT->MV_LOGINS
                                    EXP = 1 ).

    LV_BODY = BODY( 1 ).
    CL_AUNIT_ASSERT=>ASSERT_CHAR_CP(
      ACT = LV_BODY
      EXP = '*<isyeriSifresi>gizli</isyeriSifresi>*' ).

    LV_BODY = BODY( 2 ).
    CL_AUNIT_ASSERT=>ASSERT_CHAR_CP(
      ACT = LV_BODY
      EXP = '*<wsToken>T-1</wsToken><tarih>01.12.2026</tarih>*' ).

    LV_BODY = BODY( 3 ).
    READ TABLE MO_DOUBLE->MT_ACTIONS
         INTO LV_ACTION
         INDEX 3.

    CL_AUNIT_ASSERT=>ASSERT_EQUALS( ACT = LV_ACTION
                                    EXP = `raporAramaTarihile` ).
    CL_AUNIT_ASSERT=>ASSERT_CHAR_CP(
      ACT = LV_BODY
      EXP = '*<wsToken>T-1</wsToken><tarih>01.12.2026</tarih>*' ).
    CL_AUNIT_ASSERT=>ASSERT_EQUALS(
      ACT = LINES( MO_DOUBLE->MT_ACTIONS )
      EXP = 3 ).

    IF LV_BODY CS 'tckNo' OR LV_BODY CS '10000000146'.

      CL_AUNIT_ASSERT=>FAIL( MSG = 'local ID sent to SGK' ).

    ENDIF.

    IF LV_BODY CS 'gizli'.

      CL_AUNIT_ASSERT=>FAIL( MSG = 'password sent twice' ).

    ENDIF.

  ENDMETHOD.

  METHOD FILTER_MISS_AND_LIMIT.

    DATA: LT_REPORTS TYPE LIF_VIZITE=>TY_REPORTS.

    DATA: LV_XML   TYPE STRING,
          LV_INNER TYPE STRING,
          LV_ROWS  TYPE STRING,
          LV_ROW   TYPE STRING.

    LV_XML = LTH_VIZITE=>LOGIN_OK( ).
    REPLY( LV_XML ).

    CONCATENATE '<RaporAramaTarihileBean>'
                '<TCKIMLIKNO>10000005646</TCKIMLIKNO>'
                '<MEDULARAPORID>900000000000000002</MEDULARAPORID>'
                '</RaporAramaTarihileBean>' INTO LV_ROW.

    DO 99 TIMES.

      CONCATENATE LV_ROWS LV_ROW INTO LV_ROWS.

    ENDDO.

    CONCATENATE '<raporAramaTarihileBeanArray>' LV_ROWS LV_ROW
                '</raporAramaTarihileBeanArray>'
                '<sonucKod>0</sonucKod>' INTO LV_INNER.
    LV_XML = LTH_VIZITE=>ENVELOPE( IV_METHOD = 'raporAramaTarihile'
                                   IV_INNER  = LV_INNER ).
    REPLY( LV_XML ).

    CONCATENATE '<raporAramaTarihileBeanArray>' LV_ROWS
                '</raporAramaTarihileBeanArray>'
                '<sonucKod>0</sonucKod>' INTO LV_INNER.
    LV_XML = LTH_VIZITE=>ENVELOPE( IV_METHOD = 'raporAramaTarihile'
                                   IV_INNER  = LV_INNER ).
    REPLY( LV_XML ).

    LT_REPORTS = MO_CUT->SEARCH_BY_DATE( IV_DATE = '20261201'
                                         IV_TCKN = '10000000146' ).

    CL_AUNIT_ASSERT=>ASSERT_INITIAL( LT_REPORTS ).
    CL_AUNIT_ASSERT=>ASSERT_EQUALS( ACT = MO_CUT->MV_LIMIT_HIT
                                    EXP = ABAP_TRUE ).
    CL_AUNIT_ASSERT=>ASSERT_EQUALS(
      ACT = LINES( MO_DOUBLE->MT_ACTIONS )
      EXP = 2 ).

    LT_REPORTS = MO_CUT->SEARCH_BY_DATE( '20261201' ).

    CL_AUNIT_ASSERT=>ASSERT_EQUALS( ACT = LINES( LT_REPORTS )
                                    EXP = 99 ).
    CL_AUNIT_ASSERT=>ASSERT_INITIAL( MO_CUT->MV_LIMIT_HIT ).
    CL_AUNIT_ASSERT=>ASSERT_EQUALS(
      ACT = LINES( MO_DOUBLE->MT_ACTIONS )
      EXP = 3 ).

  ENDMETHOD.

  METHOD INVALID_SEARCH_INPUT.

    DATA: LO_ERROR TYPE REF TO LCX_VIZITE.

    DATA: LV_DATE TYPE D,
          LV_TCKN TYPE STRING.

    DO 4 TIMES.

      LV_DATE = '20261201'.
      LV_TCKN = '10000000146'.

      CASE SY-INDEX.

        WHEN 1.
          CLEAR LV_DATE.
        WHEN 2.
          LV_DATE = '20260230'.
        WHEN 3.
          CLEAR LV_TCKN.
        WHEN 4.
          LV_TCKN = '10000000147'.

      ENDCASE.

      TRY.

          MO_CUT->SEARCH_BY_DATE( IV_DATE = LV_DATE
                                  IV_TCKN = LV_TCKN ).
          CL_AUNIT_ASSERT=>FAIL( MSG = 'invalid input accepted' ).

        CATCH LCX_VIZITE INTO LO_ERROR.

          CL_AUNIT_ASSERT=>ASSERT_EQUALS(
            ACT = LO_ERROR->CODE
            EXP = LIF_VIZITE=>CODE-BAD_INPUT ).

      ENDTRY.

    ENDDO.

    CL_AUNIT_ASSERT=>ASSERT_INITIAL( MO_DOUBLE->MT_ACTIONS ).
    CL_AUNIT_ASSERT=>ASSERT_INITIAL( MO_CUT->MV_LOGINS ).

  ENDMETHOD.

  METHOD QUOTA_ERRORS_NO_RETRY.

    DATA: LO_ERROR TYPE REF TO LCX_VIZITE.

    DATA: LV_XML   TYPE STRING,
          LV_CODE  TYPE STRING,
          LV_CALLS TYPE I.

    LV_XML = LTH_VIZITE=>LOGIN_OK( ).
    REPLY( LV_XML ).

    DO 2 TIMES.

      LV_CALLS = SY-INDEX + 1.
      LV_CODE = '1010'.

      IF SY-INDEX EQ 2.

        LV_CODE = '1011'.

      ENDIF.

      LV_XML = LTH_VIZITE=>ANSWER( IV_METHOD = 'raporAramaTarihile'
                                   IV_CODE   = LV_CODE ).
      REPLY( LV_XML ).

      TRY.

          MO_CUT->SEARCH_BY_DATE( IV_DATE = '20261201'
                                  IV_TCKN = '10000000146' ).
          CL_AUNIT_ASSERT=>FAIL( MSG = 'quota error swallowed' ).

        CATCH LCX_VIZITE INTO LO_ERROR.

          CL_AUNIT_ASSERT=>ASSERT_EQUALS( ACT = LO_ERROR->CODE
                                          EXP = LV_CODE ).

      ENDTRY.

      CL_AUNIT_ASSERT=>ASSERT_EQUALS(
        ACT = LINES( MO_DOUBLE->MT_ACTIONS )
        EXP = LV_CALLS ).

    ENDDO.

  ENDMETHOD.

  METHOD EXPIRED_TOKEN_ONCE.

    DATA: LT_REPORTS TYPE LIF_VIZITE=>TY_REPORTS.

    DATA: LV_XML   TYPE STRING,
          LV_LINES TYPE I.

    LV_XML = LTH_VIZITE=>LOGIN_OK( ).
    REPLY( LV_XML ).
    LV_XML = LTH_VIZITE=>ANSWER( IV_METHOD = 'raporAramaTarihile'
                                 IV_CODE   = '106' ).
    REPLY( LV_XML ).
    LV_XML = LTH_VIZITE=>LOGIN_OK( ).
    REPLY( LV_XML ).
    LV_XML = LTH_VIZITE=>TWO_REPORTS(
               IV_METHOD = 'raporAramaTarihile' ).
    REPLY( LV_XML ).

    LT_REPORTS = MO_CUT->SEARCH_BY_DATE( '20261201' ).

    LV_LINES = LINES( LT_REPORTS ).
    CL_AUNIT_ASSERT=>ASSERT_EQUALS( ACT = LV_LINES
                                    EXP = 2 ).
    CL_AUNIT_ASSERT=>ASSERT_EQUALS( ACT = MO_CUT->MV_LOGINS
                                    EXP = 2 ).

  ENDMETHOD.

  METHOD EXPIRED_TOKEN_TWICE.

    DATA: LO_ERROR TYPE REF TO LCX_VIZITE.

    DATA: LV_XML   TYPE STRING,
          LV_CALLS TYPE I.

    LV_XML = LTH_VIZITE=>LOGIN_OK( ).
    REPLY( LV_XML ).
    LV_XML = LTH_VIZITE=>ANSWER( IV_METHOD = 'raporAramaTarihile'
                                 IV_CODE   = '106' ).
    REPLY( LV_XML ).
    LV_XML = LTH_VIZITE=>LOGIN_OK( ).
    REPLY( LV_XML ).
    LV_XML = LTH_VIZITE=>ANSWER( IV_METHOD = 'raporAramaTarihile'
                                 IV_CODE   = '106' ).
    REPLY( LV_XML ).
    LV_XML = LTH_VIZITE=>LOGIN_OK( ).
    REPLY( LV_XML ).

    TRY.

        MO_CUT->SEARCH_BY_DATE( '20261201' ).
        CL_AUNIT_ASSERT=>FAIL( MSG = 'no error' ).

      CATCH LCX_VIZITE INTO LO_ERROR.

        CL_AUNIT_ASSERT=>ASSERT_EQUALS( ACT = LO_ERROR->CODE
                                        EXP = `106` ).

    ENDTRY.

    LV_CALLS = LINES( MO_DOUBLE->MT_ACTIONS ).
    CL_AUNIT_ASSERT=>ASSERT_EQUALS( ACT = LV_CALLS
                                    EXP = 4 ).

  ENDMETHOD.

  METHOD WRONG_PASSWORD.

    DATA: LO_ERROR TYPE REF TO LCX_VIZITE.

    DATA: LV_XML   TYPE STRING,
          LV_CALLS TYPE I.

    LV_XML = LTH_VIZITE=>ANSWER( IV_METHOD = 'wsLogin'
                                 IV_CODE   = '105' ).
    REPLY( LV_XML ).
    REPLY( LV_XML ).

    TRY.

        MO_CUT->SEARCH_BY_DATE( '20261201' ).
        CL_AUNIT_ASSERT=>FAIL( MSG = 'no error' ).

      CATCH LCX_VIZITE INTO LO_ERROR.

        CL_AUNIT_ASSERT=>ASSERT_EQUALS( ACT = LO_ERROR->CODE
                                        EXP = `105` ).

        IF LO_ERROR->TEXT CS 'gizli'.

          CL_AUNIT_ASSERT=>FAIL( MSG = 'password in text' ).

        ENDIF.

    ENDTRY.

    " ikinci deneme SGK'ya hic gitmez
    TRY.

        MO_CUT->SEARCH_BY_DATE( IV_DATE = '20261201'
                            IV_TCKN = '10000000146' ).
        CL_AUNIT_ASSERT=>FAIL( MSG = 'no error' ).

      CATCH LCX_VIZITE INTO LO_ERROR.

        CL_AUNIT_ASSERT=>ASSERT_EQUALS( ACT = LO_ERROR->CODE
                                        EXP = `105` ).

    ENDTRY.

    LV_CALLS = LINES( MO_DOUBLE->MT_ACTIONS ).
    CL_AUNIT_ASSERT=>ASSERT_EQUALS( ACT = LV_CALLS
                                    EXP = 1 ).

  ENDMETHOD.

  METHOD NOT_FOUND_IS_EMPTY.

    DATA: LT_REPORTS TYPE LIF_VIZITE=>TY_REPORTS.

    DATA: LV_XML TYPE STRING.

    LV_XML = LTH_VIZITE=>LOGIN_OK( ).
    REPLY( LV_XML ).
    LV_XML = LTH_VIZITE=>ANSWER( IV_METHOD = 'raporAramaTarihile'
                                 IV_CODE   = '503' ).
    REPLY( LV_XML ).

    LT_REPORTS = MO_CUT->SEARCH_BY_DATE( IV_DATE = '20261201'
                                         IV_TCKN = '10000000146' ).

    CL_AUNIT_ASSERT=>ASSERT_INITIAL( LT_REPORTS ).

  ENDMETHOD.

  METHOD OTHER_CODE_RAISES.

    DATA: LO_ERROR TYPE REF TO LCX_VIZITE.

    DATA: LV_XML TYPE STRING.

    LV_XML = LTH_VIZITE=>LOGIN_OK( ).
    REPLY( LV_XML ).
    LV_XML = LTH_VIZITE=>ANSWER( IV_METHOD  = 'raporAramaTarihile'
                                 IV_CODE    = '303'
                                 IV_MESSAGE = 'Tarih hatalı' ).
    REPLY( LV_XML ).

    TRY.

        MO_CUT->SEARCH_BY_DATE( IV_DATE = '20261201'
                            IV_TCKN = '10000000146' ).
        CL_AUNIT_ASSERT=>FAIL( MSG = 'no error' ).

      CATCH LCX_VIZITE INTO LO_ERROR.

        CL_AUNIT_ASSERT=>ASSERT_EQUALS( ACT = LO_ERROR->CODE
                                        EXP = `303` ).
        CL_AUNIT_ASSERT=>ASSERT_CHAR_CP( ACT = LO_ERROR->TEXT
                                         EXP = '*303*Tarih hatalı*' ).

    ENDTRY.

  ENDMETHOD.

  METHOD NO_AUTHORITY.

    DATA: LO_ERROR TYPE REF TO LCX_VIZITE.

    DATA: LV_CALLS TYPE I.

    APPEND `ZCHE_VIZITE_KEY` TO MO_DOUBLE->MT_DENIED.

    TRY.

        MO_CUT->SEARCH_BY_DATE( '20261201' ).
        CL_AUNIT_ASSERT=>FAIL( MSG = 'no error' ).

      CATCH LCX_VIZITE INTO LO_ERROR.

        CL_AUNIT_ASSERT=>ASSERT_EQUALS(
          ACT = LO_ERROR->CODE
          EXP = LIF_VIZITE=>CODE-NO_AUTH ).

    ENDTRY.

    LV_CALLS = LINES( MO_DOUBLE->MT_ACTIONS ).
    CL_AUNIT_ASSERT=>ASSERT_EQUALS( ACT = LV_CALLS
                                    EXP = 0 ).

  ENDMETHOD.

  METHOD BROKEN_KEY.

    DATA: LO_ERROR TYPE REF TO LCX_VIZITE.

    MO_DOUBLE->MV_PREFIX = `/11111111110`.

    TRY.

        MO_CUT->SEARCH_BY_DATE( '20261201' ).
        CL_AUNIT_ASSERT=>FAIL( MSG = 'no error' ).

      CATCH LCX_VIZITE INTO LO_ERROR.

        CL_AUNIT_ASSERT=>ASSERT_EQUALS(
          ACT = LO_ERROR->CODE
          EXP = LIF_VIZITE=>CODE-NO_KEY ).

    ENDTRY.

  ENDMETHOD.

  METHOD CONFIRM_BODY.

    DATA: LS_NOTICE TYPE LIF_VIZITE=>TY_NOTICE,
          LS_ANSWER TYPE LIF_VIZITE=>TY_ANSWER.

    DATA: LV_XML  TYPE STRING,
          LV_BODY TYPE STRING,
          LV_EXP  TYPE STRING.

    LV_XML = LTH_VIZITE=>LOGIN_OK( ).
    REPLY( LV_XML ).
    LV_XML = LTH_VIZITE=>ANSWER( IV_METHOD  = 'raporOnay'
                                 IV_CODE    = '0'
                                 IV_MESSAGE = 'Başarılı' ).
    REPLY( LV_XML ).

    LS_NOTICE-TCKN = '10000000146'.
    LS_NOTICE-VAKA = '3'.
    LS_NOTICE-MEDULA_ID = '900000000000000001'.
    LS_NOTICE-NITELIK = '0'.
    LS_NOTICE-DATE = '20261105'.

    LS_ANSWER = MO_CUT->CONFIRM( LS_NOTICE ).

    CL_AUNIT_ASSERT=>ASSERT_EQUALS( ACT = LS_ANSWER-CODE
                                    EXP = `0` ).

    CONCATENATE '*<ser:raporOnay>'
                '<kullaniciAdi>11111111110</kullaniciAdi>'
                '<isyeriKodu>1234</isyeriKodu>'
                '<wsToken>T-1</wsToken>'
                '<tckNo>10000000146</tckNo><vaka>3</vaka>'
                '<medulaRaporId>900000000000000001</medulaRaporId>'
                '<nitelikDurumu>0</nitelikDurumu>'
                '<tarih>05.11.2026</tarih></ser:raporOnay>*'
                INTO LV_EXP.

    LV_BODY = BODY( 2 ).
    CL_AUNIT_ASSERT=>ASSERT_CHAR_CP( ACT = LV_BODY
                                     EXP = LV_EXP ).

  ENDMETHOD.

  METHOD CANCEL_BODY.

    DATA: LS_ANSWER TYPE LIF_VIZITE=>TY_ANSWER.

    DATA: LV_XML  TYPE STRING,
          LV_BODY TYPE STRING.

    LV_XML = LTH_VIZITE=>LOGIN_OK( ).
    REPLY( LV_XML ).
    LV_XML = LTH_VIZITE=>ANSWER( IV_METHOD  = 'onaylIptal'
                                 IV_CODE    = '905'
                                 IV_MESSAGE = 'Ödeme yapılmış' ).
    REPLY( LV_XML ).

    LS_ANSWER = MO_CUT->CANCEL( IV_MEDULA_ID   = '900000000000000001'
                                IV_BILDIRIM_ID = '77' ).

    CL_AUNIT_ASSERT=>ASSERT_EQUALS( ACT = LS_ANSWER-CODE
                                    EXP = LIF_VIZITE=>CODE-PAID ).

    LV_BODY = BODY( 2 ).
    CL_AUNIT_ASSERT=>ASSERT_CHAR_CP(
      ACT = LV_BODY
      EXP = '*</medulaRaporId><bildirimId>77</bildirimId>*' ).

  ENDMETHOD.

  METHOD SCREEN_PASSWORD.

    DATA: LS_SCREEN TYPE LIF_VIZITE=>TY_CREDENTIALS.

    DATA: LV_XML  TYPE STRING,
          LV_BODY TYPE STRING.

    LS_SCREEN-PASSWORD = 'ekran'.

    CREATE OBJECT MO_CUT
      EXPORTING
        IO_BACKEND         = MO_DOUBLE
        IV_DESTINATION     = 'ZCHE_VIZITE'
        IV_KEY_DESTINATION = 'ZCHE_VIZITE_KEY'
        IS_SCREEN          = LS_SCREEN.

    LV_XML = LTH_VIZITE=>LOGIN_OK( ).
    REPLY( LV_XML ).
    LV_XML = LTH_VIZITE=>ANSWER( IV_METHOD = 'raporAramaTarihile'
                                 IV_CODE   = '503' ).
    REPLY( LV_XML ).

    MO_CUT->SEARCH_BY_DATE( IV_DATE = '20261201'
                            IV_TCKN = '10000000146' ).

    LV_BODY = BODY( 1 ).
    CL_AUNIT_ASSERT=>ASSERT_CHAR_CP(
      ACT = LV_BODY
      EXP = '*<isyeriSifresi>ekran</isyeriSifresi>*' ).
    CL_AUNIT_ASSERT=>ASSERT_CHAR_CP(
      ACT = LV_BODY
      EXP = '*<isyeriKodu>1234</isyeriKodu>*' ).

  ENDMETHOD.

  METHOD HTTP_ERROR.

    DATA: LO_ERROR TYPE REF TO LCX_VIZITE.

    MO_DOUBLE->MV_STATUS = 503.
    REPLY( `Service Unavailable` ).

    TRY.

        MO_CUT->SEARCH_BY_DATE( '20261201' ).
        CL_AUNIT_ASSERT=>FAIL( MSG = 'no error' ).

      CATCH LCX_VIZITE INTO LO_ERROR.

        CL_AUNIT_ASSERT=>ASSERT_EQUALS(
          ACT = LO_ERROR->CODE
          EXP = LIF_VIZITE=>CODE-HTTP ).

    ENDTRY.

  ENDMETHOD.

  METHOD OTHER_HOST_GETS_NOTHING.

    DATA: LO_ERROR TYPE REF TO LCX_VIZITE.

    DATA: LV_CALLS TYPE I,
          LV_XML   TYPE STRING.

    " SSL kapali: sifre hic gonderilmez
    MO_DOUBLE->MV_TLS = ABAP_FALSE.

    TRY.

        MO_CUT->TEST_LOGIN( ).
        CL_AUNIT_ASSERT=>FAIL( MSG = 'no TLS accepted' ).

      CATCH LCX_VIZITE INTO LO_ERROR.

        CL_AUNIT_ASSERT=>ASSERT_EQUALS(
          ACT = LO_ERROR->CODE
          EXP = LIF_VIZITE=>CODE-BAD_HOST ).

    ENDTRY.

    MO_DOUBLE->MV_TLS = ABAP_TRUE.

    " hedef baska sunucuya cevrilmis: sifre hic gonderilmez
    MO_DOUBLE->MV_HOST = `UYG.SGK.GOV.TR.example.com`.

    TRY.

        MO_CUT->TEST_LOGIN( ).
        CL_AUNIT_ASSERT=>FAIL( MSG = 'no error' ).

      CATCH LCX_VIZITE INTO LO_ERROR.

        CL_AUNIT_ASSERT=>ASSERT_EQUALS(
          ACT = LO_ERROR->CODE
          EXP = LIF_VIZITE=>CODE-BAD_HOST ).

    ENDTRY.

    LV_CALLS = LINES( MO_DOUBLE->MT_ACTIONS ).
    CL_AUNIT_ASSERT=>ASSERT_EQUALS( ACT = LV_CALLS
                                    EXP = 0 ).

    " buyuk harfle yazilmis dogru host kabul edilir
    MO_DOUBLE->MV_HOST = `UYG.SGK.GOV.TR`.
    LV_XML = LTH_VIZITE=>LOGIN_OK( ).
    APPEND LV_XML TO MO_DOUBLE->MT_REPLIES.

    TRY.

        MO_CUT->TEST_LOGIN( ).

      CATCH LCX_VIZITE INTO LO_ERROR.

        CL_AUNIT_ASSERT=>FAIL( MSG = 'right host refused' ).

    ENDTRY.

    CL_AUNIT_ASSERT=>ASSERT_EQUALS( ACT = MO_CUT->MV_LOGINS
                                    EXP = 1 ).

  ENDMETHOD.

  METHOD PREVIEW_HIDES.

    DATA: LS_NOTICE TYPE LIF_VIZITE=>TY_NOTICE.

    DATA: LV_XML   TYPE STRING,
          LV_CALLS TYPE I.

    LS_NOTICE-TCKN = '10000000146'.
    LS_NOTICE-VAKA = '3'.
    LS_NOTICE-MEDULA_ID = '900000000000000001'.
    LS_NOTICE-NITELIK = '0'.
    LS_NOTICE-DATE = '20261105'.

    LV_XML = MO_CUT->PREVIEW( IV_METHOD = 'raporOnay'
                              IS_NOTICE = LS_NOTICE ).

    CL_AUNIT_ASSERT=>ASSERT_CHAR_CP(
      ACT = LV_XML
      EXP = '*<tckNo>100#*#*#*#*#*#*46</tckNo>*' ).

    LV_CALLS = LINES( MO_DOUBLE->MT_ACTIONS ).
    CL_AUNIT_ASSERT=>ASSERT_EQUALS( ACT = LV_CALLS
                                    EXP = 0 ).

  ENDMETHOD.

ENDCLASS.

CLASS LTC_CONFIG DEFINITION FINAL FOR TESTING.
  "#AU Risk_Level Harmless
  "#AU Duration Short

  PRIVATE SECTION.

    METHODS SETUP_WINS_OVER_DEFAULT FOR TESTING.
    METHODS ONE_WORKPLACE FOR TESTING.
    METHODS TWO_WORKPLACES FOR TESTING.
    METHODS AREA_PATTERNS FOR TESTING.

    METHODS ADD
      IMPORTING
        !IV_NAME TYPE CSEQUENCE
        !IV_KIND TYPE CSEQUENCE DEFAULT 'P'
        !IV_LOW  TYPE CSEQUENCE
        !IV_HIGH TYPE CSEQUENCE OPTIONAL
      CHANGING
        !CT_ROWS TYPE LCL_VIZITE_CONFIG=>TY_ROWS .

ENDCLASS.

CLASS LTC_CONFIG IMPLEMENTATION.

  METHOD ADD.

    DATA: LS_ROW TYPE LCL_VIZITE_CONFIG=>TY_ROW.

    LS_ROW-NAME = IV_NAME.
    LS_ROW-KIND = IV_KIND.
    LS_ROW-NUMB = LINES( CT_ROWS ).
    LS_ROW-SIGN = 'I'.
    LS_ROW-OPTI = 'EQ'.
    LS_ROW-LOW = IV_LOW.
    LS_ROW-HIGH = IV_HIGH.
    APPEND LS_ROW TO CT_ROWS.

  ENDMETHOD.

  METHOD SETUP_WINS_OVER_DEFAULT.

    DATA: LT_ROWS TYPE LCL_VIZITE_CONFIG=>TY_ROWS.

    DATA: LV_VALUE TYPE STRING.

    ADD( EXPORTING IV_NAME = 'ZCHE_VIZITE_AWART_3'
                   IV_LOW  = '0200'
         CHANGING  CT_ROWS = LT_ROWS ).
    ADD( EXPORTING IV_NAME = 'ZCHE_VIZITE_CLOSE'
                   IV_LOW  = ''
         CHANGING  CT_ROWS = LT_ROWS ).

    LCL_VIZITE_CONFIG=>SET_ROWS( LT_ROWS ).

    LV_VALUE = LCL_VIZITE_CONFIG=>GET(
                 IV_NAME    = 'ZCHE_VIZITE_AWART_3'
                 IV_DEFAULT = '9999' ).
    CL_AUNIT_ASSERT=>ASSERT_EQUALS( ACT = LV_VALUE
                                    EXP = `0200` ).

    LV_VALUE = LCL_VIZITE_CONFIG=>SOURCE_OF( 'ZCHE_VIZITE_AWART_3' ).
    CL_AUNIT_ASSERT=>ASSERT_EQUALS(
      ACT = LV_VALUE
      EXP = LCL_VIZITE_CONFIG=>SOURCE-SETUP ).

    " bos kayit: varsayilan gecer
    LV_VALUE = LCL_VIZITE_CONFIG=>GET(
                 IV_NAME    = 'ZCHE_VIZITE_CLOSE'
                 IV_DEFAULT = 'X' ).
    CL_AUNIT_ASSERT=>ASSERT_EQUALS( ACT = LV_VALUE
                                    EXP = `X` ).

    LV_VALUE = LCL_VIZITE_CONFIG=>GET(
                 IV_NAME    = 'ZCHE_VIZITE_DEST'
                 IV_DEFAULT = 'ZCHE_VIZITE' ).
    CL_AUNIT_ASSERT=>ASSERT_EQUALS( ACT = LV_VALUE
                                    EXP = `ZCHE_VIZITE` ).

    LV_VALUE = LCL_VIZITE_CONFIG=>SOURCE_OF( 'ZCHE_VIZITE_DEST' ).
    CL_AUNIT_ASSERT=>ASSERT_EQUALS(
      ACT = LV_VALUE
      EXP = LCL_VIZITE_CONFIG=>SOURCE-DEFAULT ).

  ENDMETHOD.

  METHOD ONE_WORKPLACE.

    DATA: LT_ROWS TYPE LCL_VIZITE_CONFIG=>TY_ROWS.

    DATA: LV_DEST TYPE RFCDEST,
          LV_CODE TYPE STRING.

    ADD( EXPORTING IV_NAME = 'ZCHE_VIZITE_WP'
                   IV_KIND = 'S'
                   IV_LOW  = '1234'
                   IV_HIGH = 'ZCHE_VIZITE_KEY_1234'
         CHANGING  CT_ROWS = LT_ROWS ).

    LCL_VIZITE_CONFIG=>SET_ROWS( LT_ROWS ).

    " isyeri yazilmasa da tek isyeri secilir
    LV_DEST = LCL_VIZITE_CONFIG=>KEY_DEST( ).
    CL_AUNIT_ASSERT=>ASSERT_EQUALS( ACT = LV_DEST
                                    EXP = 'ZCHE_VIZITE_KEY_1234' ).

    " bilinmeyen isyeri: baska isyerinin sifresi kullanilmaz
    LV_DEST = LCL_VIZITE_CONFIG=>KEY_DEST( '9999' ).
    CL_AUNIT_ASSERT=>ASSERT_INITIAL( LV_DEST ).

    LV_CODE = LCL_VIZITE_CONFIG=>WORKPLACE_OF( 'ZCHE_VIZITE_KEY_1234' ).
    CL_AUNIT_ASSERT=>ASSERT_EQUALS( ACT = LV_CODE
                                    EXP = `1234` ).

    " hic isyeri yok: tek kasa hedefi
    CLEAR LT_ROWS.
    LCL_VIZITE_CONFIG=>SET_ROWS( LT_ROWS ).
    LV_DEST = LCL_VIZITE_CONFIG=>KEY_DEST( ).
    CL_AUNIT_ASSERT=>ASSERT_EQUALS( ACT = LV_DEST
                                    EXP = 'ZCHE_VIZITE_KEY' ).

  ENDMETHOD.

  METHOD TWO_WORKPLACES.

    DATA: LT_ROWS TYPE LCL_VIZITE_CONFIG=>TY_ROWS.

    DATA: LV_DEST TYPE RFCDEST.

    ADD( EXPORTING IV_NAME = 'ZCHE_VIZITE_WP'
                   IV_KIND = 'S'
                   IV_LOW  = '1234'
                   IV_HIGH = 'ZCHE_VIZITE_KEY_1234'
         CHANGING  CT_ROWS = LT_ROWS ).
    ADD( EXPORTING IV_NAME = 'ZCHE_VIZITE_WP'
                   IV_KIND = 'S'
                   IV_LOW  = '5678'
                   IV_HIGH = 'ZCHE_VIZITE_KEY_5678'
         CHANGING  CT_ROWS = LT_ROWS ).

    LCL_VIZITE_CONFIG=>SET_ROWS( LT_ROWS ).

    LV_DEST = LCL_VIZITE_CONFIG=>KEY_DEST( '5678' ).
    CL_AUNIT_ASSERT=>ASSERT_EQUALS( ACT = LV_DEST
                                    EXP = 'ZCHE_VIZITE_KEY_5678' ).

    " iki isyeri varken tahmin yok
    LV_DEST = LCL_VIZITE_CONFIG=>KEY_DEST( ).
    CL_AUNIT_ASSERT=>ASSERT_INITIAL( LV_DEST ).

  ENDMETHOD.

  METHOD AREA_PATTERNS.

    DATA: LT_ROWS  TYPE LCL_VIZITE_CONFIG=>TY_ROWS,
          LT_AREAS TYPE LCL_VIZITE_CONFIG=>TY_AREAS.

    DATA: LV_YES TYPE ABAP_BOOL.

    ADD( EXPORTING IV_NAME = 'ZCHE_VIZITE_WP_1234'
                   IV_KIND = 'S'
                   IV_LOW  = '1000*'
         CHANGING  CT_ROWS = LT_ROWS ).
    ADD( EXPORTING IV_NAME = 'ZCHE_VIZITE_WP_1234'
                   IV_KIND = 'S'
                   IV_LOW  = '20000003'
         CHANGING  CT_ROWS = LT_ROWS ).

    LCL_VIZITE_CONFIG=>SET_ROWS( LT_ROWS ).
    LT_AREAS = LCL_VIZITE_CONFIG=>AREAS( '1234' ).

    LV_YES = LCL_VIZITE_CONFIG=>AREA_MATCH( IV_WERKS = '1000'
                                            IV_BTRTL = '0007'
                                            IT_AREAS = LT_AREAS ).
    CL_AUNIT_ASSERT=>ASSERT_EQUALS( ACT = LV_YES
                                    EXP = ABAP_TRUE ).

    LV_YES = LCL_VIZITE_CONFIG=>AREA_MATCH( IV_WERKS = '2000'
                                            IV_BTRTL = '0001'
                                            IT_AREAS = LT_AREAS ).
    CL_AUNIT_ASSERT=>ASSERT_EQUALS( ACT = LV_YES
                                    EXP = ABAP_FALSE ).

    LV_YES = LCL_VIZITE_CONFIG=>AREA_MATCH( IV_WERKS = '2000'
                                            IV_BTRTL = '0003'
                                            IT_AREAS = LT_AREAS ).
    CL_AUNIT_ASSERT=>ASSERT_EQUALS( ACT = LV_YES
                                    EXP = ABAP_TRUE ).

    " eslesme yoksa her alan gecer
    CLEAR LT_AREAS.
    LV_YES = LCL_VIZITE_CONFIG=>AREA_MATCH( IV_WERKS = '2000'
                                            IV_BTRTL = '0001'
                                            IT_AREAS = LT_AREAS ).
    CL_AUNIT_ASSERT=>ASSERT_EQUALS( ACT = LV_YES
                                    EXP = ABAP_TRUE ).

  ENDMETHOD.

ENDCLASS.
