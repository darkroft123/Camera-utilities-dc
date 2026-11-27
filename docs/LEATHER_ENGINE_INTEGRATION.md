# Leather Engine Native Source Integration Guide

This guide provides a step-by-step tutorial on how to integrate **Camera Utilities DC** into a native **Leather Engine** source tree (as well as similar HaxeFlixel / Friday Night Funkin' engines).

---

## Table of Contents
1. [Prerequisites](#1-prerequisites)
2. [Haxelib Configuration](#2-haxelib-configuration)
3. [Updating `Project.xml`](#3-updating-projectxml)
4. [Integration in `PlayState.hx`](#4-integration-in-playstatehx)
5. [Character & Stage Synchronization](#5-character--stage-synchronization)
6. [Accessing the Editor (`ModchartEditor.hx`)](#6-accessing-the-editor-modcharteditorhx)
7. [Verification & Building](#7-verification--building)

---

## 1. Prerequisites

* A working Leather Engine source repository compiling successfully.
* The `Camera-utilities-dc` repository folder.

---

## 2. Haxelib Configuration

Register the library locally with Haxe's package manager so the compiler can locate the classes:

```bash
haxelib dev camera-utilities-dc C:/Path/To/Camera-utilities-dc/src
```

> [!TIP]
> If you relocate the `Camera-utilities-dc` directory, simply re-run this command with the updated path.

Verify the registration:
```bash
haxelib path camera-utilities-dc
```
This should output the path pointing to the `src/` folder of Camera-utilities-dc.

---

## 3. Updating `Project.xml`

Open your root `Project.xml` and declare the conditional compilation definition and the library dependency:

```xml
<!-- Enable Camera Tools -->
<define name="CAMERA_TOOLS" />

<!-- Link camera-utilities-dc haxelib -->
<haxelib name="camera-utilities-dc" if="CAMERA_TOOLS" />
```

> [!NOTE]
> Using `if="CAMERA_TOOLS"` allows you to easily enable or disable the entire camera modchart system simply by commenting or uncommenting `<define name="CAMERA_TOOLS" />`.

---

## 4. Integration in `PlayState.hx`

Open `source/states/PlayState.hx` (or `source/PlayState.hx` depending on your version).

### A. Imports
At the top of the file with other imports:
```haxe
#if CAMERA_TOOLS
import camera.CameraEventHandler;
#end
```

### B. Field Declaration
Inside the `PlayState` class:
```haxe
#if CAMERA_TOOLS
public var cameraEventHandler:CameraEventHandler;
#end
```

### C. Initialization & Song Event Loading in `create()`
Inside `create()`, after the song (`SONG`), characters (`dad`, `boyfriend`), and stage have been instantiated:

```haxe
#if CAMERA_TOOLS
var songFolder = SONG.song.toLowerCase();
var songPath = "song data/" + songFolder;
var mainPath = Paths.json(songPath + "/cameraevents");
var diffPath = Paths.json(songPath + "/cameraevents-" + storyDifficultyStr.toLowerCase());

var targetJson:String = null;
if (Assets.exists(mainPath)) {
    targetJson = Assets.getText(mainPath);
} else if (Assets.exists(diffPath)) {
    targetJson = Assets.getText(diffPath);
}

if (targetJson != null) {
    try {
        var rawData = haxe.Json.parse(targetJson);
        cameraEventHandler = new CameraEventHandler(rawData, camGame, camHUD);
        cameraEventHandler.dad = dad;
        cameraEventHandler.boyfriend = boyfriend;
        cameraEventHandler.stage = stage;
    } catch(e:Dynamic) {
        trace("Error loading cameraevents.json: " + e);
        cameraEventHandler = null;
    }
} else {
    cameraEventHandler = null;
}
#end
```

### D. Per-Frame Update in `update(elapsed)`
Inside `update(elapsed)` of `PlayState`:

```haxe
#if CAMERA_TOOLS
if (cameraEventHandler != null) {
    cameraEventHandler.update(elapsed, curDecStep, defaultCamZoom, defaultHudCamZoom, cameraZoomSpeed);
}
#end
```

### E. Preventing Follow Target Conflict
Leather Engine standard gameplay logic moves `camFollow` towards the singing character. To prevent this logic from fighting against custom modchart events, wrap the standard movement logic with a conditional:

```haxe
#if CAMERA_TOOLS
if (cameraEventHandler == null)
#end
{
    // Original Leather Engine camera following code
    if (PlayState.SONG.moveCamera) {
        // ...
    }
}
```

### F. Memory Cleanup in `destroy()`
When exiting the state:
```haxe
#if CAMERA_TOOLS
cameraEventHandler = null;
#end
```

---

## 5. Character & Stage Synchronization

If your song swaps characters or changes stages mid-song (e.g. `Change Character` or `Change Stage` events):

### Character Swap (`swapCharacterEvent` or similar)
```haxe
#if CAMERA_TOOLS
if (cameraEventHandler != null) {
    cameraEventHandler.dad = dad;
    cameraEventHandler.boyfriend = boyfriend;
}
#end
```

### Stage Swap (`change stage` in `EventHandler.hx`)
```haxe
#if CAMERA_TOOLS
if (game.cameraEventHandler != null) {
    game.cameraEventHandler.stage = game.stage;
}
#end
```

> [!NOTE]
> `CameraEventHandler` also features an internal automatic fallback synchronization checking `state.dad`, `state.boyfriend`, and `state.stage` every frame to safely handle re-instantiated character objects.

---

## 6. Accessing the Editor (`ModchartEditor.hx`)

You can launch the visual timeline editor from a debug keypress in `PlayState.hx`:

```haxe
#if CAMERA_TOOLS
if (FlxG.keys.justPressed.F7) {
    FlxG.sound.music.pause();
    vocals.pause();
    FlxG.switchState(() -> new pages.ModchartEditor());
}
#end
```

Or expose it directly inside your engine's Charting/Debug menu options:

```haxe
case "Camera Editor":
    FlxG.switchState(() -> new pages.ModchartEditor());
```

---

## 7. Verification & Building

1. Compile your build:
   ```bash
   lime test windows
   ```
2. Enter any song.
3. Press the designated key (e.g., `F7`) to open the Camera Modchart Editor.
4. Place events on the timeline, adjust values, and press **Save** or hit `Escape` to test them immediately in gameplay.
