#!/usr/bin/env node
/**
 * check-no-network.mjs: the app makes no network call and links no third-party code.
 *
 *   node scripts/ci/check-no-network.mjs
 *
 * Contract
 *   in : every file git tracks or would track under App, Shared, Widgets, Packages, Config and Sip.xcodeproj.
 *   out: one line per problem, exit 1 if there is any.
 *        - a Swift file imports a module that isn't in MODULES. An allowed list, so a networking
 *          framework nobody thought of is caught as well as a third-party one;
 *        - a Swift file names something that can reach the network (NAMES), or contains a web address.
 *          A line that only hands an address to Safari may say so: `// network: opens in Safari`;
 *        - a package comes from somewhere else than this repository, or is a binary;
 *        - an entitlement or Info.plist key that only a networked app needs;
 *        - code this check can't read (C, Objective-C, a library).
 *        It first plants each of MUTATIONS and fails if one of them isn't reported: a guard that
 *        can't fail guards nothing.
 *   Limits: it reads source, so it can't see what Apple's frameworks do. check-release.sh looks at
 *   the finished binary as well.
 *   covers: FR-SEC-003
 */
import { execFileSync } from 'node:child_process';
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const ROOT = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..', '..');

/** What the app may import. Before adding one, check that it can't open a connection by itself. */
const MODULES = new Set([
    'Accessibility', 'AppIntents', 'AudioToolbox', 'AVFAudio', 'AVFoundation', 'Charts', 'Combine', 'CoreGraphics', 'CoreHaptics',
    'CoreText', 'CoreTransferable', 'Darwin', 'Dispatch', 'Foundation', 'Glibc', 'LocalAuthentication', 'MoneyCore', 'Observation', 'os',
    'OSLog', 'QuartzCore', 'Sip', 'SwiftUI', 'Synchronization', 'Testing', 'UIKit', 'UniformTypeIdentifiers', 'UserNotifications', 'WidgetKit',
    'XCTest',
    'PackageDescription', // Package.swift
    'ButceYatirim', 'DemoDefects', // the demo's own code, only in Packages/DemoDefects
]);
const NAMES = /\b(URLSession\w*|URLRequest|URLProtocol|NSURL(?:Session|Connection|Request|Protocol)\w*|CF(?:Socket|HTTP|Stream|ReadStream|WriteStream)\w*|NW[A-Z]\w+|NetService\w*|NetworkConnection|getStreamsToHost|AsyncImage|[UW]KWebView|UIWebView|WebView|WebPage|SFSafariViewController|MCSession|CK(?:Container|Database|Record)\w*|NSUbiquitous\w+|forUbiquityContainerIdentifier|registerForRemoteNotifications|getaddrinfo|gethostbyname|SOCK_(?:STREAM|DGRAM)|AF_INET6?|dlopen|dlsym)\b/;
const ADDRESS = /\b(?:https?|wss?|ftp):\/\//;
const NEEDS_NETWORK = /com\.apple\.developer\.(?:icloud|ubiquity|networking|associated-domains)[\w.-]*|com\.apple\.security\.network[\w.-]*|aps-environment|NSAppTransportSecurity|NSLocalNetworkUsageDescription|NSBonjourServices|remote-notification/;
const UNREADABLE = /\.(?:c|cc|cpp|m|mm|h|a|dylib|so|metallib)$|\.(?:xc)?framework\/|\.artifactbundle\//;

/** Swift without its comments; line breaks stay, and so do strings, because an address is a string. */
function withoutComments(text) {
    return text.replace(/"""[\s\S]*?"""|"(?:\\.|[^"\\\n])*"|\/\/[^\n]*|\/\*[\s\S]*?\*\//g, (m) => (m.startsWith('"') ? m : m.replace(/[^\n]/g, ' ')));
}

function problems(file, text) {
    const found = [];
    const report = (index, what) => found.push(`${file}:${text.slice(0, index).split('\n').length}: ${what}`);
    if (UNREADABLE.test(file)) return [`${file}: only Swift can be checked here`];
    if (file.endsWith('.swift')) {
        const code = withoutComments(text);
        const lines = text.split('\n');
        for (const m of code.matchAll(/^[ \t]*(?:@\w+(?:\([^)\n]*\))?[ \t]+)*(?:(?:public|package|internal|fileprivate|private)[ \t]+)?import[ \t]+(?:(?:struct|class|enum|protocol|func|var|let|typealias|actor)[ \t]+)?(\w+)/gm)) {
            if (!MODULES.has(m[1])) report(m.index, `imports ${m[1]}, which isn't on the list in check-no-network.mjs`);
        }
        code.split('\n').forEach((line, i) => {
            const name = line.match(NAMES);
            if (name) found.push(`${file}:${i + 1}: ${name[1]} can reach the network`);
            if (ADDRESS.test(line) && !/\/\/ network: \S/.test(lines[i])) found.push(`${file}:${i + 1}: a web address`);
        });
        if (file.endsWith('Package.swift')) {
            for (const m of code.matchAll(/\burl:|\bbinaryTarget\b|\.package\(\s*(?:id|name:[^)]*url):/g)) report(m.index, 'a package from outside this repository, or a binary one');
        }
    } else if (/\.(?:entitlements|plist)$/.test(file) || file.endsWith('project.pbxproj')) {
        const m = text.match(NEEDS_NETWORK);
        if (m) report(m.index, `${m[0]} is only for an app that uses the network`);
        const remote = text.match(/XCRemoteSwiftPackageReference/);
        if (remote) report(remote.index, 'a package from outside this repository');
    } else if (path.basename(file) === 'Package.resolved') {
        found.push(`${file}: a package from outside this repository was resolved`);
    }
    return found;
}

const MUTATIONS = [
    ['App/M.swift', 'import Network'],
    ['App/M.swift', '@preconcurrency import WebKit'],
    ['App/M.swift', 'import class Alamofire.Session'],
    ['App/M.swift', '#if canImport(FoundationNetworking)\n  internal import FoundationNetworking\n#endif'],
    ['Widgets/M.swift', 'let (data, _) = try await URLSession.shared.data(from: url)'],
    ['Shared/M.swift', 'let connection = NWConnection(host: "a", port: 1, using: .tcp)'],
    ['Shared/M.swift', 'AsyncImage(url: picture)'],
    ['Packages/MoneyCore/Sources/M.swift', 'let s = socket(AF_INET, SOCK_STREAM, 0)'],
    ['App/M.swift', 'let rates = try String(contentsOf: URL(string: "https://example.com/rates")!, encoding: .utf8)'],
    ['App/M.swift', '/* harmless */ let a = "//"; let b = "http://example.com"'],
    ['Packages/MoneyCore/Package.swift', 'dependencies: [.package(url: "../x", from: "1.0.0")]'],
    ['Packages/MoneyCore/Package.swift', '.binaryTarget(name: "X", path: "X.xcframework")'],
    ['Sip.xcodeproj/project.pbxproj', 'isa = XCRemoteSwiftPackageReference;'],
    ['Config/Sip.entitlements', '<key>com.apple.developer.icloud-services</key>'],
    ['Config/SipWidgets-Info.plist', '<key>NSAppTransportSecurity</key>'],
    ['App/ping.m', 'int main() {}'],
    ['Shared/X.xcframework/Info.plist', ''],
];
const HARMLESS = [
    ['App/M.swift', '// URLSession would be wrong here, see https://example.com\nimport SwiftUI'],
    ['App/M.swift', 'import struct Foundation.URL'],
    ['App/M.swift', 'Link("Gizlilik", destination: page("https://example.com")) // network: opens in Safari'],
    ['Packages/MoneyCore/Package.swift', '.package(path: "../Other")'],
];

let failed = false;
const fail = (line) => { failed = true; console.log(`✖ ${line}`); };
for (const [file, text] of MUTATIONS) if (!problems(file, text).length) fail(`the check is broken: it doesn't see ${JSON.stringify(text)} in ${file}`);
for (const [file, text] of HARMLESS) for (const p of problems(file, text)) fail(`the check is broken: it reports harmless code: ${p}`);

const files = execFileSync('git', ['-C', ROOT, 'ls-files', '-co', '--exclude-standard', '-z', 'App', 'Shared', 'Widgets', 'Packages', 'Config', 'Sip.xcodeproj'], { encoding: 'utf8', maxBuffer: 64e6 })
    .split('\0').filter((f) => f && fs.lstatSync(path.join(ROOT, f), { throwIfNoEntry: false })?.isFile());
if (!files.some((f) => f.endsWith('.swift'))) fail('found no Swift files');
const text = /\.(?:swift|plist|entitlements|pbxproj|resolved)$/;
for (const file of files) for (const p of problems(file, text.test(file) ? fs.readFileSync(path.join(ROOT, file), 'utf8').replace(/\r\n/g, '\n') : '')) fail(p);

if (failed) process.exit(1);
console.log(`✔ no network and no third-party code in ${files.length} files; ${MUTATIONS.length} planted violations were found`);
