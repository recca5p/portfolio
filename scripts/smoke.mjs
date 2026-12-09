// smoke.mjs: serves dist/ with a tiny static HTTP server on a free
// localhost port, fetches the key routes (/en/, /vi/, both project
// archives, /404.html, /robots.txt, and the CV PDF), and asserts HTTP
// 200 (404.html may be 200 or 404), non-empty bodies, a <title> on HTML
// pages, and %PDF headers on the CV and every PDF in public/certs/.
// Prints a final RESULT smoke line and exits non-zero on any failure.
import { createServer } from 'node:http';
import { existsSync, readFileSync, readdirSync } from 'node:fs';
import { extname, join, resolve, sep } from 'node:path';
import { fileURLToPath } from 'node:url';

const root = resolve(fileURLToPath(new URL('../dist/', import.meta.url)));
const certsDir = fileURLToPath(new URL('../public/certs/', import.meta.url));
const failures = [];

const types = {
  '.html': 'text/html',
  '.css': 'text/css',
  '.js': 'text/javascript',
  '.svg': 'image/svg+xml',
  '.png': 'image/png',
  '.jpg': 'image/jpeg',
  '.jpeg': 'image/jpeg',
  '.woff2': 'font/woff2',
  '.pdf': 'application/pdf',
  '.xml': 'application/xml',
  '.txt': 'text/plain',
  '.ico': 'image/x-icon',
};

const isPdf = (buffer) => buffer.subarray(0, 5).toString() === '%PDF-';

const server = createServer((request, response) => {
  let pathname;
  try {
    pathname = decodeURIComponent(new URL(request.url ?? '/', 'http://127.0.0.1').pathname);
  } catch {
    response.writeHead(400, { 'content-type': 'text/plain' });
    response.end('bad request');
    return;
  }
  if (pathname.endsWith('/')) {
    pathname += 'index.html';
  }
  const file = resolve(join(root, `.${pathname}`));
  if (file !== root && !file.startsWith(root + sep)) {
    response.writeHead(403, { 'content-type': 'text/plain' });
    response.end('forbidden');
    return;
  }
  try {
    const body = readFileSync(file);
    response.writeHead(200, {
      'content-type': types[extname(file)] ?? 'application/octet-stream',
    });
    response.end(body);
  } catch {
    try {
      const missing = readFileSync(join(root, '404.html'));
      response.writeHead(404, { 'content-type': 'text/html' });
      response.end(missing);
    } catch {
      response.writeHead(404, { 'content-type': 'text/plain' });
      response.end('not found');
    }
  }
});

await new Promise((resolveListen) => server.listen(0, '127.0.0.1', resolveListen));
const address = server.address();
const base = `http://127.0.0.1:${address.port}`;

const urls = [
  { path: '/en/', kind: 'html' },
  { path: '/vi/', kind: 'html' },
  { path: '/en/projects/', kind: 'html' },
  { path: '/vi/projects/', kind: 'html' },
  { path: '/404.html', kind: 'html404' },
  { path: '/robots.txt', kind: 'text' },
  { path: '/cv/Tan-Phat-Vo-CV.pdf', kind: 'pdf' },
];

let ok = 0;
for (const entry of urls) {
  const problems = [];
  if (entry.kind === 'html404' && !existsSync(join(root, '404.html'))) {
    problems.push('dist/404.html does not exist');
  }
  try {
    const response = await fetch(`${base}${entry.path}`);
    const body = Buffer.from(await response.arrayBuffer());
    if (entry.kind === 'html404') {
      if (response.status !== 200 && response.status !== 404) {
        problems.push(`HTTP ${response.status}, expected 200 or 404`);
      }
    } else if (response.status !== 200) {
      problems.push(`HTTP ${response.status}, expected 200`);
    }
    if (body.length === 0) {
      problems.push('empty body');
    }
    if (entry.kind === 'html' || entry.kind === 'html404') {
      const text = body.toString('utf8');
      const title = text.match(/<title>([\s\S]*?)<\/title>/i)?.[1]?.trim() ?? '';
      if (!title) {
        problems.push('missing or empty <title>');
      }
    }
    if (entry.kind === 'pdf' && !isPdf(body)) {
      problems.push('body does not start with %PDF-');
    }
  } catch (error) {
    problems.push(`fetch failed: ${error.message}`);
  }
  if (problems.length === 0) {
    ok += 1;
  } else {
    for (const problem of problems) {
      failures.push(`${entry.path}: ${problem}`);
    }
  }
}

let certFailures = 0;
if (!existsSync(certsDir)) {
  failures.push('public/certs/: directory is missing');
  certFailures += 1;
} else {
  const certs = readdirSync(certsDir).filter((name) => name.endsWith('.pdf'));
  for (const name of certs) {
    const body = readFileSync(join(certsDir, name));
    if (!isPdf(body)) {
      failures.push(`public/certs/${name}: does not start with %PDF-`);
      certFailures += 1;
    }
  }
}
ok = Math.max(0, ok - certFailures);

server.closeAllConnections();
await new Promise((resolveClose) => server.close(resolveClose));

for (const failure of failures) {
  console.log(`FAIL: ${failure}`);
}
console.log(`RESULT smoke: urls=${urls.length} ok=${ok}`);
if (failures.length > 0) {
  process.exitCode = 1;
}
