# Camera Utilities DC (`camera-utilities-dc`)

An advanced camera events, cinematic modcharts, and real-time visual timeline editor library for **Friday Night Funkin' (Leather Engine)** and compatible HaxeFlixel engines.

---

## 🌟 Key Features

* 🎬 **Visual Timeline Editor (`ModchartEditor`)**:
  * Interactive grid-based event placement synchronized with song conductor and playback.
  * Real-time camera preview (`EditorPreviewCameraComponent`) reflecting changes instantly.
  * Vertical timeline scrolling, horizontal timeline zooming (`Ctrl + Mouse Wheel`), and beat snapping.
  * Scrollable easing dropdown with a dedicated visual scrollbar and 41 easing curves (`EaseUtils`).
  * Stepper controls (`FlxUINumericStepper`) for recurring periodic events (`Repeat count`, `Beats gap`).
  * Seamless `cameraevents.json` import, export, and auto-save capabilities.
* ⚡ **High-Performance Evaluator (`ModifierEvaluator`)**:
  * Precomputed track values for smooth per-frame camera updates.
  * Precise interpolation (`tween`) and instant triggers (`set`).
  * 3D Perlin noise (`PerlinNoise`), pulse shakes (`bump`), character focus tracking (`trackDad`, `trackBf`, `turnDad`, `turnBf`), tilt angles (`angle`), dynamic zoom, and rigid camera lock (`stopFollow`).
* 🔁 **Recurring Events Engine (`repeat`)**:
  * Automatically repeats events at customizable beat intervals without cluttering the timeline with duplicate blocks.
* 🔌 **Clean Conditional Integration (`#if CAMERA_TOOLS`)**:
  * Modular design easily enabled or disabled via flags in `Project.xml`.

---

## 📐 Architecture Diagram

```
                        ┌───────────────────────────────┐
                        │      cameraevents.json        │
                        └───────────────┬───────────────┘
                                        │
                 ┌──────────────────────┴──────────────────────┐
                 ▼                                             ▼
    ┌──────────────────────────┐                  ┌──────────────────────────┐
    │     ModchartEditor       │                  │    CameraEventHandler    │
    │  (Timeline & Preview UI) │                  │     (PlayState Runtime)  │
    └────────────┬─────────────┘                  └────────────┬─────────────┘
                 │                                             │
                 └──────────────────────┬──────────────────────┘
                                        ▼
                        ┌───────────────────────────────┐
                        │       ModifierEvaluator       │
                        │     (Calculation & Easing)    │
                        └───────────────┬───────────────┘
                                        ▼
                        ┌───────────────────────────────┐
                        │   camGame / camHUD (Flixel)   │
                        │   Scroll, Zoom, Angle & Bump  │
                        └───────────────────────────────┘
```

---

## 🕹️ Modifiers Quick Reference

| Modifier | Value Type | Description |
| :--- | :---: | :--- |
| `camZoom` | Multiplier | Multiplies the base game camera zoom (e.g., `1.2` = zoom in, `0.8` = zoom out). |
| `camPosX` | Pixels | Offsets the camera horizontally (relative to the active target). |
| `camPosY` | Pixels | Offsets the camera vertically. |
| `camAngle` | Degrees | Rotates the game camera smoothly. |
| `cameraBump` | Zoom Impulse | Adds an instantaneous pulse to zoom that decays back to the base value. |
| `cameraBumpX` | Position X Impulse | Instantaneous horizontal jolt recovering smoothly. |
| `cameraBumpY` | Position Y Impulse | Instantaneous vertical jolt recovering smoothly. |
| `cameraBumpAngle` | Angle Impulse | Instantaneous rotational jolt recovering smoothly. |
| `cameracenter` | Boolean (`1` / `0`) | Forces the camera to the center of the stage, overriding character focus. |
| `turnDad` | Boolean (`1` / `0`) | Directs camera target strictly to the opponent (`dad`). |
| `turnBf` | Boolean (`1` / `0`) | Directs camera target strictly to the player (`boyfriend`). |
| `trackDad` | Boolean (`1` / `0`) | Offsets camera following the opponent's singing directional notes. |
| `trackBf` | Boolean (`1` / `0`) | Offsets camera following Boyfriend's singing directional notes. |
| `cameraFly` | Scale | Continuous sinusoidal floating movement simulating a handheld/suspended camera. |
| `cameraPerlin` | Global Intensity | Organic 3D Perlin noise shake applied across position and rotation axes. |
| `cameraPerlinSpeed` | Multiplier | Speed multiplier for the Perlin noise generator. |
| `cameraPerlinX` | Intensity X | Isolated Perlin shake along the horizontal axis. |
| `cameraPerlinY` | Intensity Y | Isolated Perlin shake along the vertical axis. |
| `cameraPerlinAngle`| Intensity Angle | Isolated Perlin shake along the rotation axis. |
| `stopFollow` | Boolean (`1` / `0`) | **Freezes** camera position in place, ignoring gameplay character camera targeting. |

---

## 🚀 Leather Engine Native Source Integration

For the complete step-by-step code tutorial, please check:
👉 **[Leather Engine Integration Guide](docs/LEATHER_ENGINE_INTEGRATION.md)**

### Summary in 4 Steps:

1. **Register the library locally with haxelib:**
   ```bash
   haxelib dev camera-utilities-dc ./Camera-utilities-dc/src
   ```

2. **Add compiler definitions to `Project.xml`:**
   ```xml
   <define name="CAMERA_TOOLS" />
   <haxelib name="camera-utilities-dc" if="CAMERA_TOOLS" />
   ```

3. **Initialize in `PlayState.hx`:**
   ```haxe
   #if CAMERA_TOOLS
   import camera.CameraEventHandler;
   #end
   ```
   * In `create()`: Load the song's JSON with `new CameraEventHandler(...)`.
   * In `update(elapsed)`: Invoke `cameraEventHandler.update(elapsed, curDecStep, defaultCamZoom, defaultHudCamZoom, cameraZoomSpeed)`.

4. **Access the Timeline Editor:**
   * Open `ModchartEditor` via charting/debug menus or a hotkey (`F7`):
     ```haxe
     FlxG.switchState(() -> new pages.ModchartEditor());
     ```

---

## ⌨️ Editor Shortcuts (`ModchartEditor`)

* **Left Click:** Select timeline event / Place new event on the grid.
* **Drag Event Block:** Adjust beat timing or move across modifier tracks.
* **Mouse Wheel:** Scroll timeline vertically / Scroll dropdown lists.
* **`Ctrl + Mouse Wheel`:** Zoom timeline horizontally.
* **`Ctrl + C` / `Ctrl + V`:** Copy and paste events at the cursor position.
* **`Delete` / `Backspace`:** Delete the selected event block.
* **`Spacebar`:** Play / pause song playback.
* **`Escape`:** Exit the editor and return to gameplay.

---

## 📄 `cameraevents.json` File Structure

Song camera events are saved automatically at:
`mods/<YourMod>/data/song data/<song-name>/cameraevents.json`

Example structure:
```json
{
	"modifiers": [
		{ "name": "Zoom", "modifier": "camZoom", "value": 1, "type": "tween" },
		{ "name": "Stop Follow", "modifier": "stopFollow", "value": 0, "type": "set" }
	],
	"placements": [
		{
			"beat": 16.0,
			"modifierRef": "Zoom",
			"value": 1.35,
			"type": "tween",
			"duration": 4.0,
			"ease": "cubeOut",
			"repeat": [true, 4, 1.0]
		},
		{
			"beat": 32.0,
			"modifierRef": "Stop Follow",
			"value": 1,
			"type": "set"
		}
	],
	"songStart": {
		"modifierRef": "cameracenter",
		"value": 1,
		"type": "set",
		"duration": 1,
		"ease": "linear"
	}
}
```
