import Foundation
import MoneyCore

// Lets one release write its sample files. `samples.sh` builds this with the core of that release and with
// Packages/MoneyCore/Tests/MoneyCoreTests/ReleaseSample.swift.
//
//   Sample <folder>   writes <name>.json, the ledger file as the release saves it, and <name>.txt, what the
//                     release says about it after opening it again.

let target = URL(fileURLWithPath: CommandLine.arguments[1], isDirectory: true)
try FileManager.default.createDirectory(at: target, withIntermediateDirectories: true)
for (name, ledger) in ReleaseSample.ledgers {
    let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
    let store = LedgerStore(folder: folder)
    _ = try store.load(today: ReleaseSample.writtenOn)
    try store.save(ledger)
    let opened = try LedgerStore(folder: folder).load(today: ReleaseSample.writtenOn)
    guard opened.ledger == ledger, opened.repairs == 0 else { fatalError("\(name): the release doesn't read back what it wrote") }
    try Data(contentsOf: store.file).write(to: target.appendingPathComponent(name + ".json"))
    try Data((ReleaseSample.lines(opened.ledger).joined(separator: "\n") + "\n").utf8).write(to: target.appendingPathComponent(name + ".txt"))
    try FileManager.default.removeItem(at: folder)
}
