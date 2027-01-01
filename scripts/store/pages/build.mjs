#!/usr/bin/env node
/**
 * build.mjs: the privacy page and the support page, made from the same texts as the app.
 *
 *   node scripts/store/pages/build.mjs           check what is committed (CI)
 *   node scripts/store/pages/build.mjs --write   write it
 *
 * Contract
 *   in : store/legal/privacy-policy.tr.md (the app shows the same text, a test compares them) and support.tr.md;
 *        the wordmark, the icon and two scenes from brand/; colours from scripts/design/tokens.mjs.
 *   out: store/pages/, exactly what the branch gh-pages serves:
 *        index.html, gizlilik/index.html, destek/index.html, 404.html, ikon.png, gabarito.woff2, OFL.txt, .nojekyll
 *   Errors: a file that is missing, changed or left over; anything a page would fetch from another address; a script.
 *   Nothing is published here. The pages set no cookie and load nothing from elsewhere; their
 *   Content-Security-Policy makes the browser refuse it. GitHub, which serves them, logs visitors' addresses, so every
 *   page says that under its text. The policy itself is about the app and stays letter for letter the app's.
 */
import fs from 'node:fs';
import path from 'node:path';
import { ROOT, TOKENS } from '../../design/tokens.mjs';
import { NAME } from '../../brand/name.mjs';

const WRITE = process.argv.includes('--write');
const OUT = path.join(ROOT, 'store', 'pages'), HERE = path.join(ROOT, 'scripts', 'store', 'pages');
const read = (...p) => fs.readFileSync(path.join(ROOT, ...p), 'utf8').replace(/\r\n/g, '\n');
const errors = [];

const escape = (t) => t.replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;');
const inline = (t) => escape(t).replace(/\*\*(.+?)\*\*/g, '<strong>$1</strong>').replace(/[\w.+-]+@[\w-]+\.[\w.]*\w/g, '<a href="mailto:$&">$&</a>');
/** The few signs of Markdown that the two texts use, as in the app. A paragraph that opens with a bold question is a section of its own. */
function html(markdown) {
    let out = '', list = false;
    for (const line of markdown.split('\n').filter(Boolean)) {
        const point = line.startsWith('- '), question = /^\*\*([^*]+[.?])\*\* (.+)$/.exec(line);
        if (point !== list) { out += point ? '<ul>\n' : '</ul>\n'; list = point; }
        if (line.startsWith('# ')) out += `<h1>${inline(line.slice(2))}</h1>\n`;
        else if (line.startsWith('## ')) out += `<h2>${inline(line.slice(3))}</h2>\n`;
        else if (point) out += `<li>${inline(line.slice(2))}</li>\n`;
        else if (question) out += `<h2>${inline(question[1].replace(/\.$/, ''))}</h2>\n<p>${inline(question[2])}</p>\n`;
        else if (line.startsWith('Yürürlük tarihi')) out += `<p class="quiet">${inline(line).replace(/(?<=Yayımlayan: ).+|(?<=tarihi: )[^·]+(?= ·)/g, (name) => name.replace(/ /g, '&nbsp;'))}</p>\n`;
        else if (line.startsWith('**Kısaca:**')) out += `<p class="short">${inline(line)}</p>\n`;
        else out += `<p>${inline(line)}</p>\n`;
    }
    return out + (list ? '</ul>\n' : '');
}

const svg = (...p) => read(...p).trim().replace(/<\?xml[^>]*>\s*/, '').replace(/<!--[\s\S]*?-->\s*/g, '').replace('<svg ', '<svg aria-hidden="true" focusable="false" ');
/** The wordmark in one colour, so that it follows the text's. */
const wordmark = svg('brand', 'source', 'wordmark-single.svg').replace(/(fill|stroke)="#[0-9A-Fa-f]{6}"/g, '$1="currentColor"');
const scene = (name) => svg('brand', 'art', `sahne-${name}.svg`).replace(/ width="240" height="160"/, '');

const t = (name, mode) => TOKENS[name][mode];
const css = `
@font-face{font-family:Gabarito;src:url(BASEgabarito.woff2) format("woff2");font-weight:600;font-display:swap}
:root{color-scheme:light dark;--page:#fff;--text:#1c1c1e;--quiet:${t('ikincil', 'light')};--head:${t('derin', 'light')};--link:${t('gol', 'light')};--edge:#d8dcdd}
@media(prefers-color-scheme:dark){:root{--page:#000;--text:#f2f2f7;--quiet:#a5a5ac;--head:${t('kum', 'dark')};--link:${t('gol', 'dark')};--edge:#38383a}}
*{box-sizing:border-box}
html{-webkit-text-size-adjust:100%;text-size-adjust:100%}
body{margin:0;background:var(--page);color:var(--text);font:1.0625rem/1.55 -apple-system,system-ui,"Segoe UI",Roboto,sans-serif}
header,main,footer{max-width:42rem;margin:0 auto;padding:0 1.25rem}
header{display:flex;flex-wrap:wrap;align-items:center;justify-content:space-between;gap:0 1.5rem;padding-top:1rem}
.mark{display:inline-flex;align-items:center;min-height:44px;color:var(--head)}.mark svg{height:1.9rem;width:auto;display:block}
nav{display:flex;gap:1.25rem}nav a{display:inline-flex;align-items:center;min-height:44px;text-decoration:none}nav a[aria-current]{color:var(--text);font-weight:600}
.scene{margin:.75rem 0 1.25rem}.scene svg{width:min(17rem,80%);height:auto;display:block;margin:0 auto}
h1,h2{font-family:Gabarito,-apple-system,system-ui,sans-serif;font-weight:600;color:var(--head);line-height:1.2;text-wrap:balance}
h1{font-size:2rem;margin:0 0 .5rem}h2{font-size:1.35rem;margin:2rem 0 .4rem}
p{margin:0 0 .9rem}ul{margin:0 0 .9rem;padding-left:1.2rem}li{margin:0 0 .6rem}li::marker{color:var(--link)}
.quiet,footer{color:var(--quiet);font-size:.9375rem}.short{font-size:1.15rem;margin:1.25rem 0}
a{color:var(--link);text-underline-offset:.15em;overflow-wrap:anywhere}a:focus-visible{outline:3px solid var(--link);outline-offset:3px;border-radius:4px}
.cards{display:grid;gap:.75rem;padding:0;margin:1.5rem 0;list-style:none}.cards li{margin:0}.cards a{display:block;border:1px solid var(--edge);border-radius:16px;padding:1rem 1.1rem;text-decoration:none}.cards strong{display:block;font:600 1.2rem/1.3 Gabarito,-apple-system,system-ui,sans-serif}.cards span{color:var(--quiet)}
footer{border-top:1px solid var(--edge);margin-top:2.5rem;padding-top:1rem;padding-bottom:2.5rem}
`.trim();

const HOST = `Bu sayfada çerez ya da izleyici yoktur. Sayfayı GitHub sunar; GitHub, güvenlik için ziyaretçilerin IP adresini kaydeder (<a href="https://docs.github.com/en/pages/getting-started-with-github-pages/what-is-github-pages#data-collection">GitHub'ın açıklaması</a>).`;
function page({ title, about, body, picture, here, base }) {
    const link = (to, name) => `<a href="${base}${to}/"${here === to ? ' aria-current="page"' : ''}>${name}</a>`;
    return `<!DOCTYPE html>
<html lang="tr">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<meta http-equiv="Content-Security-Policy" content="default-src 'none'; style-src 'unsafe-inline'; img-src 'self'; font-src 'self'; base-uri 'none'; form-action 'none'">
<meta name="referrer" content="no-referrer">
<title>${title}</title>
<meta name="description" content="${about}">
<link rel="icon" type="image/png" href="${base}ikon.png">
<style>${css.replace('BASE', base)}</style>
</head>
<body>
<header>
<a class="mark" href="${base || './'}" aria-label="${NAME}">${wordmark}</a>
<nav aria-label="Sayfalar">${link('gizlilik', 'Gizlilik')}${link('destek', 'Destek')}</nav>
</header>
<main>
<div class="scene">${scene(picture)}</div>
${body.trim()}
</main>
<footer><p>${HOST}</p></footer>
</body>
</html>
`;
}

const policy = read('store', 'legal', 'privacy-policy.tr.md'), support = read('store', 'legal', 'support.tr.md');
const SITE = '/butcem-evde/';
const files = {
    'gizlilik/index.html': page({ title: `Gizlilik politikası · ${NAME}`, about: `${NAME} senden hiçbir bilgi toplamaz. Yazdıkların telefonunda kalır.`, body: html(policy), picture: 'kilitli', here: 'gizlilik', base: '../' }),
    'destek/index.html': page({ title: `Destek · ${NAME}`, about: `${NAME} için sık sorulan sorular ve destek adresi.`, body: html(support), picture: 'ev', here: 'destek', base: '../' }),
    'index.html': page({
        title: NAME, about: `${NAME}: gelir, gider, yatırım ve hedef defteri. Gizlilik ve destek.`, picture: 'ev', here: '', base: '',
        body: `<h1>${NAME}</h1>\n<p>Evinin gelirini, giderini, borçlarını ve hedefini kendi telefonunda tuttuğun bir defter.</p>\n<ul class="cards">\n<li><a href="gizlilik/"><strong>Gizlilik politikası</strong><span>Yazdıkların nerede durur?</span></a></li>\n<li><a href="destek/"><strong>Destek</strong><span>Sık sorulanlar ve adresimiz</span></a></li>\n</ul>`,
    }),
    // An unknown address can lie at any depth, so its links start at the site's root.
    '404.html': page({ title: `Sayfa bulunamadı · ${NAME}`, about: 'Bu adreste bir sayfa yok.', picture: 'kilitli', here: '', base: SITE, body: `<h1>Bu adreste bir sayfa yok</h1>\n<p><a href="${SITE}gizlilik/">Gizlilik politikası</a> ya da <a href="${SITE}destek/">destek</a> sayfasına gidebilirsin.</p>` }),
    '.nojekyll': '',
    'ikon.png': fs.readFileSync(path.join(HERE, 'ikon.png')),
    'gabarito.woff2': fs.readFileSync(path.join(HERE, 'gabarito.woff2')),
    'OFL.txt': read('scripts', 'store', 'pages', 'OFL.txt'),
};

/** What a page must not hold: a script, a form, a frame, or anything that the browser fetches from another address. */
function foreign(text) {
    const found = (text.match(/<(script|iframe|form|object|embed|video|audio|img)\b/gi) ?? []).map((tag) => `holds ${tag}>`);
    for (const [, value] of text.matchAll(/(?:src|srcset|action|poster)="([^"]+)"|<link[^>]+href="(?:https?:)?\/\/[^"]+"/g)) found.push(`fetches ${value ?? 'a linked file'}`);
    for (const [, value] of text.matchAll(/url\(([^)]+)\)/g)) if (/^["']?(?:https?:)?\/\//.test(value)) found.push(`fetches ${value}`);
    if (/@import/.test(text)) found.push('imports a style');
    return found;
}
for (const planted of ['<script>1</script>', '<link rel="stylesheet" href="https://fonts.example/a.css">', '<style>a{background:url(//x.example/a.png)}</style>', '<img src="https://x.example/p.gif">']) if (!foreign(planted).length) errors.push(`the check missed ${planted}`);

const same = (a, b) => Buffer.from(a).equals(Buffer.isBuffer(b) ? b : Buffer.from(b));
for (const [name, content] of Object.entries(files)) {
    if (name.endsWith('.html')) errors.push(...foreign(content).map((f) => `${name} ${f}`));
    const file = path.join(OUT, name);
    if (WRITE) { fs.mkdirSync(path.dirname(file), { recursive: true }); fs.writeFileSync(file, content); }
    const there = fs.existsSync(file) ? fs.readFileSync(file) : null;
    if (!there || !same(typeof content === 'string' ? there.toString('utf8').replace(/\r\n/g, '\n') : there, content)) errors.push(`store/pages/${name} is ${there ? 'out of date' : 'missing'}: run build.mjs --write`);
}
for (const f of fs.readdirSync(OUT, { recursive: true, withFileTypes: true })) { const name = path.relative(OUT, path.join(f.parentPath, f.name)).replace(/\\/g, '/'); if (f.isFile() && !(name in files)) errors.push(`store/pages/${name} is left over`); }

if (errors.length) { console.log(errors.map((e) => `✖ ${e}`).join('\n')); process.exit(1); }
console.log(`✔ pages: ${Object.keys(files).length} files, the texts are the app's, and nothing is fetched from elsewhere`);
