# SPKO Übungsaufgabe 1 

#### Gruppenmitglieder: 
- Janis Eccarius 
- Shahd Lala


### Aufgabenstellung:

Wir sollten das Vokabular eines Textes über Zugverbindungen mit ANTLR4-Lexer-Regeln beschreiben und eine Anwendung erstellen, die einen entsprechenden Text einliest und wieder als Tokenfolge ausgibt.

Zur Verfügung stand es:: einerseits die Datei “abfahrten-kn.txt” mit Informationen zu Abfahrten aus Konstanz der Deutschen Bahn und andererseits die Datei “mainau-gastronomie.txt“ mit Angaben zu den Öffnungszeiten der Mainau-Gastronomie.


 ### Durchführung:

Wir haben zuerst die Dateien gelesen und die Anforderungen geprüft. Danach haben wir die Tools installiert, die uns fehlten – in unserem Fall mussten wir noch **Ant** nachinstallieren, weil das `build.xml` das für den Build-Prozess braucht.

Wir haben uns für die Datei **`mainau-gastronomie.txt`** entschieden, also die Öffnungszeiten der Mainau-Gastronomie. Die Datei sieht so aus:

```
Restaurant Schwedenschenke 	
15. März bis 20. Oktober
Mittwoch bis Sonntag 11.00 bis 17.00 Uhr
1. Mai bis 8. September
an Sonn- und Feiertagen 11.00 bis 20.00 Uhr 
Montag, Dienstag Ruhetag
```

---

### Vokabular-Analyse:

Bevor wir die Grammatik geschrieben haben, haben wir uns gefragt: Was für Token-Typen kommen überhaupt vor? Wir haben den Text Zeile für Zeile durchgeschaut und folgende Kategorien gefunden:

| Kategorie | Beispiel | Token-Name |
|---|---|---|
| Uhrzeiten | `11.00`, `17.00` | `UHRZEIT` |
| Schlüsselwort | `Uhr` | `UHR` |
| Tagesdaten | `15.`, `1.` | `TAG` |
| Jahreszahlen | `2024` | `JAHR` |
| Monate | `März`, `Oktober`, `Mai` | `MONAT` |
| Wochentage | `Mittwoch`, `Sonntag` | `WOCHENTAG` |
| Wochentag-Bereiche | `Mittwoch bis Sonntag` | `WOCHENTAG_BEREICH` |
| Sonderfall | `Sonn- und Feiertagen` | `SONN_FEIERTAG` |
| Schlüsselwörter | `täglich`, `Ruhetag`, `geschlossen` | `TAEGLICH`, `RUHETAG`, `GESCHLOSSEN` |
| Bindewörter | `bis`, `ab`, `und`, `an` | `BIS`, `AB`, `UND`, `AN` |
| Satzzeichen | `,`, `-` | `KOMMA`, `BIS_STRICH` |
| Gastro-Typen | `Restaurant`, `Café` | `TYP` |
| Sonstige Wörter | `Schwedenschenke` | `WORT` |

Wichtig war dabei: Wir wollen nicht nur genau *diese eine* Datei parsen, sondern auch andere Texte der gleichen Art. Also mussten wir z.B. alle Monate aufnehmen, nicht nur die die gerade vorkommen, und auch Abkürzungen wie `Jan`, `Feb` usw. einplanen.

---

### Die Grammatik (ExprLexer.g4):

Die fertige Grammatik sieht so aus:

```antlr
lexer grammar ExprLexer;

// Leerzeichen und Zeilenumbrüche kommen in den Hidden Channel
WS             : [ \t\r\n]+ -> channel(HIDDEN);

// Uhrzeiten im Format HH.MM
UHRZEIT         : [0-9][0-9]? '.' [0-9][0-9] ;
UHR             : 'Uhr' ;

// Tageszahlen (z.B. "15.") und Jahreszahlen
TAG             : [0-9] [0-9]? '.' ;
JAHR            : [0-9][0-9][0-9][0-9] ;
BIS             : 'bis' ;
AB              : 'ab' ;

// Alle deutschen Monate, auch Abkürzungen
MONAT
    : 'Januar' | 'Februar' | 'März' | 'April'
    | 'Mai' | 'Juni' | 'Juli' | 'August'
    | 'September' | 'Oktober' | 'November' | 'Dezember'
    | 'Jan' | 'Feb' | 'Mrz' | 'Apr'
    | 'Jun' | 'Jul' | 'Aug' | 'Sep' | 'Okt' | 'Nov' | 'Dez'
    ;

// Einzelne Wochentage
WOCHENTAG
    : 'Montag' | 'Dienstag' | 'Mittwoch'
    | 'Donnerstag' | 'Freitag'
    | 'Samstag' | 'Sonntag'
    ;

// Wochentag-Bereiche wie "Montag bis Freitag" oder "Mo-Fr"
WOCHENTAG_BEREICH
    : WOCHENTAG WS* '-' WS* WOCHENTAG
    | WOCHENTAG WS* 'bis' WS* WOCHENTAG
    ;

// Sonderfall, der als feste Phrase vorkommt
SONN_FEIERTAG : 'Sonn- und Feiertagen' ;

// Häufigkeiten und Status
TAEGLICH        : 'täglich' ;
NICHT           : 'nicht' ;
RUHETAG         : 'Ruhetag' ;
GESCHLOSSEN     : 'geschlossen' ;
VORUEBERGEHEND  : 'vorübergehend' ;

// Besondere Bedingung
BEDINGUNG       : 'bei gutem Wetter' ;

// Verbindungswörter und Satzzeichen
UND             : 'und' ;
BIS_STRICH      : '-' ;
KOMMA           : ',' ;
AN              : 'an' ;

// Gastronomie-Typen
TYP
    : 'Restaurant' | 'Café' | 'Cafe' | 'Imbiss'
    | 'Bäckerei' | 'Biergarten' | 'Eisdiele'
    | 'Grill' | 'Schlosscafé'
    ;

// Alles andere was aus Buchstaben besteht (z.B. Eigennamen)
WORT            : [A-Za-zäöüÄÖÜß]+ ;

// Ungültige Zeichen – damit nichts lautlos verschwindet
InvalidChar: .;
```

---

### Der Tokenizer (ExprTokenizer.java):

Die Java-Klasse liest einfach den Eingabetext von `System.in` und gibt alle Token aus – einmal ohne Whitespace-Token (die landen ja im Hidden Channel) und einmal komplett:

```java
public static void main(String[] args) throws Exception {
    ExprLexer lexer = new ExprLexer(CharStreams.fromStream(System.in));
    var tokens = lexer.getAllTokens();

    System.out.println("# token stream without hidden channel tokens:");
    for (Token t : tokens) {
        if (t.getChannel() == Token.HIDDEN_CHANNEL) continue;
        System.out.printf("%s(\"%s\") ",
            lexer.getVocabulary().getSymbolicName(t.getType()),
            t.getText());
    }
    System.out.println();
}
```

Der Trick mit `channel(HIDDEN)` für Whitespace ist praktisch: Die Leerzeichen werden nicht weggeworfen, sondern nur „versteckt". Damit kann man sie bei Bedarf noch anzeigen, stören aber nicht beim eigentlichen Parsen.

---

### Build und Ausführen:

Der Build läuft über Ant mit dem `build.xml`. Die wichtigsten Schritte sind:

1. **Grammatik generieren** – ANTLR erzeugt aus `ExprLexer.g4` automatisch `ExprLexer.java`
2. **Alles kompilieren** – `javac` kompiliert die generierten und eigenen Java-Dateien
3. **JAR packen** – alles landet in `Expr.jar`, inklusive der ANTLR-Runtime

```bash
# im Ordner expr/grammar
ant

# Tokenizer testen mit der Beispieldatei
java -cp Expr.jar expr.ExprTokenizer < ../mainau-gatronomie.txt
```

Beispielausgabe (gekürzt):

```
# token stream without hidden channel tokens:
TYP("Restaurant") WORT("Schwedenschenke") TAG("15.") MONAT("März") BIS("bis")
TAG("20.") MONAT("Oktober") WOCHENTAG_BEREICH("Mittwoch bis Sonntag")
UHRZEIT("11.00") BIS("bis") UHRZEIT("17.00") UHR("Uhr") ...
```

---

### Schwierigkeiten & Entscheidungen:

**WOCHENTAG_BEREICH vor WOCHENTAG:** ANTLR matcht immer die längste Alternative zuerst. Trotzdem mussten wir aufpassen, dass `WOCHENTAG_BEREICH` *vor* `WOCHENTAG` in der Grammatik steht – sonst würde ANTLR bei `"Mittwoch bis Sonntag"` zuerst `WOCHENTAG("Mittwoch")` matchen und danach `BIS("bis")` und `WOCHENTAG("Sonntag")`, statt den ganzen Bereich als einen Token zu erkennen. Da ANTLR bei gleicher Länge die erste passende Regel nimmt, löst die Reihenfolge das Problem.

**`SONN_FEIERTAG` als feste Phrase:** `"Sonn- und Feiertagen"` enthält einen Bindestrich und Leerzeichen, die sonst eigene Token wären. Wir haben es als feste Phrase definiert, weil es so im Text immer als Einheit vorkommt und die Alternative – es in mehrere Token aufzuteilen – im Parser dann umständlicher zu handhaben wäre.

**`InvalidChar` am Ende:** Damit der Lexer nicht einfach stillschweigend abbricht wenn ein unbekanntes Zeichen auftaucht, haben wir `InvalidChar: .;` als letzte Regel. So sieht man sofort wenn etwas nicht gematcht wird.


