# GameInput input plugin

GameInput converts keyboard, touch and web gamepad state into game actions. The package is `game_input`. Flame, Flutter Scene and Flutter HUD can share one controller. The game maps actions to movement, jumping, camera controls and menus. [Package guide](../../Templates/project/packages/GameInput/README.md)

## Features

- **Actions and modes.** Define buttons, scalar axes and 2D vectors. Declare several `ActionMap` instances for gameplay, menus and other contexts. Activate one at a time. Map IDs must be unique per controller and action IDs unique across all its maps. Use the original action instances for bindings and frame reads.
- **Combine sources.** A button stays `held` while any valid source holds it. Count presses and releases only when aggregate state changes. For continuous values, choose the largest processed magnitude. Break ties by binding declaration order, then source registration order. Combine digital inputs within a source. Opposites cancel and diagonals clamp to the unit circle. Right and up are positive.
- **Dead zones, inversion and hysteresis.** Scalar dead zones use absolute values. Vector dead zones are radial. Magnitudes at or below the threshold produce zero. Remap the remainder to the unit range. Invert selected axes or convert a trigger axis into a button with distinct press and release thresholds.
- **Read transitions per frame.** Writes update aggregate state. The host calls `publishFrame()` to freeze a snapshot and clear transition counts. A press and release within one frame both remain visible. Earlier snapshots can be reread. Switching maps or suspending clears pending state and transitions. Active controls generally must return to neutral first. Keyboard suspension clears held keys to handle releases missed while unfocused.
- **Connect devices.** The keyboard adapter distinguishes physical and logical keys and ignores repeated and synthesized state writes. Virtual buttons and sticks each track one contact for simultaneous two-finger control. Release, cancellation, disabling or unmounting clears input. Web gamepads read browser devices on `poll()` and support `standard` mapping, hot plugging and suppression of initially active controls. Nonstandard devices can report `connected` without contributing actions. The native implementation reports `unsupported`.

## Public API

The core entry point is `package:game_input/game_input.dart`. Flutter apps can import `package:game_input/game_input_flutter.dart` to get both core types and Flutter controls.

### Actions, controls and bindings

| Type | Signature or member | Purpose |
| --- | --- | --- |
| `InputAction`, `ButtonAction`, `AxisAction`, `VectorAction` | Each concrete type takes `(String id)`. The base class exposes `id`. | Define button, scalar or 2D actions. |
| `ActionMap` | `ActionMap(String id, Iterable<InputAction> actions, Iterable<InputBinding> bindings)`, `id`, `actions`, `bindings` | Declare actions and read-only bindings. Actions must belong to this map and have unique IDs. |
| `DeviceKind`, `ControlKind` | `keyboard`, `touch`, `gamepad`. Control types are `button`, `axis` and `vector`. | Specify device source and value type. |
| `InputControl` | `InputControl(DeviceKind device, ControlKind kind, String path)`, `device`, `kind`, `path` | Compare by device, type and path. Recreate a binding key with the same three values. |
| `InputVector` | `InputVector(double x, double y)`, `const InputVector.zero()`, `x`, `y`, `magnitude` | Store immutable finite 2D values. Clamp to the unit circle only on source writes. |
| `AxisOptions`, `VectorOptions` | `AxisOptions({double deadZone = 0, bool invert = false})`, `VectorOptions({double deadZone = 0, bool invertX = false, bool invertY = false})` and corresponding properties | Configure axial or radial dead zones and inversion per binding. The dead zone range is `[0, 1)`. |
| `InputBinding` | `button(action, control)`, `axisButton(action, control, pressThreshold, releaseThreshold)` | Create a button from a digital control or analog axis. Require `0 ≤ releaseThreshold < pressThreshold ≤ 1` and trigger at the boundaries inclusively. |
| `InputBinding` | `axis(action, control, [options])`, `compositeAxis(action, negative, positive, [options])` | Create a scalar from a native axis or two buttons on one device. |
| `InputBinding` | `vector(action, control, [options])`, `compositeVector(action, up, down, left, right, [options])` | Create a 2D vector from a native vector or four buttons on one device. |
| `InputBinding` | `action`, `controls` | Inspect the target and read-only control list. |

### Controllers and snapshots

| Type | Signature or member | Purpose |
| --- | --- | --- |
| `InputController` | `InputController(Iterable<ActionMap> maps, String initialMapId)`, `activeMapId`, `isSuspended` | Create an input session with an existing initial map. |
| `InputController` | `InputSource openSource(DeviceKind kind, String id)` | Register a device instance. Source IDs must be unique within the controller and can be reused after closing. |
| `InputController` | `activateMap(String id)`, `isBound(InputControl control)` | Switch between gameplay and menu maps or check whether the active map binds a control. |
| `InputController` | `InputFrame publishFrame()`, `InputFrame frame` | Publish an immutable snapshot or read the latest frame. Frame numbering starts at 0. |
| `InputController` | `suspend()`, `resume()`, `dispose()` | Manage input lifetime. Suspension publishes a neutral frame. Disposal closes sources. |
| `InputSource` | `kind`, `id`, `setButton(control, down)`, `setAxis(control, value)`, `setVector(control, value)` | Write device control state. Clamp axes to `[-1, 1]` and vectors to the unit circle. Reject incorrect types, invalid sources and nonfinite numbers. |
| `InputSource` | `clear()`, `close()` | Clear a source's contribution or clear and unregister it. Closed sources ignore late writes. |
| `InputFrame` | `number`, `mapId`, `button(ButtonAction action)`, `axis(AxisAction action)`, `vector(VectorAction action)` | Read action snapshots. Known actions without current values return neutral values. Unregistered actions throw `ArgumentError`. |
| `ButtonFrame` | `held`, `pressCount`, `releaseCount` | Read held state and press and release counts since the previous publication. |

### Flutter and web device interfaces

| Type | Signature or member | Purpose |
| --- | --- | --- |
| `KeyboardInput` | `KeyboardInput(InputController controller, [String id = 'keyboard'])`, `controller`, `physical(key)`, `logical(key)` | Register a keyboard source. Use static methods to construct physical or logical key controls. |
| `KeyboardInput` | `KeyEventResult handle(KeyEvent event)`, `clear()`, `dispose()` | Forward keyboard events through Flutter's focus path and report consumption. Clear or unregister on focus loss or unmount. |
| `VirtualButton` | `VirtualButton({key, required controller, required id, required control, required child, enabled = true})` | Use any child widget as a touch button. Requires `touch/button`. |
| `VirtualJoystick` | `VirtualJoystick({key, required controller, required id, required control, required double radius, enabled = true})` | Use the visible layout center as the origin even after parent resizing. Requires `touch/vector`. Radius is the displacement for full strength and must be finite and positive. |
| `GamepadAdapter` | `createGamepadAdapter(InputController controller)`, `status`, `poll()`, `reset()`, `dispose()` | The factory selects a platform implementation. Sample before publishing each frame, rebuild the baseline as needed and unregister on exit. |
| `GamepadStatus` | `unsupported`, `awaitingInput`, `connected`, `blocked` | Report unsupported operation, no device yet, a visible device or blocked browser access. |

For standard web gamepads, `DeviceKind.gamepad` button paths include `south`, `east`, `west`, `north`, `leftShoulder`, `rightShoulder`, `leftTrigger`, `rightTrigger`, `select`, `start`, `leftThumb`, `rightThumb`, `dpadUp`, `dpadDown`, `dpadLeft`, `dpadRight` and `home`. Both triggers also work as axes. Vector paths are `leftStick` and `rightStick`. [Standard mapping source](../../Templates/project/packages/GameInput/lib/src/gamepad/standard_gamepads.dart)

## Integration example

```dart
import 'package:flutter/services.dart';
import 'package:game_input/game_input_flutter.dart';

final jump = ButtonAction('jump');
final inputs = InputController([
  ActionMap('gameplay', [jump], [
    InputBinding.button(
      jump,
      KeyboardInput.physical(PhysicalKeyboardKey.space),
    ),
    InputBinding.button(
      jump,
      InputControl(DeviceKind.gamepad, ControlKind.button, 'south'),
    ),
  ]),
], 'gameplay');

final keyboard = KeyboardInput(inputs);
final gamepads = createGamepadAdapter(inputs);

bool sampleJump() {
  gamepads.poll();
  return inputs.publishFrame().button(jump).pressCount > 0;
}
```

Wire `keyboard.handle` to keyboard events in the game's focus scope. Call `sampleJump()` once per host update. Dispose of the adapter before the controller on exit. Read `pressCount` directly for the full count.

## Directory structure

```text
Templates/project/packages/GameInput/
├── README.md
├── analysis_options.yaml
├── lib/
│   ├── game_input.dart
│   ├── game_input_flutter.dart
│   └── src/
│       ├── actions.dart
│       ├── binding_resolver.dart
│       ├── bindings.dart
│       ├── controls.dart
│       ├── flutter/
│       │   ├── input_keyboard.dart
│       │   ├── touch_control.dart
│       │   ├── virtual_button.dart
│       │   └── virtual_joystick.dart
│       ├── gamepad/
│       │   ├── gamepad_adapter.dart
│       │   ├── gamepad_adapter_stub.dart
│       │   ├── gamepad_adapter_web.dart
│       │   └── standard_gamepads.dart
│       ├── input_controller.dart
│       └── input_frame.dart
└── pubspec.yaml
```
