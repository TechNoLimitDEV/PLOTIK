# Original art and sound

PLOTIK creates geometry and sound at runtime. Source locations are relative to the project root.

| Content | Source |
|---|---|
| Raft, fittings, wildlife, crew | [game/art.gd](../game/art.gd) |
| Islands and vegetation | [game/view.gd](../game/view.gd) |
| Ocean, sky | [water](../game/ocean.gdshader) · [clouds](../game/sky.gdshader) |
| Procedural audio | [game/sound.gd](../game/sound.gd) |
| Launcher animation | [launcher/background.gdshader](../launcher/background.gdshader) |

Godot's runtime and default typeface are supplied by the official engine templates. See [Godot license and third-party notices](https://godotengine.org/license/).

## Stride renderer

The main client builds original indexed geometry from [Surface.cs](../game/Stride/Surface.cs) and [Archipelago.cs](../game/Stride/Archipelago.cs). Sailcloth, timber, ropes, segmented palms, island ground and wildlife share the Stride material pipeline. [Sea.cs](../game/Stride/Sea.cs) updates wave vertices and normals and generates the atmospheric dome. [Interface.cs](../game/Stride/Interface.cs) draws a bilingual HUD from an embedded glyph atlas. The Godot art and audio listed above remain in the compatibility client.
