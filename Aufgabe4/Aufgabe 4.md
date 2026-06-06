# Aufgabe 4a – Imperativer/prozeduraler Stil

## Implementierung

```java
// Liest alle Zeilen aus reader und hängt sie an lines an.
static void readLines(BufferedReader reader, LinkedList<String> lines) throws IOException {
    String line;
    while ((line = reader.readLine()) != null) {
        lines.add(line);
    }
}

// Entfernt alle Zeilen, die leer sind oder nur Whitespace enthalten.
static void removeEmptyLines(LinkedList<String> lines) {
    Iterator<String> it = lines.iterator();
    while (it.hasNext()) {
        String line = it.next();
        if (line.strip().isEmpty()) {
            it.remove();
        }
    }
}

// Entfernt alle Zeilen, die kürzer als MIN_LENGTH Zeichen sind.
static void removeShortLines(LinkedList<String> lines) {
    Iterator<String> it = lines.iterator();
    while (it.hasNext()) {
        String line = it.next();
        if (line.length() < MIN_LENGTH) {
            it.remove();
        }
    }
}

// Gibt die Summe der Längen aller verbleibenden Zeilen zurück.
static int totalLineLengths(LinkedList<String> lines) {
    int total = 0;
    for (String line : lines) {
        total += line.length();
    }
    return total;
}
```

## Merkmale des imperativen/prozeduralen Stils

**Explizite Zustandsveränderung (Mutation)**
- `lines` ist eine veränderliche Liste — `readLines` füllt sie, `removeEmptyLines`/`removeShortLines` mutieren sie direkt via `it.remove()`.
- `total` in `totalLineLengths` ist eine veränderliche Variable, die schrittweise hochgezählt wird.

**Sequentielle Ausführung**
- Die vier Methodenaufrufe in `main` müssen in genau dieser Reihenfolge stehen — spätere Schritte hängen vom Zustand ab, den frühere hinterlassen haben.

**Schleifen als Kontrollfluss**
- Alle vier Methoden steuern den Ablauf explizit mit `while`- bzw. `for`-Schleifen.
- Der Iterator in `removeEmptyLines`/`removeShortLines` ist ein expliziter Cursor über dem Zustand der Liste.

**Verzweigungen zur Fallunterscheidung**
- `if (line.strip().isEmpty())` und `if (line.length() < MIN_LENGTH)` sind imperativ: „falls Bedingung, dann tue etwas".

**Seiteneffekte als primäres Kommunikationsmittel**
- `readLines` und `removeXxx` haben keinen Rückgabewert — sie wirken ausschließlich durch Mutation des übergebenen Arguments.
- `System.out.printf` in `main` ist ein reiner Seiteneffekt.

**Prozeduraler Aspekt**
- Zerlegung in benannte Unterprozeduren (`readLines`, `removeEmptyLines`, …) ohne Objekte als Träger von Zustand — `Procedural` hat keine Instanz, alles ist `static`.
- Daten (`lines`) werden als Parameter herumgereicht, nicht gekapselt.

---

# Aufgabe 4b – Funktionaler Stil

## Implementierung

```java
int n = Files.lines(input)
             .filter(line -> !line.strip().isEmpty())
             .filter(line -> line.length() >= MIN_LENGTH)
             .mapToInt(String::length)
             .sum();
```

Die gesamte Verarbeitung ist eine einzige Stream-Pipeline. Kein separates `readLines`, `removeEmptyLines` usw. — alle Schritte sind Transformationen innerhalb des Streams.

## Warum kein imperativer Stil mehr

| Imperatives Merkmal | Ersatz im funktionalen Stil |
|---|---|
| Schleifen (`while`, `for`) | keine — Stream iteriert intern |
| Verzweigungen (`if`) | keine — `filter` nimmt ein Prädikat (Ausdruck, kein Statement) |
| Mutation (`it.remove()`, `total +=`) | keine — Stream erzeugt neue Werte, mutiert nichts |
| Prozeduren mit Seiteneffekten | keine — `filter`/`mapToInt`/`sum` sind reine Funktionen |
| Explizite Reihenfolge über Zustand | keine — Pipeline deklariert *was*, nicht *wie* |

`Files.lines` liest lazy; `filter` und `mapToInt` sind Zwischenoperationen ohne Seiteneffekt; `sum` ist die einzige terminale Operation.

---

# Aufgabe 4c – Laufzeitvergleich

## Messaufbau

- 5 Läufe je Datei und Variante, separate JVM-Prozesse
- Testdateien: Mix aus langen Zeilen, Kurzzeilen (`< 20 Zeichen`) und Leerzeilen

## Ergebnisse (Median der 5 Läufe)

| Datei | Größe | Procedural | Functional |
|-------|-------|-----------|-----------|
| small | 34 KB | ~7 500 µs | ~18 000 µs |
| medium | 1,7 MB | ~72 000 µs | ~71 000 µs |
| large | 18 MB | ~475 000 µs | ~431 000 µs |

## Interpretation

**Kleine Dateien:** `Procedural` ist schneller (~2,4×). Der Stream-Aufbau (Pipeline-Objekte, Lambda-Dispatch) hat messbaren Overhead, der bei wenig Arbeit dominiert.

**Mittlere Dateien:** Nahezu gleich. Der I/O-Anteil überwiegt, Verarbeitungsoverhead fällt kaum ins Gewicht.

**Große Dateien:** `Functional` ist leicht schneller (~9 %). `Files.lines` liest lazy und hält nie alle Zeilen gleichzeitig im Speicher — `Procedural` materialisiert dagegen die gesamte `LinkedList` bevor gefiltert wird. Bei 18 MB macht sich der geringere GC-Druck bemerkbar.

**Fazit:** Bei kleinen Eingaben schlägt der imperative Stil; ab ~1 MB sind beide gleichwertig; bei großen Dateien gewinnt der funktionale Stil durch lazy Evaluation und geringeren Speicherverbrauch.
