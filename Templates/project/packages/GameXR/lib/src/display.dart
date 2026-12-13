import 'package:vector_math/vector_math.dart';

// Native rotation events are already remapped to the display axes.
Quaternion displayRotation(Quaternion rotation) => rotation;
