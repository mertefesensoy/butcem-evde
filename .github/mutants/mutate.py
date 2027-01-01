"""One fault for each name. Fails when the text it changes isn't there exactly once."""
import sys
C = 'Packages/MoneyCore/Sources/MoneyCore/'
F = 'Packages/MoneyCore/Tests/MoneyCoreTests/Fixtures/releases/'
M = {
    'lots-dropped': (C + 'Backup.swift', 'averageCost: number(x, "o"), lots: lots,', 'averageCost: number(x, "o"), lots: lots.isEmpty ? lots : [],'),
    'opening-cash-guessed': (C + 'Backup.swift', 'reader.sum(fields, "ep") ?? (ledger.isEmpty ? 0 : nil)', 'reader.sum(fields, "ep") ?? 0'),
    'opening-cash-not-written': (C + 'Backup.swift', 'if let opening = settings.openingCash { fields["ep"] = .number(opening) }', ''),
    'note-cut': (C + 'Backup.swift', 'note: text(x, "not", limit: TextLimit.note)', 'note: text(x, "not", limit: 100)'),
    'rate-guessed': (C + 'Backup.swift', 'rate: notNegative(lot, "usd"))', 'rate: notNegative(lot, "usd") ?? 1)'),
    'stored-word-changed': (C + 'Words.swift', 'case crypto = "Kripto"', 'case crypto = "Kripto para"'),
    'due-today-unpaid': (C + 'Debts.swift', 'paymentDay($0) <= today', 'paymentDay($0) < today'),
    'investing-is-spending': (C + 'Months.swift', 'case .investment: investment += transaction.amount', 'case .investment: investment += transaction.amount; spending += transaction.amount'),
    'sample-edited': (F + 'build-1/sample.json', '"a":4250.5', '"a":4250.6'),
    'list-edited': (F + 'build-1/sample.txt', 'net worth = 2188631.8298148136', 'net worth = 2188631.8298148137'),
    'version-without-a-line': ('scripts/xcode/project.mjs', "const VERSION = '1.0';", "const VERSION = '1.1';"),
    'commit-not-written-down': (F + 'releases.txt', '1.0 | - |', '1.0 | - | | x\n1.1 | - |'),
}
if __name__ == '__main__':
    names = [sys.argv[1]] if len(sys.argv) > 1 else M
    for name in names:
        path, old, new = M[name]
        text = open(path, encoding='utf-8').read()
        assert text.count(old) == 1, (name, text.count(old))
        if len(sys.argv) > 1:
            open(path, 'w', encoding='utf-8', newline='\n').write(text.replace(old, new))
    print('ok', *names)
