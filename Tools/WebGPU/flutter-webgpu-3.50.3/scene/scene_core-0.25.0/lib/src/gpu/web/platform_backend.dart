import '../api/_gpu.dart';
import '../webgpu/webgpu_backend.dart' show createWebGpuBackend;
import 'webgl/_webgl.dart' show createWebGlBackend;

/// The browser backends ship with the engine.
const bool hasBuiltInGpuBackend = true;

GpuBackend createPlatformGpuBackend() => createWebGpuBackend();
GpuBackend createFallbackGpuBackend() => createWebGlBackend();
