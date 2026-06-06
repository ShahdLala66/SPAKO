lexer grammar ExprLexer;

// =====================
// Spaces
// =====================
WS             : [ \t\r\n]+ -> channel(HIDDEN);

// =====================
// Zeiten
// =====================
UHRZEIT         : [0-9][0-9]? '.' [0-9][0-9] ;
UHR             : 'Uhr' ;

// =====================
// Zahlen
// =====================
TAG             : [0-9] [0-9]? '.' ;
JAHR            : [0-9][0-9][0-9][0-9] ;
BIS             : 'bis' ;
AB              : 'ab' ;

// =====================
// Monate
// =====================
MONAT
    : 'Januar' | 'Februar' | 'März' | 'April'
    | 'Mai' | 'Juni' | 'Juli' | 'August'
    | 'September' | 'Oktober' | 'November' | 'Dezember'
    | 'Jan' | 'Feb' | 'Mrz' | 'Apr'
    | 'Jun' | 'Jul' | 'Aug' | 'Sep' | 'Okt' | 'Nov' | 'Dez'
    ;

// =====================
// Wochentage
// =====================
WOCHENTAG
    : 'Montag' | 'Dienstag' | 'Mittwoch'
    | 'Donnerstag' | 'Freitag'
    | 'Samstag' | 'Sonntag'
    ;

WOCHENTAG_BEREICH
    : WOCHENTAG WS* '-' WS* WOCHENTAG |
      WOCHENTAG WS* 'bis' WS* WOCHENTAG
    ;

SONN_FEIERTAG : 'Sonn- und Feiertagen' ;

// =====================
// Häufigkeiten
// =====================
TAEGLICH        : 'täglich' ;
NICHT           : 'nicht' ;
RUHETAG         : 'Ruhetag' ;
GESCHLOSSEN     : 'geschlossen' ;
VORUEBERGEHEND  : 'vorübergehend' ;

// =====================
// Bedingungen
// =====================
BEDINGUNG       : 'bei gutem Wetter' ;

// =====================
// Connectors
// =====================
UND             : 'und' ;
BIS_STRICH      : '-' ;
KOMMA           : ',' ;
AN              : 'an' ;

// =====================
// Typs
// =====================
TYP
    : 'Restaurant'
    | 'Café'
    | 'Cafe'
    | 'Imbiss'
    | 'Bäckerei'
    | 'Biergarten'
    | 'Eisdiele'
    | 'Grill'
    | 'Schlosscafé'
    ;

// =====================
// Strings
// =====================
WORT            : [A-Za-zäöüÄÖÜß]+ ;

InvalidChar: .;