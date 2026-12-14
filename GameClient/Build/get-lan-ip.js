const os = require('node:os');
const readline = require('node:readline');

// Write only the selected IPv4 address to stdout so build scripts can capture it.
function selectLanIp() {
    const candidates = new Map();
    for (const [name, addresses] of Object.entries(os.networkInterfaces())) {
        for (const { family, internal, address } of addresses) {
            if (family !== 'IPv4' || internal) continue;
            if (/^(?:10\.|172\.(?:1[6-9]|2\d|3[01])\.|192\.168\.)/.test(address)) {
                candidates.set(address, name);
            }
        }
    }

    const ips = [...candidates.keys()];
    if (ips.length === 0) {
        console.error('未找到局域网 IPv4 地址。');
        return;
    }
    if (ips.length === 1) {
        console.log(ips[0]);
        return;
    }

    console.error('检测到多个局域网地址，请选择 GameService 所在的网卡。');
    ips.forEach((ip, i) => console.error(`  ${i + 1}. ${ip} (${candidates.get(ip)})`));
    if (!process.stdin.isTTY) {
        console.error('非交互构建跳过选择，可通过 GAME_SERVICE_URL 指定服务地址。');
        return;
    }

    const rl = readline.createInterface({ input: process.stdin, output: process.stderr });
    rl.setPrompt('输入序号，回车使用平台默认地址 > ');
    rl.prompt();
    rl.on('line', (line) => {
        const choice = line.trim();
        if (choice === '') {
            rl.close();
        } else if (/^\d+$/.test(choice) && ips[Number(choice) - 1]) {
            console.log(ips[Number(choice) - 1]);
            rl.close();
        } else {
            rl.prompt();
        }
    });
}

selectLanIp();
