const StaticServer = require('../src/static-server');

const options = require('yargs')
    .option('p', { alias: 'port',  describe: '设置服务启动的端口号', type: 'number' })
    .option('i', { alias: 'index', describe: '设置默认打开的主页', type: 'string' })
    .option('c', { alias: 'charset', describe: '设置文件的默认字符集', type: 'string' })
    .option('o', { alias: 'openindex', describe: '是否打开默认页面', type: 'boolean' })
    .option('h', { alias: 'https', describe: '仅使用 HTTPS，端口由 -p 指定', type: 'boolean' })
    .option('http-only', { describe: '仅使用 HTTP', type: 'boolean' })
    .option('https-port', { describe: '双协议模式下的 HTTPS 端口', type: 'number' })
    .option('cors', { describe: '是否开启文件跨域', type: 'boolean' })
    .option('openbrowser', { describe: '是否默认打开浏览器', type: 'boolean' })
    .option('portal', { describe: '在根目录显示可扩展游戏库', type: 'boolean', default: false })

    // 默认参数
    .default('openbrowser', true)
    .default('port', 9000)
    .default('index', 'index.html')
    .default('openindex', 'index.html')
    .default('charset', 'UTF-8')
  
    .help()
    .alias('?', 'help')

    .argv;

try {
    new StaticServer(options).start();
} catch (error) {
    console.error(error.message);
    process.exitCode = 1;
}
