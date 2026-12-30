#!/usr/bin/env node
/**
 * project.mjs: writes Sip.xcodeproj. There is no Mac on this project, so the project file is
 * generated from the short description below instead of being edited by hand or in Xcode.
 *
 *   node scripts/xcode/project.mjs          check only; exit 1 if the project file is out of date
 *   node scripts/xcode/project.mjs --write  write it
 *
 * Contract
 *   in : the constants in this file.
 *   out: Sip.xcodeproj/project.pbxproj and the shared scheme. Same input, same bytes: every
 *        object id is a hash of its name.
 *   Folders are "synchronized" (project format 77): a new Swift file in a target's folder joins the
 *   target by itself, so the project changes only when a target or a setting does.
 */
import crypto from 'node:crypto';
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const ROOT = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..', '..');
const WRITE = process.argv.includes('--write');

const BUNDLE = 'com.mertefesensoy.butcemevde';
const VERSION = '1.0';
const BUILD = '1';

const id = (name) => crypto.createHash('sha1').update(name).digest('hex').slice(0, 24).toUpperCase();
const q = (s) => (/^[A-Za-z0-9_./]+$/.test(s) ? s : `"${String(s).replace(/\\/g, '\\\\').replace(/"/g, '\\"')}"`);

const objects = [];
/** Adds an object and returns its id. Values: string, array of raw strings, or nested object. */
function add(name, isa, fields) {
    objects.push({ id: id(name), name, isa, fields });
    return id(name);
}
function render(value, indent) {
    const pad = '\t'.repeat(indent);
    if (Array.isArray(value)) return `(\n${value.map((v) => `${pad}\t${render(v, indent + 1)},\n`).join('')}${pad})`;
    if (value && typeof value === 'object') {
        return `{\n${Object.entries(value).map(([k, v]) => `${pad}\t${q(k)} = ${render(v, indent + 1)};\n`).join('')}${pad}}`;
    }
    return q(value);
}

// ── Folders and products ─────────────────────────────────────────────────────
const folder = (p) => add(`folder ${p}`, 'PBXFileSystemSynchronizedRootGroup', { path: p, sourceTree: '<group>' });
const folders = Object.fromEntries(['App', 'Shared', 'Widgets', 'AppTests', 'UITests'].map((p) => [p, folder(p)]));
const product = (name, type) =>
    add(`product ${name}`, 'PBXFileReference', { explicitFileType: type, includeInIndex: '0', path: name, sourceTree: 'BUILT_PRODUCTS_DIR' });
const products = {
    app: product('Sip.app', 'wrapper.application'),
    widgets: product('SipWidgets.appex', 'wrapper.app-extension'),
    tests: product('SipTests.xctest', 'wrapper.cfbundle'),
    uitests: product('SipUITests.xctest', 'wrapper.cfbundle'),
};
const config = add('group Config', 'PBXGroup', {
    children: ['Sip.entitlements', 'SipWidgets.entitlements', 'SipWidgets-Info.plist'].map((f) =>
        add(`file Config/${f}`, 'PBXFileReference', {
            lastKnownFileType: f.endsWith('.plist') ? 'text.plist.xml' : 'text.plist.entitlements', path: f, sourceTree: '<group>',
        })),
    path: 'Config', sourceTree: '<group>',
});
const productsGroup = add('group Products', 'PBXGroup', { children: Object.values(products), name: 'Products', sourceTree: '<group>' });
const mainGroup = add('group main', 'PBXGroup', { children: [...Object.values(folders), config, productsGroup], sourceTree: '<group>' });
const core = add('package MoneyCore', 'XCLocalSwiftPackageReference', { relativePath: 'Packages/MoneyCore' });

// ── Build settings ───────────────────────────────────────────────────────────
function configurations(owner, common, debug = {}, release = {}) {
    return add(`configs ${owner}`, 'XCConfigurationList', {
        buildConfigurations: [
            add(`debug ${owner}`, 'XCBuildConfiguration', { buildSettings: { ...common, ...debug }, name: 'Debug' }),
            add(`release ${owner}`, 'XCBuildConfiguration', { buildSettings: { ...common, ...release }, name: 'Release' }),
        ],
        defaultConfigurationIsVisible: '0',
        defaultConfigurationName: 'Release',
    });
}
const projectConfigs = configurations('project', {
    ALWAYS_SEARCH_USER_PATHS: 'NO',
    CLANG_ENABLE_MODULES: 'YES',
    CLANG_ENABLE_OBJC_ARC: 'YES',
    // As in Xcode's own templates: a signed widget extension can't be stripped while it is copied.
    COPY_PHASE_STRIP: 'NO',
    ENABLE_USER_SCRIPT_SANDBOXING: 'YES',
    GCC_NO_COMMON_BLOCKS: 'YES',
    IPHONEOS_DEPLOYMENT_TARGET: '17.0',
    LOCALIZATION_PREFERS_STRING_CATALOGS: 'YES',
    SDKROOT: 'iphoneos',
    SUPPORTED_PLATFORMS: 'iphoneos iphonesimulator',
    SUPPORTS_MACCATALYST: 'NO',
    SWIFT_EMIT_LOC_STRINGS: 'YES',
    SWIFT_VERSION: '6.0',
}, {
    DEBUG_INFORMATION_FORMAT: 'dwarf',
    ENABLE_TESTABILITY: 'YES',
    GCC_OPTIMIZATION_LEVEL: '0',
    ONLY_ACTIVE_ARCH: 'YES',
    SWIFT_ACTIVE_COMPILATION_CONDITIONS: 'DEBUG',
    SWIFT_OPTIMIZATION_LEVEL: '-Onone',
}, {
    DEBUG_INFORMATION_FORMAT: 'dwarf-with-dsym',
    SWIFT_COMPILATION_MODE: 'wholemodule',
    VALIDATE_PRODUCT: 'YES',
});
const target = {
    // No team: the simulator needs none, and signing for a device is the owner's step.
    CODE_SIGN_STYLE: 'Automatic',
    'CODE_SIGN_IDENTITY[sdk=iphonesimulator*]': '-',
    CURRENT_PROJECT_VERSION: BUILD,
    GENERATE_INFOPLIST_FILE: 'YES',
    MARKETING_VERSION: VERSION,
    PRODUCT_NAME: '$(TARGET_NAME)',
    TARGETED_DEVICE_FAMILY: '1',
};

// ── Targets ──────────────────────────────────────────────────────────────────
const phase = (owner, isa, files = [], extra = {}) =>
    add(`${isa} ${owner} ${extra.name ?? ''}`, isa, { buildActionMask: '2147483647', ...extra, files, runOnlyForDeploymentPostprocessing: '0' });
const packageProduct = (owner) => add(`MoneyCore for ${owner}`, 'XCSwiftPackageProductDependency', { package: core, productName: 'MoneyCore' });
const projectId = id('project');
const dependency = (owner, on) => add(`${owner} needs ${on}`, 'PBXTargetDependency', {
    target: id(`target ${on}`),
    targetProxy: add(`${owner} proxy ${on}`, 'PBXContainerItemProxy', {
        containerPortal: projectId, proxyType: '1', remoteGlobalIDString: id(`target ${on}`), remoteInfo: on,
    }),
});
function makeTarget({ name, type, product: productRef, inFolders, linksCore, needs = [], embeds = [], settings }) {
    const cores = linksCore ? [packageProduct(name)] : [];
    const phases = [
        phase(name, 'PBXSourcesBuildPhase'),
        phase(name, 'PBXFrameworksBuildPhase', cores.map((c) => add(`link MoneyCore ${name}`, 'PBXBuildFile', { productRef: c }))),
        phase(name, 'PBXResourcesBuildPhase'),
    ];
    if (embeds.length) {
        phases.push(phase(name, 'PBXCopyFilesBuildPhase', embeds.map((e) => add(`embed ${e}`, 'PBXBuildFile', {
            fileRef: e, settings: { ATTRIBUTES: ['RemoveHeadersOnCopy'] },
        })), { dstPath: '', dstSubfolderSpec: '13', name: 'Embed Foundation Extensions' }));
    }
    return add(`target ${name}`, 'PBXNativeTarget', {
        buildConfigurationList: configurations(name, { ...target, ...settings }),
        buildPhases: phases,
        buildRules: [],
        dependencies: needs.map((n) => dependency(name, n)),
        fileSystemSynchronizedGroups: inFolders.map((f) => folders[f]),
        name,
        packageProductDependencies: cores,
        productName: name,
        productReference: productRef,
        productType: type,
    });
}

const targets = [
    makeTarget({
        name: 'Sip', type: 'com.apple.product-type.application', product: products.app, inFolders: ['App', 'Shared'], linksCore: true,
        needs: ['SipWidgets'], embeds: [products.widgets],
        settings: {
            ASSETCATALOG_COMPILER_APPICON_NAME: 'AppIcon',
            ASSETCATALOG_COMPILER_GLOBAL_ACCENT_COLOR_NAME: 'AccentColor',
            CODE_SIGN_ENTITLEMENTS: 'Config/Sip.entitlements',
            INFOPLIST_KEY_CFBundleDisplayName: 'Bütçem Evde',
            INFOPLIST_KEY_ITSAppUsesNonExemptEncryption: 'NO',
            INFOPLIST_KEY_LSApplicationCategoryType: 'public.app-category.finance',
            INFOPLIST_KEY_NSFaceIDUsageDescription: "Bütçem Evde'yi yalnızca sen açabilesin diye.",
            INFOPLIST_KEY_UIApplicationSceneManifest_Generation: 'YES',
            INFOPLIST_KEY_UILaunchScreen_Generation: 'YES',
            INFOPLIST_KEY_UISupportedInterfaceOrientations: 'UIInterfaceOrientationPortrait',
            LD_RUNPATH_SEARCH_PATHS: '$(inherited) @executable_path/Frameworks',
            PRODUCT_BUNDLE_IDENTIFIER: BUNDLE,
        },
    }),
    makeTarget({
        name: 'SipWidgets', type: 'com.apple.product-type.app-extension', product: products.widgets, inFolders: ['Widgets', 'Shared'], linksCore: true,
        settings: {
            ASSETCATALOG_COMPILER_GLOBAL_ACCENT_COLOR_NAME: 'AccentColor',
            APPLICATION_EXTENSION_API_ONLY: 'YES',
            CODE_SIGN_ENTITLEMENTS: 'Config/SipWidgets.entitlements',
            INFOPLIST_FILE: 'Config/SipWidgets-Info.plist',
            INFOPLIST_KEY_CFBundleDisplayName: 'Bütçem Evde',
            LD_RUNPATH_SEARCH_PATHS: '$(inherited) @executable_path/Frameworks @executable_path/../../Frameworks',
            PRODUCT_BUNDLE_IDENTIFIER: `${BUNDLE}.widgets`,
            SKIP_INSTALL: 'YES',
        },
    }),
    makeTarget({
        name: 'SipTests', type: 'com.apple.product-type.bundle.unit-test', product: products.tests, inFolders: ['AppTests'], linksCore: true, needs: ['Sip'],
        settings: {
            BUNDLE_LOADER: '$(TEST_HOST)',
            PRODUCT_BUNDLE_IDENTIFIER: `${BUNDLE}.tests`,
            TEST_HOST: '$(BUILT_PRODUCTS_DIR)/Sip.app/$(BUNDLE_EXECUTABLE_FOLDER_PATH)/Sip',
        },
    }),
    makeTarget({
        name: 'SipUITests', type: 'com.apple.product-type.bundle.ui-testing', product: products.uitests, inFolders: ['UITests'], linksCore: false, needs: ['Sip'],
        settings: { PRODUCT_BUNDLE_IDENTIFIER: `${BUNDLE}.uitests`, TEST_TARGET_NAME: 'Sip' },
    }),
];

add('project', 'PBXProject', {
    attributes: {
        BuildIndependentTargetsInParallel: '1',
        LastSwiftUpdateCheck: '2700',
        LastUpgradeCheck: '2700',
        TargetAttributes: { [id('target SipTests')]: { TestTargetID: id('target Sip') }, [id('target SipUITests')]: { TestTargetID: id('target Sip') } },
    },
    buildConfigurationList: projectConfigs,
    developmentRegion: 'tr',
    hasScannedForEncodings: '0',
    knownRegions: ['tr', 'Base'],
    mainGroup,
    minimizedProjectReferenceProxies: '1',
    packageReferences: [core],
    preferredProjectObjectVersion: '77',
    productRefGroup: productsGroup,
    projectDirPath: '',
    projectRoot: '',
    targets,
});

// ── Write or check ───────────────────────────────────────────────────────────
objects.sort((a, b) => (a.isa === b.isa ? (a.name < b.name ? -1 : 1) : a.isa < b.isa ? -1 : 1));
const seen = new Set();
for (const o of objects) {
    if (seen.has(o.id)) throw new Error(`two objects share the id of "${o.name}"`);
    seen.add(o.id);
}
const pbxproj = `// !$*UTF8*$!
{
	archiveVersion = 1;
	classes = {
	};
	objectVersion = 77;
	objects = {
${objects.map((o) => `\t\t${o.id} /* ${o.name.replace(/\*\//g, '')} */ = ${render({ isa: o.isa, ...o.fields }, 2)};\n`).join('')}	};
	rootObject = ${projectId};
}
`;

const reference = (name, buildable) => `<BuildableReference
               BuildableIdentifier = "primary"
               BlueprintIdentifier = "${id(`target ${name}`)}"
               BuildableName = "${buildable}"
               BlueprintName = "${name}"
               ReferencedContainer = "container:Sip.xcodeproj">
            </BuildableReference>`;
const scheme = `<?xml version="1.0" encoding="UTF-8"?>
<Scheme LastUpgradeVersion = "2700" version = "1.7">
   <BuildAction parallelizeBuildables = "YES" buildImplicitDependencies = "YES">
      <BuildActionEntries>
         <BuildActionEntry buildForTesting = "YES" buildForRunning = "YES" buildForProfiling = "YES" buildForArchiving = "YES" buildForAnalyzing = "YES">
            ${reference('Sip', 'Sip.app')}
         </BuildActionEntry>
      </BuildActionEntries>
   </BuildAction>
   <TestAction buildConfiguration = "Debug" selectedDebuggerIdentifier = "" selectedLauncherIdentifier = "Xcode.IDEFoundation.Launcher.PosixSpawn" shouldUseLaunchSchemeArgsEnv = "YES">
      <Testables>
         <TestableReference skipped = "NO">
            ${reference('SipTests', 'SipTests.xctest')}
         </TestableReference>
         <TestableReference skipped = "NO">
            ${reference('SipUITests', 'SipUITests.xctest')}
         </TestableReference>
      </Testables>
   </TestAction>
   <LaunchAction buildConfiguration = "Debug" selectedDebuggerIdentifier = "Xcode.DebuggerFoundation.Debugger.LLDB" selectedLauncherIdentifier = "Xcode.DebuggerFoundation.Launcher.LLDB" launchStyle = "0" useCustomWorkingDirectory = "NO" ignoresPersistentStateOnLaunch = "NO" debugDocumentVersioning = "YES" debugServiceExtension = "internal" allowLocationSimulation = "NO">
      <BuildableProductRunnable runnableDebuggingMode = "0">
            ${reference('Sip', 'Sip.app')}
      </BuildableProductRunnable>
   </LaunchAction>
   <ProfileAction buildConfiguration = "Release" shouldUseLaunchSchemeArgsEnv = "YES" savedToolIdentifier = "" useCustomWorkingDirectory = "NO" debugDocumentVersioning = "YES">
      <BuildableProductRunnable runnableDebuggingMode = "0">
            ${reference('Sip', 'Sip.app')}
      </BuildableProductRunnable>
   </ProfileAction>
   <AnalyzeAction buildConfiguration = "Debug"/>
   <ArchiveAction buildConfiguration = "Release" revealArchiveInOrganizer = "YES"/>
</Scheme>
`;

let stale = 0;
for (const [file, text] of [
    ['Sip.xcodeproj/project.pbxproj', pbxproj],
    ['Sip.xcodeproj/xcshareddata/xcschemes/Sip.xcscheme', scheme],
]) {
    const abs = path.join(ROOT, file);
    const now = fs.existsSync(abs) ? fs.readFileSync(abs, 'utf8').replace(/\r\n/g, '\n') : null;
    if (now === text) continue;
    if (WRITE) {
        fs.mkdirSync(path.dirname(abs), { recursive: true });
        fs.writeFileSync(abs, text);
        console.log(`wrote ${file}`);
    } else {
        stale++;
        console.log(`✖ ${file} is out of date: run node scripts/xcode/project.mjs --write`);
    }
}
if (stale) process.exit(1);
console.log(`✔ project: ${targets.length} targets, ${objects.length} objects`);
