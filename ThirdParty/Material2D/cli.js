import { parseArgs } from 'node:util';
import { mkdir, readFile, writeFile } from 'node:fs/promises';
import { parse, join } from 'node:path';
import { mapNames } from './src/maps.js';
import { settings, inspect, decode, generate, outputName } from './src/node-maps.js';

async function main() {
  const { values, positionals } = parseArgs({
    allowPositionals: true,
    options: {
      out: { type: 'string' },
      preset: { type: 'string', default: 'general' },
      config: { type: 'string' },
      help: { type: 'boolean' },
    },
  });
  if (values.help || positionals.length !== 1) {
    console.log('node cli.js <图片> [--out 目录] [--preset general|stone|metal|fabric] [--config 参数.json]');
    if (!values.help) process.exitCode = 1;
    return;
  }
  const cfg = values.config ? JSON.parse(await readFile(values.config, 'utf8')) : {};
  const params = settings(values.preset, cfg);
  const input = positionals[0];
  const { dir, name } = parse(input);
  const folder = values.out ?? join(dir, name + '-maps');
  const source = await decode((await inspect(input)).image);
  await mkdir(folder, { recursive: true });
  for await (const { type, bytes } of generate(source, params, mapNames)) {
    const file = join(folder, outputName(name, type));
    await writeFile(file, bytes);
    if (type !== 'material') console.log(file);
  }
}
main().catch((error) => {
  console.error(error.message);
  process.exitCode = 1;
});
