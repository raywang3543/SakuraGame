#include <list>
#include <unordered_map>
#include "include/gpu/graphite/ImageProvider.h"
#include "include/gpu/graphite/Image.h"
#include <emscripten.h>
#include <emscripten/bind.h>
#include "include/core/SkPicture.h"
#include "include/core/SkCanvas.h"
#include "include/core/SkSurface.h"
#include "include/core/SkColorSpace.h"
#include "include/gpu/graphite/Context.h"
#include "include/gpu/graphite/ContextOptions.h"
#include "include/gpu/graphite/Recorder.h"
#include "include/gpu/graphite/Recording.h"
#include "include/gpu/graphite/BackendTexture.h"
#include "include/gpu/graphite/Surface.h"
#include "include/gpu/graphite/dawn/DawnBackendContext.h"
#include "include/gpu/graphite/dawn/DawnGraphiteTypes.h"

EM_JS_DEPS(flutter_graphite, "$WebGPU,emwgpuCreateDevice,emwgpuCreateQueue,emwgpuCreateTexture");

namespace {
namespace graph = skgpu::graphite;
std::unique_ptr<graph::Context> context;
std::unique_ptr<graph::Recorder> recorder;

class ImageCache final : public graph::ImageProvider {
  struct Record {
    uint64_t key;
    size_t bytes;
    sk_sp<SkImage> gpu;
  };
  std::list<Record> lru;
  std::unordered_map<uint64_t, std::list<Record>::iterator> entries;
  size_t bytes = 0;

 public:
  sk_sp<SkImage> findOrCreate(graph::Recorder* r, const SkImage* src,
                              SkImage::RequiredProperties props) override {
    uint64_t key = (uint64_t(src->uniqueID()) << 1) | props.fMipmapped;
    auto hit = entries.find(key);
    if (hit != entries.end()) {
      lru.splice(lru.begin(), lru, hit->second);
      return hit->second->gpu;
    }
    auto gpu = SkImages::TextureFromImage(r, src, props);
    if (!gpu) return nullptr;
    const size_t size = gpu->textureSize();
    while (!lru.empty() && (entries.size() >= 2048 || bytes + size > 192 * 1024 * 1024)) {
      bytes -= lru.back().bytes;
      entries.erase(lru.back().key);
      lru.pop_back();
    }
    lru.push_front({key, size, gpu});
    entries[key] = lru.begin();
    bytes += size;
    return gpu;
  }
};

bool initialize(uintptr_t handle) {
  graph::DawnBackendContext backend;
  backend.fInstance = wgpu::CreateInstance();
  backend.fDevice = wgpu::Device::Acquire(reinterpret_cast<WGPUDevice>(handle));
  backend.fQueue = backend.fDevice.GetQueue();
  context = graph::ContextFactory::MakeDawn(backend, graph::ContextOptions());
  if (!context) return false;
  graph::RecorderOptions options;
  options.fImageProvider = sk_make_sp<ImageCache>();
  recorder = context->makeRecorder(options);
  return recorder != nullptr;
}

sk_sp<SkImage> importFrame(uintptr_t handle) {
  auto* texture = new wgpu::Texture(
      wgpu::Texture::Acquire(reinterpret_cast<WGPUTexture>(handle)));
  return SkImages::WrapTexture(
      recorder.get(), graph::BackendTextures::MakeDawn(texture->Get()),
      kPremul_SkAlphaType, SkColorSpace::MakeSRGB(),
      [](void* ref) { delete static_cast<wgpu::Texture*>(ref); }, texture);
}

bool render(uintptr_t handle, sk_sp<SkPicture> picture) {
  auto texture = wgpu::Texture::Acquire(reinterpret_cast<WGPUTexture>(handle));
  context->checkAsyncWorkCompletion();
  auto surface = SkSurfaces::WrapBackendTexture(
      recorder.get(), graph::BackendTextures::MakeDawn(texture.Get()),
      SkColorSpace::MakeSRGB(), nullptr);
  if (!surface) return false;
  auto canvas = surface->getCanvas();
  canvas->clear(SK_ColorTRANSPARENT);
  canvas->drawPicture(picture);
  auto recording = recorder->snap();
  if (!recording) return false;
  graph::InsertRecordingInfo info;
  info.fRecording = recording.get();
  return context->insertRecording(info) == graph::InsertStatus::kSuccess && context->submit();
}

sk_sp<SkImage> snapshot(int width, int height, sk_sp<SkPicture> picture) {
  auto surface = SkSurfaces::Raster(SkImageInfo::Make(
      width, height, kRGBA_8888_SkColorType, kPremul_SkAlphaType, SkColorSpace::MakeSRGB()));
  if (!surface) return nullptr;
  surface->getCanvas()->drawPicture(picture);
  return surface->makeImageSnapshot();
}
}
EMSCRIPTEN_BINDINGS(FlutterGraphite) {
  emscripten::function("initializeGraphite", &initialize);
  emscripten::function("renderGraphite", &render);
  emscripten::function("importFrame", &importFrame);
  emscripten::function("snapshotRaster", &snapshot);
}
