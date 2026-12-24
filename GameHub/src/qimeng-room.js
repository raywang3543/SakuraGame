// The browser uses the same origin for its seat cookie and /coop.
// Only the private executable is trusted. Never execute files from apps/.
const { spawn } = require('node:child_process');
const { randomBytes } = require('node:crypto');
const fs = require('node:fs');
const net = require('node:net');
const path = require('node:path');

const executable = path.resolve(__dirname, '../.runtime', process.platform === 'win32' ? 'qimeng-room.exe' : 'qimeng-room');
const seat = /(?:^|;\s*)qm_seat=([A-Za-z0-9_-]{32})(?:;|$)/;

function setRoomSeat(req, res) {
    if (!seat.test(req.headers.cookie || '')) {
        const token = randomBytes(24).toString('base64url');
        res.setHeader('Set-Cookie', 'qm_seat=' + token + '; Path=/; HttpOnly; SameSite=Strict' +
            (req.socket.encrypted ? '; Secure' : ''));
    }
    res.setHeader('Cache-Control', 'no-store');
}

function attachRooms(server, root, secure) {
    const web = path.join(root, 'qimeng-puzzle');
    if (!fs.existsSync(executable)) return;
    let child, ready;

    function start() {
        if (ready) return ready;
        const args = ['--bind', '127.0.0.1', '--port', '0', '--web', web];
        if (secure) args.push('--secure');
        child = spawn(executable, args, { stdio: ['ignore', 'pipe', 'inherit'] });
        ready = new Promise((resolve, reject) => {
            const timer = setTimeout(() => child.kill(), 8000);
            let output = '';
            child.stdout.on('data', chunk => {
                output += chunk;
                const match = output.match(/127\.0\.0\.1:(\d+)\//);
                if (match) {
                    clearTimeout(timer);
                    resolve(Number(match[1]));
                    child.stdout.removeAllListeners('data');
                    child.stdout.resume();
                }
            });
            child.once('error', reject);
            child.once('close', () => {
                clearTimeout(timer);
                ready = child = null;
                reject(new Error('房间进程退出'));
            });
        });
        return ready;
    }

    server.on('upgrade', async (req, client, head) => {
        client.on('error', () => client.destroy());
        const h = req.headers;
        const id = seat.exec(h.cookie || '');
        if (req.url !== '/coop' || req.method !== 'GET' || !id ||
            h.origin !== (secure ? 'https://' : 'http://') + h.host ||
            h.upgrade?.toLowerCase() !== 'websocket' || h['sec-websocket-version'] !== '13' ||
            !/^[a-zA-Z0-9+/]{22}==$/.test(h['sec-websocket-key'] || '') ||
            !fs.existsSync(path.join(web, 'index.html'))) {
            client.end('HTTP/1.1 403 Forbidden\r\nConnection: close\r\n\r\n');
            return;
        }
        let port;
        try {
            port = await start();
        } catch (error) {
            console.error('奇梦拼图房间启动失败', error.message);
            return client.destroy();
        }
        if (client.destroyed) return;
        // Forward just the upgrade and the game seat. Other cookies stay here.
        const room = net.connect(port, '127.0.0.1');
        room.on('error', () => client.destroy());
        room.on('close', () => client.destroy());
        client.on('close', () => room.destroy());
        room.write([
            'GET /coop HTTP/1.1', 'Host: ' + h.host, 'Origin: ' + h.origin,
            'Upgrade: websocket', 'Connection: Upgrade', 'Cookie: qm_seat=' + id[1],
            'Sec-WebSocket-Version: 13', 'Sec-WebSocket-Key: ' + h['sec-websocket-key'], '', ''
        ].join('\r\n'));
        if (head.length) room.write(head);
        room.pipe(client).pipe(room);
    });
    const stop = () => child?.kill();
    const terminate = () => { stop(); process.exit(0); };
    process.once('exit', stop);
    process.once('SIGTERM', terminate);
    process.once('SIGINT', terminate);
    server.once('close', () => {
        stop();
        process.off('exit', stop);
        process.off('SIGTERM', terminate);
        process.off('SIGINT', terminate);
    });
}

module.exports = { attachRooms, setRoomSeat };
