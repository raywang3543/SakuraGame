import { resolveUrlWithSegments } from './utils.js';

function attach(ck, device) {
  if (!ck.initializeGraphite(ck.WebGPU.importJsDevice(device))) {
    throw Error('Graphite initialization failed');
  }
  const format = navigator.gpu.getPreferredCanvasFormat();
  const options = {device,format,alphaMode:'premultiplied',
    usage:GPUTextureUsage.COPY_SRC|GPUTextureUsage.COPY_DST|
          GPUTextureUsage.TEXTURE_BINDING|GPUTextureUsage.RENDER_ATTACHMENT};
  const pending = new Map();
  let id = 0;
  ck.GetWebGLContext = canvas => {
    const context = canvas.getContext('webgpu');
    if (!context) throw Error('No WebGPU canvas');
    context.configure(options);
    pending.set(++id,context);
    return id;
  };
  ck.MakeGrContext = key => {
    const context = pending.get(key);
    pending.delete(key);
    return {context,setResourceCacheLimitBytes(){}};
  };
  async function readPixels(texture) {
    const {width, height} = texture;
    const row = width * 4;
    const stride = Math.ceil(row / 256) * 256;
    const size = stride * height;
    if (size > device.limits.maxBufferSize) {
      throw new RangeError('Image exceeds WebGPU readback buffer capacity');
    }
    const buffer = device.createBuffer({
      size, usage: GPUBufferUsage.COPY_DST | GPUBufferUsage.MAP_READ,
    });
    try {
      const encoder = device.createCommandEncoder();
      encoder.copyTextureToBuffer({texture}, {buffer, bytesPerRow: stride}, [width, height]);
      device.queue.submit([encoder.finish()]);
      await buffer.mapAsync(GPUMapMode.READ);
      const mapped = new Uint8Array(buffer.getMappedRange());
      const bytes = new Uint8Array(row * height);
      if (row === stride) {
        bytes.set(mapped);
      } else {
        for (let y = 0; y < height; y++) {
          bytes.set(mapped.subarray(y * stride, y * stride + row), y * row);
        }
      }
      return bytes;
    } finally {
      buffer.destroy();
    }
  }
  function wrapTexture(texture) {
    const image = ck.importFrame(ck.WebGPU.importJsTexture(texture));
    if (image) {
      image.isGraphiteTexture = true;
      image.readGraphitePixels = () => readPixels(texture);
    }
    return image;
  }
  function submit(texture, picture) {
    const target = ck.WebGPU.importJsTexture(texture);
    if (!ck.renderGraphite(target, picture)) throw Error('Graphite submit failed');
  }
  ck.MakeLazyImageFromTextureSource = (source, info, ownsBitmap) => {
    try {
      if (ownsBitmap && source instanceof ImageBitmap && source.width && source.height &&
          Math.max(source.width,source.height) <= device.limits.maxTextureDimension2D) {
        const size = [source.width,source.height];
        const texture = device.createTexture({size,format:'rgba8unorm',usage:options.usage});
        device.queue.copyExternalImageToTexture({source},{texture,premultipliedAlpha:true},size);
        const image = wrapTexture(texture);
        if (image) return image;
        texture.destroy();
      }
      return ck.MakeImageFromCanvasImageSource(source);
    }
    finally { if (ownsBitmap && source instanceof ImageBitmap) source.close(); }
  };
  ck.MakeOnScreenGLSurface = ({context},width,height) => {
    const recorder = new ck.PictureRecorder();
    let active = null;
    const finish = () => {
      active = null;
      return recorder.finishRecordingAsPicture();
    };
    return {
      getCanvas() {
        return active ??= recorder.beginRecording([0,0,width,height]);
      },
      flush() {
        if (!active) return;
        const pic = finish();
        try {
          submit(context.getCurrentTexture(), pic);
        } finally { pic.delete(); }
      },
      makeImageSnapshot() {
        const pic = finish();
        let texture;
        try {
          if (Math.max(width, height) > device.limits.maxTextureDimension2D) {
            throw new RangeError('Snapshot exceeds WebGPU texture size limit');
          }
          texture = device.createTexture({
            label: 'Flutter picture snapshot',
            size: [width, height], format: 'rgba8unorm', usage: options.usage,
          });
          submit(texture, pic);
          const image = wrapTexture(texture);
          if (!image) throw Error('Graphite snapshot import failed');
          return image;
        } catch (error) {
          texture?.destroy();
          throw error;
        } finally {
          pic.delete();
        }
      },
      dispose() {
        if (active) finish().delete();
        recorder.delete();
      },
      width:()=>width, height:()=>height,
      reportBackendTypeIsGPU:()=>true
    };
  };
}

export async function loadGraphite(config,policy) {
  if (!window.isSecureContext || !navigator.gpu || !window.OffscreenCanvas ||
      config.canvasKitForceCpuOnly || window.flutterCanvasKit) return null;
  let device,expired = false,timer;
  const start = async () => {
    const adapter = await navigator.gpu.requestAdapter();
    if (expired || !adapter || (adapter.info?.isFallbackAdapter ?? adapter.isFallbackAdapter)) return null;
    device = await adapter.requestDevice();
    if (expired) { device.destroy(); return null; }
    const url = resolveUrlWithSegments(config.canvasKitBaseUrl || 'canvaskit','graphite.js');
    const module = await import(policy ? policy.createScriptURL(url) : url);
    if (expired) return null;
    const [ck, decodeFont] = await Promise.all([module.default(),module.woffReady]);
    const make = ck.Typeface.MakeTypefaceFromData;
    ck.Typeface.MakeFreeTypeFaceFromData = ck.Typeface.MakeTypefaceFromData = data => {
      const bytes = data instanceof Uint8Array ? data : new Uint8Array(data);
      if (bytes[0] === 119 && bytes[1] === 79 && bytes[2] === 70 && bytes[3] === 50) {
        const ttf = decodeFont(bytes);
        return ttf ? make(ttf) : null;
      }
      return make(data);
    };
    if (expired) return null;
    device.pushErrorScope('validation');
    attach(ck,device);
    const probe = new OffscreenCanvas(8,8);
    const ctx = ck.MakeGrContext(ck.GetWebGLContext(probe));
    const surface = ck.MakeOnScreenGLSurface(ctx,8,8);
    try {
      surface.getCanvas().clear(ck.RED);
      const snapshot = surface.makeImageSnapshot();
      try {
        surface.getCanvas().drawImage(snapshot, 0, 0);
        surface.flush();
      } finally {
        snapshot.delete();
      }
    } finally {
      surface.dispose();
    }
    await device.queue.onSubmittedWorkDone();
    ctx.context.unconfigure();
    const error = await device.popErrorScope();
    if (error) throw Error(error.message);
    return ck;
  };
  let result;
  try {
    result = await Promise.race([start(),new Promise(resolve=>{
      timer=setTimeout(()=>resolve(null),8000);
    })]);
    return result;
  } catch (error) {
    if (config.verboseBuildSelection) console.warn(error);
    return null;
  } finally {
    clearTimeout(timer);
    if (!result) {expired=true; device?.destroy();}
  }
}
