# Isle Survive 3D

A 3D Low-Poly Open World Survival Island game built with **Flutter (Dart)** and configured for automatic **Android APK** builds via **GitHub Actions**.

## Features
- **3D Low-Poly Open World:** Procedural island terrain with sandy beaches, grassy hills, rocky peak, and surrounding ocean.
- **Day & Night Cycle:** Dynamic sky, stars at night, and flickering campfire lighting.
- **Resource Gathering & Crafting:**
  - Chop trees for **Wood**, mine boulders for **Stone**, and harvest bushes for **Berries**.
  - Craft **Campfires** (warmth & healing), **Wooden Walls** (defense), and a **Stone Axe** (2x gather & attack).
- **Night Stalkers:** Shadow wolves spawn at night; fight them off or build walls and stay near your campfire!
- **Mobile Controls:** Left virtual joystick to move, drag screen to rotate camera, Sprint, Eat, Craft, and Hit buttons, plus a live Minimap.

## How to Build the APK on GitHub
1. Create a new repository on GitHub and push this entire project folder to `main`.
2. Open the **Actions** tab in your GitHub repository.
3. The **Build Android APK** workflow (`.github/workflows/build-apk.yml`) will run automatically.
4. Once finished, download `isle-survive-3d-apk` from the **Artifacts** section at the bottom of the workflow run, unzip it, and install `app-release.apk` on your Android phone!
