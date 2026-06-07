# SPKO Übungsaufgabe 2

#### Gruppenmitglieder:
- Janis Eccarius
- Shahd Lala


### Aufgabenstellung:

**2a)** Wir sollten uns eine kleine Sprache ausdenken, ihr Vokabular mit einer ANTLR4 Lexer-Grammatik und ihre Grammatik mit einer ANTLR4 Parser-Grammatik beschreiben. Außerdem sollten wir für einige Beispieltexte mit `org.antlr.v4.gui.TestRig` Ableitungsbäume erzeugen.

**2b)** Wir sollten mit Java-Klassen die abstrakte Syntax unserer Sprache aus 2a) definieren und ein Java-Programm schreiben, das den ANTLR4 Parse Tree in einen AST überführt. Zusätzlich sollten wir beschreiben, welche Terminale und Nichtterminale dabei weggelassen werden.

---

### Die Sprache: SmolLang

Wir haben uns dazu entschieden, die Mainau-Aufgabe aus Aufgabe 1 auszubauen – also keine komplett neue Sprache von null zu erfinden, sondern etwas Sinnvolles daraus zu machen. Entstanden ist **SmolLang**, eine kleine imperative Sprache mit Variablen, Arithmetik, Ausgabe und einfachen If-Else-Blöcken.

Dateien in SmolLang haben die Endung `.min`. Ein Beispielprogramm sieht so aus:

```
let x = 4;
let y = x + 7 + 2;
print y;
```

Oder mit Verzweigung:

```
let a = 10;
if a >= 10 then
  print a;
else
  print 0;
endif;
```

---

### 2a) Vokabular und Grammatik

#### Welche Vokabular-Kategorien kommen vor?

| Kategorie | Beispiele | Token-Name(n) |
|---|---|---|
| Schlüsselwörter | `let`, `print`, `if`, `then`, `else`, `endif`, `true`, `false` | `LET`, `PRINT`, `IF`, `THEN`, `ELSE`, `ENDIF`, `TRUE`, `FALSE` |
| Bezeichner | `x`, `y`, `anzahl` | `ID` |
| Literale | `4`, `10`, `42` | `NUMBER` |
| Arithmetische Operatoren | `+`, `-` | `PLUS`, `MINUS` |
| Vergleichsoperatoren | `==`, `!=`, `<`, `>`, `<=`, `>=` | `EQ`, `NEQ`, `LT`, `GT`, `LE`, `GE` |
| Zuweisungsoperator | `=` | `ASSIGN` |
| Trennzeichen | `(`, `)`, `;` | `LPAREN`, `RPAREN`, `SEMI` |
| Whitespace | Leerzeichen, Tabs, Zeilenumbrüche | `WS` (übersprungen) |
| Kommentare | `// das ist ein Kommentar` | `LINE_COMMENT` (übersprungen) |

Whitespace und Kommentare werden mit `-> skip` direkt verworfen – die braucht der Parser nicht.

#### Die Lexer-Grammatik (SmolLangLexer.g4):

```antlr
lexer grammar SmolLangLexer;

// Schlüsselwörter
LET: 'let';
PRINT: 'print';
IF: 'if';
THEN: 'then';
ELSE: 'else';
ENDIF: 'endif';
TRUE: 'true';
FALSE: 'false';

// Operatoren
PLUS: '+';
MINUS: '-';
ASSIGN: '=';
EQ: '==';
NEQ: '!=';
LT: '<';
GT: '>';
LE: '<=';
GE: '>=';
LPAREN: '(';
RPAREN: ')';
SEMI: ';';

// Literale und Bezeichner
NUMBER: [0-9]+;
ID: [a-zA-Z_][a-zA-Z0-9_]*;

// Whitespace und Kommentare werden übersprungen
WS: [ \t\r\n]+ -> skip;
LINE_COMMENT: '//' ~[\r\n]* -> skip;
```

Wichtig dabei: `EQ` (`==`) und `ASSIGN` (`=`) müssen klar unterschieden werden. ANTLR nimmt immer den längsten Match, also erkennt es `==` korrekt als `EQ` und nicht als zwei `ASSIGN`-Token. Das gilt genauso für `<=` und `>=`.

#### Die Parser-Grammatik (SmolLangParser.g4):

```antlr
parser grammar SmolLangParser;

options { tokenVocab = SmolLangLexer; }

program     : statement* EOF ;

statement
    : letStatement
    | printStatement
    | ifStatement
    ;

letStatement  : LET ID ASSIGN expr SEMI ;
printStatement: PRINT expr SEMI ;

ifStatement
    : IF condition THEN statement* (ELSE statement*)? ENDIF SEMI
    ;

condition
    : expr comparator expr
    | TRUE
    | FALSE
    ;

comparator : EQ | NEQ | LT | GT ;

expr
    : expr PLUS factor
    | expr MINUS factor
    | factor
    ;

factor
    : NUMBER
    | ID
    | LPAREN expr RPAREN
    ;
```

Die `expr`-Regel ist links-rekursiv definiert – das stellt sicher, dass `x + 7 + 2` als `(x + 7) + 2` geparst wird und nicht als `x + (7 + 2)`. ANTLR4 kann damit umgehen, ältere ANTLR-Versionen konnten das noch nicht.

---

#### Ableitungsbäume mit TestRig:

Wir haben den Parse Tree mit `org.antlr.v4.gui.TestRig` erzeugt. Für `beispiel1.min`:

```
let x = 4;
let y = x + 7 + 2;
print y;
```

sieht der Ableitungsbaum in der Lispy-Notation so aus:

```
(program
  (statement
    (letStatement let x = (expr (factor 4)) ;))
  (statement
    (letStatement let y =
      (expr
        (expr
          (expr (factor x))
          +
          (factor 7))
        +
        (factor 2))
      ;))
  (statement
    (printStatement print (expr (factor y)) ;))
  <EOF>)
```

Und für `beispiel2.min` mit If-Else:

```
(program
  (statement
    (letStatement let a = (expr (factor 10)) ;))
  (statement
    (ifStatement if
      (condition (expr (factor a)) (comparator >=) (expr (factor 10)))
      then
      (statement (printStatement print (expr (factor a)) ;))
      else
      (statement (printStatement print (expr (factor 0)) ;))
      endif ;))
  <EOF>)
```

Man sieht gut, wie tief der Baum wird – selbst `x + 7 + 2` produziert drei verschachtelte `expr`-Knoten durch die linke Rekursion.

---

### 2b) Abstrakte Syntax und AST-Bau

#### Die AST-Klassen:

Wir haben für die abstrakte Syntax eine Klassenhierarchie mit Java-Interfaces und Records gebaut:

```
Node (Interface)
├── Program          → enthält List<Stmt>
├── Stmt (Interface)
│   ├── LetStmt      → name: String, value: Expr
│   ├── PrintStmt    → expr: Expr
│   └── IfStmt       → condition: Condition, thenBranch: List<Stmt>, elseBranch: List<Stmt>
├── Expr (Interface)
│   ├── NumberLit    → value: int
│   ├── IdExpr       → name: String
│   └── BinaryExpr   → left: Expr, op: BinOp, right: Expr
└── Condition (Interface)
    ├── BoolCondition    → value: boolean
    └── CompareCondition → left: Expr, op: CmpOp, right: Expr
```

Operatoren sind als Enums modelliert:

```java
enum BinOp  { PLUS, MINUS }
enum CmpOp  { EQ, NEQ, LT, GT }
```

#### Der AstBuilder:

Der `AstBuilder` erweitert den generierten `SmolLangParserBaseVisitor<Object>` und baut aus dem Parse Tree den AST:

```java
public class AstBuilder extends SmolLangParserBaseVisitor<Object> {

    @Override
    public Program visitProgram(SmolLangParser.ProgramContext ctx) {
        List<Stmt> anweisungen = new ArrayList<>();
        for (SmolLangParser.StatementContext s : ctx.statement()) {
            anweisungen.add((Stmt) visit(s));
        }
        return new Program(anweisungen);
    }

    @Override
    public LetStmt visitLetStatement(SmolLangParser.LetStatementContext ctx) {
        String name = ctx.ID().getText();
        Expr   wert = (Expr) visit(ctx.expr());
        return new LetStmt(name, wert);
        // LET, ASSIGN, SEMI weggelassen — reine Syntaxzeichen
    }

    @Override
    public Expr visitExpr(SmolLangParser.ExprContext ctx) {
        if (ctx.getChildCount() == 1) {
            return (Expr) visit(ctx.factor());
        }
        Expr  links  = (Expr) visit(ctx.expr());
        Expr  rechts = (Expr) visit(ctx.factor());
        BinOp op     = BinOp.fromText(ctx.getChild(1).getText());
        return new BinaryExpr(links, op, rechts);
    }
}
```

Der `visitIfStatement` ist etwas aufwändiger, weil wir durch alle Kindknoten iterieren und anhand des `ELSE`-Tokens unterscheiden, ob eine Anweisung in den `then`- oder `else`-Zweig gehört:

```java
@Override
public IfStmt visitIfStatement(SmolLangParser.IfStatementContext ctx) {
    Condition bed = (Condition) visit(ctx.condition());

    List<Stmt> dann  = new ArrayList<>();
    List<Stmt> sonst = new ArrayList<>();

    boolean imSonst = false;
    for (int i = 0; i < ctx.getChildCount(); i++) {
        ParseTree kind = ctx.getChild(i);
        if (kind instanceof TerminalNode tn) {
            if (tn.getSymbol().getType() == SmolLangLexer.ELSE) imSonst = true;
            // IF, THEN, ELSE, ENDIF, SEMI werden nicht in den AST übernommen
        } else if (kind instanceof SmolLangParser.StatementContext) {
            Stmt s = (Stmt) visit(kind);
            if (imSonst) sonst.add(s); else dann.add(s);
        }
    }
    return new IfStmt(bed, dann, sonst);
}
```

#### Was wird weggelassen?

Das ist der eigentliche Punkt von Aufgabe 2b: Der Parse Tree enthält alles – auch die ganzen Syntaxzeichen, die nur da sind damit der Parser den Text versteht. Der AST braucht nur noch die semantisch relevanten Informationen.

**Weggelassene Terminale:**

| Token | Warum |
|---|---|
| `LET`, `PRINT` | Durch den Typ des AST-Knotens (`LetStmt`, `PrintStmt`) bereits klar |
| `IF`, `THEN`, `ENDIF` | Struktur ist im `IfStmt`-Knoten kodiert |
| `ELSE` | Wird nur als Trennmarke beim Aufbau genutzt, dann verworfen |
| `ASSIGN` (`=`) | Gehört zur `let`-Syntax, klar durch `LetStmt` |
| `SEMI` (`;`) | Rein syntaktischer Abschluss, kein semantischer Wert |
| `LPAREN`, `RPAREN` | Klammern legen die Struktur fest – die ist im Baum bereits eingebaut |

**Weggelassene Nichtterminale:**

| Nichtterminal | Warum |
|---|---|
| `statement` | Nur ein Dispatcher – die echte Info steckt in `letStatement`, `printStatement` etc. |
| `factor` | Durchreiche-Knoten; wird direkt zu `NumberLit`, `IdExpr` oder dem geklammerten Ausdruck |
| `comparator` | Wird zum `CmpOp`-Enum-Wert in `CompareCondition` – eigener Knoten unnötig |

Konkret: Der Parse Tree für `let y = x + 7 + 2;` hat 7 Ebenen mit `letStatement`, `expr`, `expr`, `expr`, `factor`, `factor`, `factor` – der AST macht daraus:

```
LetStmt("y",
  BinaryExpr(
    BinaryExpr(IdExpr("x"), PLUS, NumberLit(7)),
    PLUS,
    NumberLit(2)
  )
)
```

---

### Der komplette Ablauf:

```
.min-Datei
   ↓
[SmolLangLexer]  →  Token-Strom
   ↓
[SmolLangParser] →  Parse Tree (vollständiger Ableitungsbaum)
   ↓
[AstBuilder]     →  AST (nur semantisch relevante Knoten)
   ↓
[SemanticChecker]→  Fehlerprüfung (Doppeldeklaration, unbekannte Variablen)
   ↓
[Interpreter]    →  Ausführung
```

Der `Main`-Einstiegspunkt gibt alle Zwischenstufen auf der Konsole aus:

```java
ParseTree ableitungsbaum = parser.program();

System.out.println("=== Ableitungsbaum ===");
System.out.println(ableitungsbaum.toStringTree(parser));

AstBuilder builder = new AstBuilder();
Program ast = builder.visitProgram((SmolLangParser.ProgramContext) ableitungsbaum);

System.out.println("\n=== AST ===");
System.out.println(ast);

List<String> fehler = new SemanticChecker().check(ast);
if (!fehler.isEmpty()) {
    fehler.forEach(f -> System.out.println("FEHLER: " + f));
    System.exit(1);
}

new Interpreter().execute(ast);
```

---

### Semantic Checker und Fehlerbeispiel:

Der `SemanticChecker` läuft über den AST und prüft zwei Dinge: ob Variablen vor Benutzung deklariert wurden, und ob keine Variable doppelt deklariert wird.

`beispiel_fehler.min`:

```
let x = y + 1;   // Fehler: y noch nicht deklariert
let x = 5;       // Fehler: x schon vorhanden
print z;         // Fehler: z unbekannt
```

Ausgabe:

```
FEHLER: Undeklarierte Variable: 'y'.
FEHLER: Doppeldeklaration: Variable 'x' bereits deklariert.
FEHLER: Undeklarierte Variable: 'z'.
```

---

### Build:

```bash
# im Ordner SmolLang/
ant compile

# Beispiel ausführen
java -cp "lib/antlr-4.13.1-complete.jar:build/classes" Main src/examples/beispiel1.min

# Parse Tree GUI starten
ant show-gui
```
