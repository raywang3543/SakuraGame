const http = require('http');
const https = require('https');
const path = require('path');
const fs = require('fs');
const url = require('url');
const zlib = require('zlib');
const chalk = require('chalk');
const open = require("open");
const Handlebars = require('handlebars');
const { X509Certificate } = require('node:crypto');
const { loadTls, lanAddresses } = require('./lan-tls');
const mime = require('./mime');
const Template = require('./templates');
const { servePortal } = require('./portal');

const _defaultTemplate = Handlebars.compile(Template.page_dafault);
const _404TempLate = Handlebars.compile(Template.page_404);

const hasTrailingSlash = url => url[url.length - 1] === '/';

class StaticServer {
    constructor(options) {
        this.root = fs.realpathSync(process.cwd());
        this.port = options.port;
        this.indexPage = options.index;
        this.openIndexPage = options.openindex;
        this.openBrowser = options.openbrowser;
        this.portal = options.portal === true;
        this.charset = options.charset;
        this.cors = options.cors;
        this.httpsOnly = options.https;
        this.httpOnly = options.httpOnly;
        this.httpsPort = options.httpsPort;
        this.zipMatch = '^\\.(css|js|html)$';
    }

    /**
     * 响应错误
     *
     * @param {*} err
     * @param {*} res
     * @returns
     * @memberof StaticServer
     */
    respondError(err, res) {
        res.writeHead(500);
        return res.end(err);        
    }

    /**
     * 响应404
     *
     * @param {*} req
     * @param {*} res
     * @memberof StaticServer
     */
    respondNotFound(req, res) {
        res.writeHead(404, {
            'Content-Type': 'text/html'
        });
        const html = _404TempLate();
        res.end(html);
    }

    respond(pathName, req, res) {
        fs.stat(pathName, (err, stat) => {
            if (err) return this.respondNotFound(req, res);
            this.responseFile(stat, pathName, req, res);
        });
    }

    /**
     * 判断是否需要解压
     *
     * @param {*} pathName
     * @returns
     * @memberof StaticServer
     */
    shouldCompress(pathName) {
        return path.extname(pathName).match(this.zipMatch);
    }

    /**
     * 解压文件
     *
     * @param {*} readStream
     * @param {*} req
     * @param {*} res
     * @returns
     * @memberof StaticServer
     */
    compressHandler(readStream, req, res) {
        const acceptEncoding = req.headers['accept-encoding'];
        if (!acceptEncoding || !acceptEncoding.match(/\b(gzip|deflate)\b/)) {
            return readStream;
        } else if (acceptEncoding.match(/\bgzip\b/)) {
            res.setHeader('Content-Encoding', 'gzip');
            return readStream.pipe(zlib.createGzip());
        }
    }

    /**
     * 响应文件路径
     *
     * @param {*} stat
     * @param {*} pathName
     * @param {*} req
     * @param {*} res
     * @memberof StaticServer
     */
    responseFile(stat, pathName, req, res) {
        // 设置响应头
        const contentType = mime.lookup(pathName);
        const contentEncoding = mime.encoding(pathName);
        res.setHeader('Content-Type', mime.shouldAppendCharset(contentType) ? `${contentType}; charset=${this.charset}` : contentType);
        if (contentEncoding) res.setHeader('Content-Encoding', contentEncoding);
        res.setHeader('Accept-Ranges', 'bytes');

        // 添加跨域
        if (this.cors) res.setHeader('Access-Control-Allow-Origin', '*');

        let readStream;
        readStream = fs.createReadStream(pathName);
        readStream.on('error', () => res.destroy());
        if (this.shouldCompress(pathName)) { // 判断是否需要解压
            readStream = this.compressHandler(readStream, req, res);
        }
        readStream.pipe(res);
    }
  
    /**
     * 响应重定向
     *
     * @param {*} req
     * @param {*} res
     * @memberof StaticServer
     */
    respondRedirect(req, res) {
        const location = req.url + '/';
        res.writeHead(301, {
            'Location': location,
            'Content-Type': 'text/html'
        });
        const html = _defaultTemplate({
            htmlStr: `Redirecting to <a href='${location}'>${location}</a>`,
            showFileList: false
        })
        res.end(html);
    }

    /**
     * 响应文件夹路径
     *
     * @param {*} pathName
     * @param {*} req
     * @param {*} res
     * @memberof StaticServer
     */
    respondDirectory(pathName, req, res) {
        const indexPagePath = path.join(pathName, this.indexPage);
        // 如果文件夹下存在index.html，则默认打开
        if (this.openIndexPage && fs.existsSync(indexPagePath)) {
            if (fs.lstatSync(indexPagePath).isSymbolicLink()) return this.respondNotFound(req, res);
            this.respond(indexPagePath, req, res);
        } else {
            fs.readdir(pathName, (err, files) => {
                if (err) {
                    return this.respondNotFound(req, res);
                }
                const requestPath = url.parse(req.url).pathname;
                const fileList = [];
                files.forEach(fileName => {
                    let itemLink = path.join(requestPath, fileName);
                    let isDirectory = false;
                    const stat = fs.lstatSync(path.join(pathName, fileName), { throwIfNoEntry: false });
                    if (!stat || stat.isSymbolicLink()) return;
                    if (stat && stat.isDirectory()) {
                        itemLink = path.join(itemLink, '/');
                        isDirectory = true;
                    }     
                    fileList.push({
                        link: itemLink,
                        name: fileName,
                        isDirectory
                    });            
                });
                // 排序，目录在前，文件在后
                fileList.sort((prev, next) => {
                    if (prev.isDirectory && !next.isDirectory) {
                        return -1;
                    }
                    return 1;
                });
                res.writeHead(200, {
                    'Content-Type': 'text/html'
                });
                const html = _defaultTemplate({
                    requestPath,
                    fileList,
                    showFileList: true
                })
                res.end(html);
            });
        }
    }

    /**
     * 路由处理
     *
     * @param {*} pathName
     * @param {*} req
     * @param {*} res
     * @memberof StaticServer
     */
    routeHandler(pathName, req, res) {
        fs.stat(pathName, (err, stat) => {
            this.logGetInfo(err, pathName);
            if (!err) {
                const requestedPath = url.parse(req.url).pathname;
                // 检查url
                // 如果末尾有'/'，且是文件夹，则读取文件夹
                // 如果是文件夹，但末尾没'/'，则重定向至'xxx/'
                // 如果是文件，则判断是否是压缩文件，是则解压，不是则读取文件
                if (hasTrailingSlash(requestedPath) && stat.isDirectory()) {
                    this.respondDirectory(pathName, req, res);
                } else if (stat.isDirectory()) {
                    this.respondRedirect(req, res);
                } else {
                    this.respond(pathName, req, res);
                }
            } else {
                this.respondNotFound(req, res);
            }
        });
    }

    /**
     * 打印路由路径输出
     *
     * @param {*} isError
     * @param {*} pathName
     * @memberof StaticServer
     */
    logGetInfo(isError, pathName) {
        if (isError) {
            console.log(chalk.red(`404  ${pathName}`));
        } else {
            console.log(chalk.cyan(`200  ${pathName}`));
        }
    }

    listen(port, tls, openBrowser) {
        const protocol = tls ? 'https' : 'http';
        const callback = async (req, res) => {
            try {
                if (this.portal && await servePortal(this.root, req, res, { indexPage: this.indexPage })) return;
                const pathname = decodeURI(req.url.split('?')[0]);
                const requested = path.join(this.root, pathname);
                // Keep external files, including TLS keys, outside the static server.
                const resolved = await fs.promises.realpath(requested).catch(() => null);
                if (!resolved || (resolved !== this.root && !resolved.startsWith(this.root + path.sep))) {
                    return this.respondNotFound(req, res);
                }
                this.routeHandler(resolved, req, res);
            } catch (error) {
                console.error(error);
                if (res.headersSent) res.destroy();
                else res.writeHead(500, { 'Content-Type': 'text/plain; charset=utf-8' }).end('暂时无法读取游戏库，请刷新重试。');
            }
        };
        const server = tls ? https.createServer(tls, callback) : http.createServer(callback);
        server.on('listening', () => {
            const actualPort = server.address().port;
            const local = protocol + '://127.0.0.1:' + actualPort;
            console.log(chalk.yellow('Available on:'), local);
            const certificate = tls && new X509Certificate(tls.cert);
            for (const address of lanAddresses()) {
                if (certificate && !certificate.checkIP(address)) {
                    console.warn('Certificate does not cover', address, 'Run npm run https:setup and restart.');
                    continue;
                }
                console.log('  ' + protocol + '://' + address + ':' + actualPort);
            }
            if (certificate) console.log('HTTPS certificate expires', certificate.validTo);
            if (openBrowser) open(local);
        });
        server.on('error', error => {
            if (!tls && error.code === 'EADDRINUSE' && port < 65535) {
                console.warn('HTTP port', port, 'is busy. Trying', port + 1);
                server.listen(++port);
            } else {
                console.error(protocol.toUpperCase(), error.message);
                process.exitCode = 1;
            }
        });
        return server.listen(port);
    }

    start(tlsDirectory) {
        if (this.httpOnly && (this.httpsOnly || this.httpsPort != null)) {
            throw new Error('Choose --http-only or HTTPS.');
        }
        if (this.httpsOnly && this.httpsPort != null) {
            throw new Error('Use --https -p <port> for HTTPS alone, or --https-port <port> for both.');
        }
        for (const port of [this.port, this.httpsPort ?? 9443]) {
            if (!Number.isInteger(port) || port < 0 || port > 65535) throw new Error('Invalid port.');
        }
        const tls = !this.httpOnly && (this.portal || this.httpsOnly || this.httpsPort != null) && loadTls(tlsDirectory);
        if (!tls && (this.httpsOnly || this.httpsPort != null)) {
            throw new Error('Missing GameHub certificate. Run npm --prefix GameHub run https:setup first.');
        }
        if (this.httpsOnly) return [this.listen(this.port, tls, this.openBrowser)];
        const httpsPort = this.httpsPort ?? 9443;
        if (tls && httpsPort === this.port && httpsPort !== 0) {
            throw new Error('HTTP and HTTPS need different ports.');
        }
        const servers = [];
        if (tls) servers.push(this.listen(httpsPort, tls, false));
        servers.push(this.listen(this.port, null, this.openBrowser));
        return servers;
    }
}

module.exports = StaticServer;
