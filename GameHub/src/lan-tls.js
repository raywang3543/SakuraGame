const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { isIPv4 } = require('node:net');
const { X509Certificate, randomBytes } = require('node:crypto');
const { execFileSync } = require('node:child_process');

const directory = path.join(os.homedir(), '.sakuragame', 'gamehub-tls');
const publicName = 'GameHub-CA.crt';

function isLanIp(ip) {
    return isIPv4(ip) && /^(10\.|172\.(1[6-9]|2\d|3[01])\.|192\.168\.)/.test(ip);
}

function lanAddresses() {
    return [...new Set(Object.values(os.networkInterfaces()).flat()
        .map(entry => entry.address).filter(isLanIp))];
}

// Only the setup command needs OpenSSL or access to the signing key.
function issueCertificate(addresses, dir = directory) {
    if (!addresses.length || !addresses.every(isLanIp)) {
        throw new Error('Specify a private LAN IPv4 address, e.g. npm run https:setup -- 192.168.1.10');
    }
    fs.mkdirSync(dir, { recursive: true, mode: 0o700 });
    if (process.platform !== 'win32' && (fs.statSync(dir).mode & 0o077)) {
        throw new Error(`Restrict access to the certificate directory first: ${dir}`);
    }
    const ca = path.join(dir, publicName);
    const key = path.join(dir, 'ca.key');
    if (fs.existsSync(ca) !== fs.existsSync(key)) {
        throw new Error('Incomplete GameHub CA. Restore the original certificate and key before reissuing.');
    }
    const work = fs.mkdtempSync(path.join(dir, 'issue-'));
    const file = name => path.join(work, name);
    const openssl = (...args) => execFileSync('openssl', args, { cwd: work, stdio: ['ignore', 'pipe', 'pipe'] });
    try {
        if (!fs.existsSync(ca)) {
            openssl('req', '-newkey', 'rsa:3072', '-nodes', '-x509', '-sha256', '-days', '3650',
                '-subj', '/CN=SakuraGame GameHub LAN CA', '-keyout', 'ca.key', '-out', publicName,
                '-addext', 'basicConstraints=critical,CA:TRUE,pathlen:0',
                '-addext', 'keyUsage=critical,keyCertSign,cRLSign');
            // Never overwrite a root already trusted by other devices.
            fs.copyFileSync(file('ca.key'), key, fs.constants.COPYFILE_EXCL);
            fs.copyFileSync(file(publicName), ca, fs.constants.COPYFILE_EXCL);
        }
        const names = ['DNS:localhost', 'IP:127.0.0.1', 'IP:::1', ...addresses.map(ip => 'IP:' + ip)];
        fs.writeFileSync(file('server.ext'), [
            'basicConstraints=critical,CA:FALSE', 'extendedKeyUsage=serverAuth',
            'keyUsage=critical,digitalSignature,keyEncipherment',
            'subjectAltName=' + names.join(','), '',
        ].join('\n'));
        openssl('req', '-new', '-newkey', 'rsa:2048', '-nodes', '-subj', '/CN=GameHub LAN',
            '-keyout', 'server.key', '-out', 'server.csr');
        openssl('x509', '-req', '-in', 'server.csr', '-CA', ca, '-CAkey', key,
            '-set_serial', '0x' + randomBytes(16).toString('hex'), '-days', '365', '-sha256',
            '-extfile', 'server.ext', '-out', 'server.crt');
        openssl('verify', '-purpose', 'sslserver', '-CAfile', ca, 'server.crt');
        // Publish a complete pair in one rename, even during renewal.
        fs.writeFileSync(file('server.pem'), Buffer.concat([
            fs.readFileSync(file('server.crt')), fs.readFileSync(file('server.key')),
        ]), { mode: 0o600 });
        fs.renameSync(file('server.pem'), path.join(dir, 'server.pem'));
        return { ca, fingerprint: new X509Certificate(fs.readFileSync(ca)).fingerprint256 };
    } finally {
        fs.rmSync(work, { recursive: true, force: true });
    }
}

function loadTls(dir = directory) {
    const pem = path.join(dir, 'server.pem');
    if (!fs.existsSync(pem)) return null;
    const pair = fs.readFileSync(pem);
    const certificate = new X509Certificate(pair);
    if (Date.parse(certificate.validTo) <= Date.now() || Date.parse(certificate.validFrom) > Date.now()) {
        throw new Error('GameHub certificate is outside its validity period. Check the clock and run npm run https:setup.');
    }
    return { cert: pair, key: pair, minVersion: 'TLSv1.2' };
}

if (require.main === module) {
    try {
        const ips = process.argv.length > 2 ? process.argv.slice(2) : lanAddresses();
        const { ca, fingerprint } = issueCertificate(ips);
        console.log('GameHub HTTPS ready for', ips.join(', '), 'and localhost. Restart GameHub.');
        console.log('Share only this public certificate over a trusted channel:', ca);
        console.log('CA SHA-256:', fingerprint);
    } catch (error) {
        console.error(error.code === 'ENOENT' && error.path === 'openssl'
            ? 'Install OpenSSL 3 or later and add openssl to PATH.' : error.message);
        process.exitCode = 1;
    }
}

module.exports = { issueCertificate, loadTls, lanAddresses };
