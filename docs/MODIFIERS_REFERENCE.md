# Camera Modifiers Reference

Comprehensive technical reference of all camera modifiers, event types, easing curves, and repeat capabilities supported by **Camera Utilities DC**.

---

## 📋 Modifiers Catalog

### 1. Zoom & Impulse Controls
* **`camZoom`**:
  * **Value Type**: Float multiplier (`1.0` = default, `1.2` = zoom in, `0.8` = zoom out).
  * **Behavior**: Controls continuous base game camera zoom level.
* **`cameraBump`**:
  * **Value Type**: Additive float (e.g. `0.05`, `0.1`).
  * **Behavior**: Beat-hit style zoom punch that rapidly decays back to the base zoom level.
* **`cameraBumpX`** / **`cameraBumpY`**:
  * **Value Type**: Float pixels.
  * **Behavior**: Instantaneous physical jolt along the X or Y axis recovering smoothly.
* **`cameraBumpAngle`**:
  * **Value Type**: Degrees.
  * **Behavior**: Instantaneous angular rotational kick recovering smoothly.
* **`shakebumpmodifier`** / **`shakeBump`**:
  * **Value Type**: Float strength (e.g. `1`, `3`, `5`).
  * **Behavior**: Curved camera bump position movement along X and Y based on the BarrelBlur shader formula (`sin(s + 1.0) * (s * 15)`, `cos(s + 1.0) * (s * 15)`) that sweeps an arc and recovers smoothly back to 0.

---

### 2. Positioning & Tilt
* **`camPosX`** / **`camPosY`**:
  * **Value Type**: Pixels relative to active target point.
  * **Behavior**: Offsets camera view along horizontal and vertical axes.
* **`camAngle`**:
  * **Value Type**: Degrees (positive = clockwise, negative = counter-clockwise).
  * **Behavior**: Rotates the game camera smoothly based on duration and easing.

---

### 3. Character Focus & Target Controls
* **`cameracenter`**:
  * **Value Type**: `1` (enabled) or `0` (disabled).
  * **Behavior**: Forces camera focus to the center between Boyfriend and Dad (or center of the stage).
* **`turnDad`**:
  * **Value Type**: `1` (enabled) or `0` (disabled).
  * **Behavior**: Directly snaps target focus onto the opponent (`dad`).
* **`turnBf`**:
  * **Value Type**: `1` (enabled) or `0` (disabled).
  * **Behavior**: Directly snaps target focus onto the player (`boyfriend`).
* **`trackDad`** / **`trackBf`**:
  * **Value Type**: `1` (enabled) or `0` (disabled).
  * **Behavior**: Offsets camera following singing notes (Left, Down, Up, Right) of the respective character.
* **`stopFollow`**:
  * **Value Type**: `1` (lock camera) or `0` (unlock camera).
  * **Behavior**: **Rigidly freezes** the camera in its current coordinates. Gameplay character singing and turn switches will no longer move the camera. Other modifiers (zoom, bump, rotation, shakes) continue functioning normally.

---

### 4. Cinematic Effects & 3D Perlin Noise
* **`cameraFly`**:
  * **Value Type**: Scale intensity (e.g. `1.0`).
  * **Behavior**: Continuous sinusoidal floating motion simulating a handheld suspended camera.
* **`cameraPerlin`**:
  * **Value Type**: Global intensity (e.g. `0.5` to `2.0`).
  * **Behavior**: Organic pseudo-random camera shake powered by 3D Perlin noise across all axes simultaneously.
* **`cameraPerlinSpeed`**:
  * **Value Type**: Speed multiplier (default `1.5`).
* **`cameraPerlinX`** / **`cameraPerlinY`** / **`cameraPerlinAngle`**:
  * **Value Type**: Axis-isolated intensity values.

---

## ⚙️ Event Execution Types (`type`)

1. **`set`**:
   * Instant assignment. At the trigger beat, the property immediately takes the target value.
   * Duration and easing are bypassed.
2. **`tween`**:
   * Smooth continuous interpolation over the specified duration (`duration` in beats) using the assigned easing curve.

---

## 🔁 Recurring Event Engine (`repeat`)

Enables recurring periodic modchart events without duplicating blocks across the timeline:

* **Activation**: `Repeat` checkbox in the editor panel.
* **Repeat count (`editRepeatCountStepper`)**: Number of additional executions (e.g. `3` repeats 3 extra times after the initial event, executing 4 times in total).
* **Beats between repeats (`editRepeatGapStepper`)**: Interval in beats between repetitions (e.g. `1.0` every beat, `4.0` every measure, `0.25` every step).

---

## 📈 Supported Easing Curves (41 Equations)

The scrollable easing dropdown supports all 41 curves in `atoms.EaseUtils.list`:

```
linear
quadOut,        quadIn,        quadInOut
cubicOut,       cubicIn,       cubicInOut
cubeOut,        cubeIn,        cubeInOut
quartOut,       quartIn,       quartInOut
quintOut,       quintIn,       quintInOut
sineOut,        sineIn,        sineInOut
expoOut,        expoIn,        expoInOut
backOut,        backIn,        backInOut
bounceOut,      bounceIn,      bounceInOut
circOut,        circIn,        circInOut
elasticOut,     elasticIn,     elasticInOut
smoothStepOut,  smoothStepIn,  smoothStepInOut
smootherStepOut,smootherStepIn,smootherStepInOut
classic
```
