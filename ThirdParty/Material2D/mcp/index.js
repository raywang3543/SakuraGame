import { McpServer } from '@modelcontextprotocol/server';
import { z } from 'zod';
import pkg from '../package.json' with { type: 'json' };
import { controls, presets, mapNames } from '../src/maps.js';
import { lightControls } from '../src/light.js';
import { maxBytes, options, imageInfo, convert, preview, editorLink } from './core.js';

function fields(definitions) {
  return Object.fromEntries(
    Object.entries(definitions).map(([key, [label, min, max, step]]) => {
      const schema =
        typeof min === 'boolean' ? z.boolean() : (step === 1 ? z.int() : z.number()).min(min).max(max);
      return [key, schema.describe(label).optional()];
    }),
  );
}
const source = {
  path: z.string().min(1).optional().describe('本机图片文件路径，建议绝对路径'),
  base64: z
    .string()
    .min(1)
    .max(Math.ceil(maxBytes / 3) * 4)
    .optional()
    .describe('纯 base64 图片数据'),
  example: z.literal('court').optional().describe('内置萤火遗庭示例'),
};
const material = {
  preset: z.enum(Object.keys(presets)).optional(),
  params: z.strictObject(fields(controls)).optional().describe('材质参数，覆盖预设'),
};
const light = z
  .strictObject({
    ...fields(lightControls),
    x: z.number().min(0).max(1).optional(),
    y: z.number().min(0).max(1).optional(),
    color: z
      .string()
      .regex(/^#[a-f0-9]{6}$/i)
      .optional(),
  })
  .optional()
  .describe('归一化光源位置，灯高与半径按图片长边百分比计算');
const maps = z
  .array(z.enum(mapNames))
  .min(1)
  .max(mapNames.length)
  .refine((list) => new Set(list).size === list.length, '贴图类型不可重复')
  .optional()
  .describe('默认生成全部四张 PNG，另附材质参数 JSON');

const text = (value) => ({ type: 'text', text: JSON.stringify(value) });

export function createMcpServer() {
  const server = new McpServer(
    { name: pkg.name, version: pkg.version, title: 'Material2D' },
    {
      instructions:
        '先用 list_material_options 了解参数。图片来源为 path、base64 或 example: court 三选一。用 preview_material 检查效果，generate_maps 返回小图，export_maps 将原尺寸贴图写到指定目录。create_editor_link 可在本机继续编辑。',
    },
  );
  function tool(name, title, description, shape, handler, writes = false) {
    server.registerTool(
      name,
      {
        title,
        description,
        inputSchema: z.strictObject(shape),
        annotations: {
          title,
          readOnlyHint: !writes,
          destructiveHint: false,
          idempotentHint: !writes,
          openWorldHint: false,
        },
      },
      async (input) => {
        try {
          const result = await handler(input);
          return {
            content:
              name === 'preview_material'
                ? [
                    text(result.info),
                    { type: 'image', mimeType: 'image/png', data: result.data.toString('base64') },
                  ]
                : [text(result)],
          };
        } catch (error) {
          return { isError: true, content: [{ type: 'text', text: error.message }] };
        }
      },
    );
  }
  tool(
    'list_material_options',
    '材质选项',
    '返回预设、贴图类型、通道约定和材质及光照控件的名称、范围、步长与默认值。',
    {},
    options,
  );
  tool(
    'image_info',
    '检查图片',
    '检查支持的图片格式，返回校正方向后的尺寸、透明通道及文件大小。',
    source,
    imageInfo,
  );
  tool(
    'preview_material',
    '材质预览',
    '返回材质光照或单张贴图的 PNG 预览。默认长边 640 像素，不写入文件。',
    {
      ...source,
      ...material,
      light,
      view: z.enum(['lit', ...mapNames]).optional(),
      maxEdge: z.int().min(32).max(1024).optional(),
    },
    preview,
  );
  tool(
    'generate_maps',
    '生成贴图',
    '生成原尺寸 PNG 和参数 JSON，返回 base64，总字节上限 4 MiB。',
    { ...source, ...material, maps },
    (input) => convert(input),
  );
  tool(
    'export_maps',
    '导出贴图',
    '将选定的 PNG 和参数 JSON 写入本机目录。拒绝覆盖已有文件，返回绝对路径。',
    {
      ...source,
      ...material,
      maps,
      outputDir: z.string().trim().min(1),
    },
    (input) => convert(input, input.outputDir),
    true,
  );
  tool(
    'create_editor_link',
    '创建编辑器链接',
    '生成本机网页或 material2d://app/ 的参数链接。可内嵌 1 MiB 以内的图片，链接持有人可读取图片。',
    {
      ...source,
      ...material,
      light,
      baseUrl: z.string().optional(),
    },
    editorLink,
  );
  return server;
}
