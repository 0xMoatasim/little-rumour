# Little Rumour

**One pigeon. Zero manners.**

A lighthearted, non-violent 3D comedy game built in **Godot 4.8** (OpenGL 3.3 Compatibility renderer) with low-poly assets sculpted in **Blender 5.3**.

## Playable Worlds (All Open From Launch)
1. **Sunlit Old Town** — Cobblestone square, Koi Pond, Clock Tower, and Mayor finale.
2. **Skyline Airport** — Split-flap departures board, Gate B PA booth, Luggage Carousel, and crosswind gusts.
3. **Swiss Alpine Village** — Terraced chalets, grounded cable-car lift, Echo Horn, giant cheese wheel, and Hot-Spring Spa finale.
4. **Harbor Night Market** — Twilight lantern stalls, rotating cargo crane, tugboat foghorn, and inflatable Duck Raft finale.
5. **Grand Sky Station** — *Coming Soon.*

## Controls
| Action | Keyboard + Mouse | Controller |
|---|---|---|
| Move | `WASD` / Arrows | Left Stick |
| Fly / Flap | `Space` | `A` |
| Dive Boost | `Shift` | `LT` |
| Hover | `Q` | `LB` |
| Drop Letter | `Left Click` / `E` | `X` / `RT` |
| Swoop Tease | `Right Click` / `F` | `B` |
| Chirp | `C` | `Y` |
| Pause / Settings | `Esc` | `Start` |

## Testing & Release Build
```powershell
# Headless import & checks
C:\Godot\Godot_v4.8-stable_win64_console.exe --headless --path . --import --quit
C:\Godot\Godot_v4.8-stable_win64_console.exe --headless --path . --script res://tools/tests/sanity_check.gd
C:\Godot\Godot_v4.8-stable_win64_console.exe --headless --path . --script res://tools/tests/stress_check.gd

# Automated Web (HTML5) + Windows Desktop export & zip validation
.\tools\build_release.ps1
```
