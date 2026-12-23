const fs = require('fs'),
  path = require('path'),
  esbuild = require('esbuild')
const dir = path.resolve(__dirname, '..')
const read = (file) => fs.readFileSync(path.join(dir, file), 'utf8')
const js = esbuild.buildSync({
  entryPoints: [path.join(__dirname, 'app.js')],
  bundle: true,
  write: false,
  minify: true,
  format: 'iife',
  nodePaths: process.env.NODE_PATH.split(path.delimiter),
}).outputFiles[0].text
const html = read('source/page.html')
  .replace('/*LICENSES*/', () => '/*\n' + read('LICENSE.txt') + '\n*/')
  .replace('__GLB__', () =>
    fs.readFileSync(path.join(dir, 'shrine.glb')).toString('base64'),
  )
  .replace('__BUNDLE__', () => js)
fs.writeFileSync(path.join(dir, 'play.html'), html)
