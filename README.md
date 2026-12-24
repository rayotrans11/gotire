# GO TIRE (Flutter)

Offline portrait casual 3D slingshot tire game built completely in Flutter with custom `Canvas` 3D rendering, procedural track generation, synthesized WAV audio, upgrade economy, 3×3 tire merging, daily tasks with AP chests, and versioned JSON persistence.

## Features
- **Custom 3D Perspective Renderer (`lib/render/`, `lib/engine/camera3d.dart`)**:
  - Perspective projection, near-plane polygon clipping, backface culling, Lambert directional shading (`lightDir = normalize(-0.4, 1, -0.5)`), sky-fog blending (60–180 m), soft oval ground shadows, and 24-segment rolling tire mesh with steering lean and spin.
  - Snowy winter mountain backdrop, cliff silhouette, dark asphalt road with yellow edge lines & dashed center line, snow-capped pine trees, faceted rocks, snowy bushes, lake patches, red 100 m distance signs, and the concrete bullseye wall at 4000 m.
- **Gameplay & Fixed-Step Physics (`lib/engine/physics.dart`, `track_generator.dart`)**:
  - `Ticker` loop with fixed `1/120 s` step (frame delta capped at `0.1 s`).
  - Giant steel slingshot with stretching rubber band, horizontal aiming (±12°), pull-down charge (`< 0.15` cancels).
  - Swept obstacle collision detection preventing tunnelling even at 120 m/s.
  - Seeded procedural tracks leaving a guaranteed ≥ 2 m passable gap on every row; heavy obstacles (cars, boulders) appear after 300 m; boost pads appear roughly every 150 m.
- **Economy, Upgrades & Merge**:
  - Upgrades: `Power`, `Grip`, `Income`.
  - 3×3 merge grid with 10 distinct glossy tire tiers (Rubber → Steel Disc → Wooden Cart → Tractor → Sprinkle Donut → Cheese Wheel → Monster Truck → Stone Wheel → Neon → Golden). Highest tier equips automatically.
  - Last-tire deletion protection and trash drop target.
- **Daily Tasks & Energy**:
  - 6 daily tasks resetting at local midnight with AP progress bar and chests at 25/50/75/100% (20, 30, 50, 100 gems).
  - Max 10 energy regenerating +1 every 5 minutes using saved timestamps (50 gems to refill).
- **Audio & Feedback**:
  - Original synthesized WAV sound effects generated via `tool/generate_audio.dart` into `assets/audio/` (`launch`, `roll`, `small_hit`, `big_hit`, `coin`, `merge`, `button`, `record`) plus haptics.
- **Ads Abstraction**:
  - `RewardedAd` interface shipped with `FakeRewardedAd` (3 s countdown dialog).

## Architecture Notes & Defaults Chosen
- When dragging a tire onto a **different** tier on the merge grid, the two tires swap positions for smooth mobile ergonomics.
- The home screen renders the live 3D slingshot world behind the floating UI; tapping `DRAG TO AIM` or `TAP TO PLAY` enters active aiming & rolling on `PlayScreen`.
- `Daily` task **Play Time** accumulates in 5-second batches while the app is open, and all game state persists on every mutation and on app pause/backgrounding.
- All UI uses bold `w900` outlined typography (`OutlinedText`), golden-bordered (`#FFC857` 4 px) glossy `#126E82 → #0B4F63` panels, and chunky beveled buttons with press-down shadow sink.

## Running
```bash
dart run tool/generate_audio.dart   # regenerate WAV audio assets if needed
flutter pub get
flutter analyze
flutter test
flutter run --release
```
