import re, subprocess, sys
D = "Packages/MoneyCore/Sources/MoneyCore/"
S, T = D + "Search.swift", D + "Table.swift"
CASES = [
    ("every word has to fit -> one is enough", S, "return words.allSatisfy", "return words.contains"),
    ("an empty search finds nothing -> finds all", S, "guard !words.isEmpty else { return [] }", ""),
    ("the amount begins with the number -> has it anywhere", S, "return written.hasPrefix(digits)", "return written.contains(digits)"),
    ("a day or a year -> only a year", S, "number == record.day.day || number == record.day.year", "number == record.day.year"),
    ("a day or a year -> only a day", S, "number == record.day.day || number == record.day.year", "number == record.day.day"),
    ("the month's name -> never", S, "return months[record.day.month - 1].hasPrefix(word.text)", "return false"),
    ("the month's name -> the next month", S, "months[record.day.month - 1]", "months[record.day.month % 12]"),
    ("the note -> not searched", S, "name.contains(word.text) || note.contains(word.text)", "name.contains(word.text)"),
    ("the category -> not searched", S, "name.contains(word.text) || note.contains(word.text)", "note.contains(word.text)"),
    ("newest first -> oldest first", S, "> ($1.element.day, $1.offset)", "< ($1.element.day, $1.offset)"),
    ("of one day the later first -> the earlier", S, "($0.element.day, $0.offset) > ($1.element.day, $1.offset)", "($0.element.day, $1.offset) > ($1.element.day, $0.offset)"),
    ("TL is left out -> searched for", S, "withoutUnits.isEmpty ? all : withoutUnits", "all"),
    ("dots in a typed amount are ignored -> kept", S, "word.contains(where: \\.isNumber) ? word.without(language.grouping) : nil", "word.contains(where: \\.isNumber) ? word : nil"),
    ("i and dotless i are one -> two", S, 'scalar == "ı" ? "i" : scalar', "scalar"),
    ("accents are dropped -> kept", S, "where !(0x300...0x36F).contains(scalar.value)", ""),
    ("the name on the screen -> the stored word", S, "label(record.category).plainLetters", "record.category.stored.plainLetters"),
    ("table: oldest first -> newest first", T, "< ($1.element.day, $1.offset)", "> ($1.element.day, $1.offset)"),
    ("table: a formula is made harmless -> not", T, '''"'" + line : line''', "line : line"),
    ("table: also behind spaces -> only at the start", T, "line.unicodeScalars.first { !CharacterSet.whitespaces.contains($0) }", "line.unicodeScalars.first"),
    ("table: full-width signs -> forgotten", T, '"=+-@＝＋－＠"', '"=+-@"'),
    ("table: a cell with ; is quoted -> not", T, 'safe.contains(";") || ', ""),
    ("table: quotes are doubled -> not", T, r'''with: "\"\""''', r'''with: "\""'''),
    ("table: a line break becomes a space -> stays", T, 'breaks.contains($0) ? " " : $0', "$0"),
    ("table: the byte order mark -> missing", T, '"\\u{FEFF}" + ', ""),
    ("table: a comma in numbers -> a point", T, 'replacingOccurrences(of: ".", with: ",")', 'replacingOccurrences(of: ".", with: ".")'),
    ("table: typed categories are cells too -> not", T, "Self.cell(record.category.stored)", "record.category.stored"),
]
def test():
    p = subprocess.run(["swift", "test", "--package-path", "Packages/MoneyCore", "--filter", "SearchTests|TableTests"], capture_output=True, text=True)
    return p.returncode, p.stdout + p.stderr
code, out = test()
print("untouched:", "green" if code == 0 else "RED"); sys.stdout.flush()
if code: print(out[-3000:]); sys.exit(1)
survived = broken = 0
for name, path, old, new in CASES:
    text = open(path, encoding="utf-8").read()
    if text.count(old) != 1:
        print(f"NOT APPLIED ({text.count(old)} places): {name}"); broken += 1; continue
    open(path, "w", encoding="utf-8").write(text.replace(old, new))
    code, out = test()
    open(path, "w", encoding="utf-8").write(text)
    failed = sorted(set(re.findall(r"Test (\w+)\([^)]*\) (?:with \d+ test cases? )?failed", out)))
    if code and not failed: print(f"DIDN'T COMPILE: {name}\n" + "\n".join(l for l in out.splitlines() if "error:" in l)[:600]); broken += 1
    elif code: print(f"noticed: {name}: {', '.join(failed)}")
    else: print(f"SURVIVED: {name}"); survived += 1
    sys.stdout.flush()
print(f"{len(CASES)} places, {survived} survived, {broken} not tried")
