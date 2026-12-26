const assert = require('node:assert/strict');
const { test } = require('node:test');
const { once } = require('node:events');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const https = require('node:https');
const { X509Certificate } = require('node:crypto');
const { issueCertificate, loadTls } = require('./lan-tls');
const StaticServer = require('./static-server');

function fixture(t) {
    const home = fs.mkdtempSync(path.join(os.tmpdir(), 'gamehub-home-'));
    t.after(() => fs.rmSync(home, { recursive: true, force: true }));
    return path.join(home, '.sakuragame', 'gamehub-tls');
}

function get(port, ca, url) {
    return new Promise((resolve, reject) => {
        https.get({ hostname: '127.0.0.1', port, ca, path: url, agent: false }, res => {
            const chunks = [];
            res.on('data', chunk => chunks.push(chunk));
            res.on('end', () => resolve({ status: res.statusCode, text: Buffer.concat(chunks).toString() }));
        }).on('error', reject);
    });
}

test('LAN renewal updates IP SANs, keeps the trusted root and protects private files', t => {
    const dir = fixture(t);
    assert.equal(loadTls(dir), null);
    for (const addresses of [[], ['8.8.8.8'], ['192.168.0.1,DNS:example.org']]) {
        assert.throws(() => issueCertificate(addresses, dir), /private LAN/);
    }
    const first = issueCertificate(['192.168.50.38'], dir);
    const root = new X509Certificate(fs.readFileSync(first.ca));
    const old = new X509Certificate(loadTls(dir).cert);
    assert.ok(old.checkIP('192.168.50.38') && old.checkIP('127.0.0.1') && old.checkHost('localhost'));
    assert.equal(old.checkIP('192.168.50.39'), undefined);
    const next = issueCertificate(['192.168.50.39'], dir);
    const renewed = new X509Certificate(loadTls(dir).cert);
    assert.equal(next.fingerprint, first.fingerprint);
    assert.ok(renewed.checkIP('192.168.50.39') && renewed.verify(root.publicKey));
    assert.equal(renewed.checkIP('192.168.50.38'), undefined);
    assert.doesNotMatch(fs.readFileSync(first.ca, 'utf8'), /PRIVATE/);
    if (process.platform !== 'win32') {
        for (const name of ['ca.key', 'server.pem']) assert.equal(fs.statSync(path.join(dir, name)).mode & 0o077, 0);
    }
    fs.unlinkSync(path.join(dir, 'ca.key'));
    assert.throws(() => issueCertificate(['192.168.50.38'], dir), /Incomplete/);
});

test('the portal serves HTTP and verified HTTPS together and can select either alone', async t => {
    const dir = fixture(t);
    const app = { portal: true, port: 0, httpsPort: 0, index: 'index.html', openbrowser: false };
    const start = options => new StaticServer(options).start(dir);
    assert.throws(() => start(app), /Missing GameHub certificate/);
    const { ca } = issueCertificate(['10.0.0.1'], dir);
    const trusted = fs.readFileSync(ca);
    const servers = start(app);
    t.after(() => {
        for (const server of servers) {
            server.closeAllConnections();
            server.close();
        }
    });
    await Promise.all(servers.map(server => once(server, 'listening')));
    const [secure, plain] = servers.map(server => server.address().port);
    const resource = '/_portal/webgpu.html';
    const response = await get(secure, trusted, resource);
    assert.equal(response.status, 200);
    assert.match(response.text, /requestDevice/);
    assert.equal((await get(secure, trusted, '/')).status, 200);
    assert.equal(await (await fetch('http://127.0.0.1:' + plain + resource)).text(), response.text);
    await assert.rejects(get(secure, [], '/'), /certificate|issuer/i);
    assert.throws(() => start({ ...app, port: 9443, httpsPort: 9443 }), /different ports/);
    for (const mode of ['https', 'httpOnly']) {
        const selected = start({ ...app, httpsPort: undefined, [mode]: true });
        servers.push(...selected);
        assert.equal(selected.length, 1);
        await once(selected[0], 'listening');
        assert.equal(selected[0] instanceof https.Server, mode === 'https');
    }
});
