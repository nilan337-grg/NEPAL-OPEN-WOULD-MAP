# Nepal Open World - Phase 1
Engine: Godot 4.3 (free, light, has an Android editor, builds APKs in GitHub Actions).
Files: main.tscn (scene), main.gd (world, player, car, controls), export_presets.cfg (APK).
Later structure: scenes/ scripts/{player,vehicles,traffic,missions,net}/ assets/ data/osm/ server/
Roadmap: 2 joystick, models, more vehicles | 3 OSM roads, traffic | 4 missions
5 Pokhara, other cities | 6 accounts, cloud saves, multiplayer server | 7 graphics | 8 signed release

## Phase 3: multiplayer
Deploy: host `server/` (Docker, or `npm install && npm start`, port 8080) behind HTTPS so the app uses `wss://`. Mount persistent storage at /data. Run one instance.
Play: MENU > ONLINE / CHAT, enter the address, register, type /help.
APK: push to GitHub, open Actions > build, download `nepal-apk`.

## Phase 4: Nepal map
MENU > WORLD MAP / GPS: set a route or fast travel. Helicopter: pick in VEHICLE; JUMP climbs, RUN descends.
Accuracy: town positions are approximate; roads are straight schematic links between highway junctions; scenery and Pokhara layout are not to scale. No OpenStreetMap geometry is included yet.
Redeploy `server/` for this version (fast travel).

## Phase 5
MENU > SETTINGS: graphics presets, resolution, FPS, shadows, textures, effects, adaptive resolution, camera distance, weather. CAM cycles chase, first-person/cockpit, cinematic.
Renderer is OpenGL Compatibility: no SSAO, screen-space reflections or volumetric fog. Snow appears only when flying above 60 m.
