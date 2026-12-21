# GameInput

[简体中文](README.zh-CN.md)

The game declares actions, devices write to input sources and the host publishes an immutable `InputFrame` at the start of each engine update. Import `package:game_input/game_input.dart` for core APIs. For Flutter keyboards or virtual controls, import `package:game_input/game_input_flutter.dart`, which includes the core APIs.

```dart
final jump = ButtonAction('jump');
final touchJump = InputControl(DeviceKind.touch, ControlKind.button, 'jump');
final controller = InputController([
  ActionMap('Gameplay', [jump], [
    InputBinding.button(jump, KeyboardInput.logical(LogicalKeyboardKey.space)),
    InputBinding.button(jump, touchJump),
    InputBinding.button(jump,
        InputControl(DeviceKind.gamepad, ControlKind.button, 'south')),
  ]),
], 'Gameplay');
final pad = createGamepadAdapter(controller);
```

At the start of Flame's `update(dt)` or `SceneHost.onTick`, call `pad.poll()` and then `final frame = controller.publishFrame()` to capture input. Components can repeatedly read `frame.button(jump)`. Share the controller with the HUD. Dispose of the gamepad adapter before the controller on exit.

`VirtualJoystick` uses its actual layout center as the origin. `radius` sets the displacement for full strength. The default side length is `2.9 × radius`. Holding the visible center still returns zero after parent resizing. Leave room for the stick to travel.

| Read | Meaning |
| --- | --- |
| `button(action)` | `held` combines all sources. `pressCount` and `releaseCount` count aggregate transitions since the last frame, including complete taps between frames. |
| `axis(action)` | Values range over `[-1, 1]`. Subtract negative from positive for digital inputs. Use `axisButton` for separate trigger press and release thresholds. |
| `vector(action)` | Right and up are positive. Clamp to the unit circle while preserving analog magnitude. Choose the strongest processed continuous binding. Break ties by binding declaration order, then source registration order. |

Bindings reference original action objects. Map IDs and action IDs must each be unique within a controller. Register each source with its own ID. `clear()` clears its contribution and `close()` frees the ID for reuse. Switching maps drops pending transitions. Held controls must return to neutral before triggering again. Suspend input on focus loss, backgrounding or pause. For interactive menus, switch with `activateMap()` and keep the frame loop running.

Standard web gamepads provide vectors `leftStick` and `rightStick` and scalar axes `leftTrigger` and `rightTrigger`. Button paths are `south`, `east`, `west`, `north`, `leftShoulder`, `rightShoulder`, `leftTrigger`, `rightTrigger`, `select`, `start`, `leftThumb`, `rightThumb`, `dpadUp`, `dpadDown`, `dpadLeft`, `dpadRight` and `home`. `ControlKind` distinguishes trigger buttons from identically named axes. Nonstandard controllers register connectivity only. Initial and post-reset samples suppress controls that are still away from neutral.
