"""Bake aligned PNG height fields into version 1 sprite stacks."""
import argparse
from dataclasses import dataclass, fields
import json
import math
from pathlib import Path
import shutil
import sys
import tempfile

try:
    import numpy as np
    from PIL import Image
except ModuleNotFoundError as exc:
    exc.add_note(f'Run "{sys.executable}" -B "{Path(__file__).resolve().parents[2] / "setup_env.py"}" and retry.')
    raise


@dataclass(frozen=True)
class Options:
    layers: int = 32
    columns: int | None = None
    layerSpacing: float = 1.0
    pivot: list[float] | None = None
    padding: int = 1
    trim: bool = False
    shading: bool = False
    ao: bool = False
    outline: bool = False
    normal: bool = False
    shadow: bool = False
    preview: bool = False

    def __post_init__(self):
        for key, limit in [('layers', 256), ('columns', 256), ('padding', 32)]:
            v = getattr(self, key)
            if key == 'columns' and v is None:
                continue
            if type(v) is not int or not (int(key != 'padding') <= v <= limit):
                raise ValueError(f'Invalid {key}: {v}')
        if not number(self.layerSpacing) or not 0 < self.layerSpacing <= 64:
            raise ValueError('layerSpacing must be in (0, 64]')
        if self.pivot is not None and not (
            isinstance(self.pivot, list) and len(self.pivot) == 2
            and all(number(v) for v in self.pivot)
        ):
            raise ValueError('pivot must be [x, y]')
        for field in fields(self):
            if field.type is bool and type(getattr(self, field.name)) is not bool:
                raise ValueError(f'{field.name} must be boolean')


def number(v):
    return type(v) in (float, int) and math.isfinite(v)


def read_png(path, size=None):
    with Image.open(path) as image:
        if image.format != 'PNG' or image.is_animated:
            raise ValueError(f'Expected a static PNG: {path}')
        if size is None:
            if image.width * image.height > 4096**2:
                raise ValueError('Source exceeds 16 megapixels')
            return image.convert('RGBA')
        if image.size != size:
            raise ValueError(f'Size mismatch: {path} is {image.size}, expected {size}')
        if image.mode == 'I;16':
            return np.asarray(image, dtype=np.float32) / 65535
        rgb = np.asarray(image.convert('RGB'))
        if not (np.array_equal(rgb[..., 0], rgb[..., 1]) and
                np.array_equal(rgb[..., 0], rgb[..., 2])):
            raise ValueError(f'Expected grayscale PNG: {path}')
        return rgb[..., 0].astype(np.float32) / 255


def neighbours(values):
    a = np.pad(values, 1)
    return a[1:-1, :-2], a[1:-1, 2:], a[:-2, 1:-1], a[2:, 1:-1]


def make_frame(src, top, bottom, z, opts):
    occupied = (src[..., 3] > 0) & (bottom <= z) & (z <= top)
    surface = occupied & (z == top)
    rgba = np.where(occupied[..., None], src, 0)
    factor = np.ones(top.shape, dtype=np.float32)
    normal = None
    if opts.normal or opts.shading or opts.outline:
        left, right, up, down = neighbours(occupied.astype(np.float32))
        # Occupancy gradient points outwards. Y increases down the image.
        n = np.stack((left - right, up - down, surface.astype(np.float32)), axis=2)
        length = np.linalg.norm(n, axis=2)
        n[length == 0, 2] = 1
        n /= np.maximum(length, 1)[..., None]
        if opts.normal:
            normal = np.zeros_like(src)
            normal[..., :3] = np.rint((n + 1) * 127.5)
            normal[..., 3] = rgba[..., 3]
        if opts.shading:
            diffuse = np.maximum(0, n @ np.array([-.6, -.48, .64], dtype=np.float32))
            factor *= np.where(surface, 1, (.52 + .42 * diffuse) * (.8 + .2*z/opts.layers))
        if opts.outline:
            factor[(left + right + up + down) < 4] *= .60
    if opts.ao:
        # Local occlusion at the foot of raised details.
        walls = (src[..., 3] > 0) & (bottom <= z) & (top > z)
        factor[surface] *= 1 - .09 * sum(neighbours(walls.astype(np.float32)))[surface]
    rgba[..., :3] = np.rint(rgba[..., :3] * factor[..., None])
    return rgba, normal


def preview(atlas, meta, target):
    # Same projection as the runtime, with a constant 35 degree elevation.
    w, h = meta['frameWidth'], meta['frameHeight']
    px, py = meta['pivot']
    step = meta['layerSpacing']
    radius = math.ceil(math.hypot(max(px, w-px), max(py, h-py))) + 2
    flat, lift = math.sin(math.radians(35)), math.cos(math.radians(35))
    height = (meta['layers'] - 1) * step * lift
    # Sample directly into a bounded viewport even for large source images.
    scale = min(5, 470 / max(radius*2, radius*2*flat+height))
    side = int(max(radius*2, radius*2*flat+height)*scale) + 32
    frames = []
    slices = [atlas.crop(box) for box in rects(meta)]
    for i in range(48):
        angle = i * math.tau / 48
        c, s = math.cos(angle)/scale, math.sin(angle)/scale
        frame = Image.new('RGBA', (side, side), '#172c40')
        for z, layer in enumerate(slices):
            x, y = side/2, side/2 + (height/2 - z*step*lift)*scale
            transform = (c, s/flat, px-c*x-s*y/flat, -s, c/flat, py+s*x-c*y/flat)
            tile = layer.transform(frame.size, Image.Transform.AFFINE, transform)
            # Fill up to the previous slice at low elevations.
            if z:
                for dy in range(round(step*lift*scale)-1, 0, -1):
                    frame.alpha_composite(tile, (0, dy))
            frame.alpha_composite(tile)
        frames.append(frame)
    frames[0].save(target, save_all=True, append_images=frames[1:], duration=80,
                   loop=0, lossless=True, method=3)


def rects(meta):
    w, h, p = meta['frameWidth'], meta['frameHeight'], meta['padding']
    for z in range(meta['layers']):
        row, col = divmod(z, meta['columns'])
        x, y = col*(w+2*p)+p, row*(h+2*p)+p
        yield x, y, x+w, y+h


def bake(source, heightmap, out, opts, bottom_map=None):
    image = read_png(source)
    bounds = image.getchannel('A').getbbox()
    if not bounds:
        raise ValueError('Source image is fully transparent')
    x, y, right, lower = bounds if opts.trim else (0, 0, *image.size)
    w, h = right-x, lower-y
    columns = opts.columns or math.ceil(math.sqrt(opts.layers))
    rows = math.ceil(opts.layers / columns)
    size = (columns*(w+2*opts.padding), rows*(h+2*opts.padding))
    if max(size) > 8192 or math.prod(size) > 32*1024**2:
        raise ValueError(f'Atlas {size} too large. Reduce layers, change columns or use --trim')
    px, py = opts.pivot or [image.width / 2, image.height / 2]
    if not (0 <= px <= image.width and 0 <= py <= image.height):
        raise ValueError('Pivot must be inside the source canvas')
    meta = dict(version=1, texture='stack.png', frameWidth=w, frameHeight=h,
                columns=columns, rows=rows, layers=opts.layers, padding=opts.padding,
                layerSpacing=opts.layerSpacing, pivot=[px-x, py-y], order='bottom-to-top')
    src = np.asarray(image.crop((x, y, right, lower)))
    high = read_png(heightmap, image.size)[y:lower, x:right]
    low = read_png(bottom_map, image.size)[y:lower, x:right] if bottom_map else np.zeros_like(high)
    if np.any((low > high) & (src[..., 3] > 0)):
        raise ValueError('Bottom height exceeds top height inside the object')
    top = np.floor(high*(opts.layers-1)).astype(np.int32)
    bottom = np.floor(low*(opts.layers-1)).astype(np.int32)
    atlas = Image.new('RGBA', size)
    normals = Image.new('RGBA', size) if opts.normal else None
    for z, box in enumerate(rects(meta)):
        color, normal = make_frame(src, top, bottom, z, opts)
        atlas.paste(Image.fromarray(color), box)
        if normals is not None:
            normals.paste(Image.fromarray(normal), box)
    atlas.save(out/'stack.png')
    if normals is not None:
        meta['normal'] = 'normal.png'
        normals.save(out/meta['normal'])
    if opts.shadow:
        meta['shadow'] = 'shadow.png'
        shadow = Image.new('RGBA', (w, h))
        shadow.putalpha(Image.fromarray(src[..., 3]))
        shadow.save(out/meta['shadow'])
    if opts.preview:
        preview(atlas, meta, out/'preview.webp')
    (out/'stack.json').write_text(json.dumps(meta, indent=2, allow_nan=False)+'\n', encoding='utf8')
    return meta


def convert(source, heightmap, output, opts, bottom=None, *, force=False):
    output = Path(output)
    if output.is_symlink() or (output.exists() and not output.is_dir()):
        raise ValueError(f'Expected an output directory: {output}')
    inputs = {'source.png': Path(source), 'heightmap.png': Path(heightmap)}
    if bottom is not None:
        inputs['bottom.png'] = Path(bottom)
    if any(p.resolve().parent == output.resolve() for p in inputs.values()):
        raise ValueError('Keep the output separate from the input images')
    names = {'source.png', 'heightmap.png', 'bottom.png', 'stack.png', 'stack.json',
             'preview.webp', 'normal.png', 'shadow.png'}
    existing = [output/name for name in names if (output/name).exists()]
    if existing and not force:
        raise ValueError(f'Output files exist in {output}. Use --force to replace them')
    if any(not p.is_file() or p.is_symlink() for p in existing):
        raise ValueError('Cannot overwrite a symlink or directory')
    output.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(dir=output.parent) as tmp:
        stage = Path(tmp)
        meta = bake(source, heightmap, stage, opts, bottom)
        for name, path in inputs.items():
            shutil.copyfile(path, stage/name)
        output.mkdir(exist_ok=True)
        for p in existing:
            if not (stage/p.name).exists():
                p.unlink()
        for p in stage.iterdir():
            p.replace(output/p.name)
    return meta


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    group = parser.add_mutually_exclusive_group(required=True)
    group.add_argument('--source', type=Path)
    group.add_argument('--batch', type=Path, help='Root of named source.png + heightmap.png pairs')
    parser.add_argument('--heightmap', type=Path)
    parser.add_argument('--bottom', type=Path)
    parser.add_argument('--output', type=Path, required=True)
    parser.add_argument('--config', type=Path)
    parser.add_argument('--force', action='store_true', help='Replace previously generated files')
    for key in ['layers', 'columns', 'padding']:
        parser.add_argument('--'+key, type=int)
    parser.add_argument('--layer-spacing', dest='layerSpacing', type=float)
    parser.add_argument('--pivot', type=float, nargs=2, metavar=('X', 'Y'))
    for key in ['trim', 'shading', 'ao', 'outline', 'normal', 'shadow', 'preview']:
        parser.add_argument('--'+key, action=argparse.BooleanOptionalAction)
    args = parser.parse_args()
    if args.batch and (args.heightmap or args.bottom):
        parser.error('Use heightmap.png and optional bottom.png in each batch directory')
    if args.source and not args.heightmap:
        parser.error('--heightmap is required with --source')
    try:
        config = json.loads(args.config.read_text(encoding='utf8')) if args.config else {}
        if not isinstance(config, dict):
            raise ValueError('Config must be a JSON object')
        keys = {f.name for f in fields(Options)}
        if unknown := config.keys() - keys:
            raise ValueError(f'Unknown settings: {sorted(unknown)}')
        config.update({k: v for k, v in vars(args).items() if k in keys and v is not None})
        opts = Options(**config)
        if args.batch:
            jobs = [(d/'source.png', d/'heightmap.png', args.output/d.name,
                     d/'bottom.png' if (d/'bottom.png').exists() else None)
                    for d in sorted(args.batch.iterdir())
                    if d.is_dir() and ((d/'source.png').exists() or (d/'heightmap.png').exists())]
            if not jobs:
                raise ValueError('No batch inputs found')
        else:
            jobs = [(args.source, args.heightmap, args.output, args.bottom)]
        for source, heightmap, dest, bottom in jobs:
            meta = convert(source, heightmap, dest, opts, bottom, force=args.force)
            print(f"{dest}/stack.json: {meta['layers']} x {meta['frameWidth']}x{meta['frameHeight']}")
    except (ValueError, OSError, OverflowError, Image.DecompressionBombError) as exc:
        parser.error(str(exc))


if __name__ == '__main__':
    main()
