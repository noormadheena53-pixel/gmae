import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../engine/renderer3d.dart';
import '../engine/vec3.dart';
import '../game/game_state.dart';
import '../game/world_data.dart';

class WorldPainter extends CustomPainter {
  final GameState state;

  WorldPainter(this.state);

  @override
  void paint(Canvas canvas, Size size) {
    final day = state.dayFactor;

    // 1. Dynamic Sky Gradient
    final skyTop = Color.lerp(
      const Color(0xFF070D19),
      const Color(0xFF1E88E5),
      day,
    )!;
    final skyBottom = Color.lerp(
      const Color(0xFF1B2838),
      const Color(0xFF90CAF9),
      day,
    )!;

    final skyPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [skyTop, skyBottom],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), skyPaint);

    // Stars at night
    if (day < 0.45) {
      final starAlpha = ((0.45 - day) / 0.45 * 220).round().clamp(0, 220);
      final starPaint = Paint()..color = Color.fromARGB(starAlpha, 255, 255, 255);
      for (int i = 0; i < 28; i++) {
        final sx = ((i * 197 + 31) % 100) / 100.0 * size.width;
        final sy = ((i * 113 + 17) % 45) / 100.0 * size.height;
        canvas.drawCircle(Offset(sx, sy), (i % 2) + 1.0, starPaint);
      }
    }

    // 2. Ocean horizon band
    final horizonY = size.height * (0.48 + (state.cameraPitch - 0.35) * 0.45);
    final oceanColor = Color.lerp(
      const Color(0xFF0A2239),
      const Color(0xFF0277BD),
      day,
    )!;
    canvas.drawRect(
      Rect.fromLTWH(0, horizonY, size.width, size.height - horizonY),
      Paint()..color = oceanColor,
    );

    // 3. 3rd-person follow camera
    const camDist = 8.2;
    const camHeight = 4.6;
    final camX = state.playerPos.x - math.sin(state.cameraYaw) * camDist;
    final camZ = state.playerPos.z - math.cos(state.cameraYaw) * camDist;
    final camY = state.playerPos.y + camHeight;

    final camera = Camera3D(
      position: Vec3(camX, camY, camZ),
      yaw: state.cameraYaw,
      pitch: state.cameraPitch,
    );

    final campfirePositions = state.objects
        .where((o) => o.type == WorldObjectType.campfire)
        .map((o) => o.pos + const Vec3(0, 0.8, 0))
        .toList();

    // 4. Render 3D Low-Poly World
    Renderer3D.render(
      canvas: canvas,
      size: size,
      camera: camera,
      faces: state.buildFrameFaces(),
      sunDir: state.sunDirection,
      dayFactor: day,
      campfirePositions: campfirePositions,
    );

    // 5. Minimap in top-right corner
    _drawMinimap(canvas, size);
  }

  void _drawMinimap(Canvas canvas, Size size) {
    const mapRadius = 42.0;
    final center = Offset(size.width - mapRadius - 14, mapRadius + 14);
    const scale = mapRadius / IslandTerrain.islandRadius;

    // Ocean ring
    canvas.drawCircle(
      center,
      mapRadius + 3,
      Paint()..color = Colors.black.withOpacity(0.55),
    );
    // Island circle
    canvas.drawCircle(
      center,
      mapRadius * 0.92,
      Paint()..color = const Color(0xFF4CAF50).withOpacity(0.8),
    );

    // Campfires
    final firePaint = Paint()..color = Colors.orangeAccent;
    for (final obj in state.objects) {
      if (obj.type == WorldObjectType.campfire) {
        canvas.drawCircle(
          Offset(center.dx + obj.pos.x * scale, center.dy - obj.pos.z * scale),
          3.0,
          firePaint,
        );
      }
    }

    // Enemies
    final enemyPaint = Paint()..color = Colors.redAccent;
    for (final e in state.enemies) {
      canvas.drawCircle(
        Offset(center.dx + e.pos.x * scale, center.dy - e.pos.z * scale),
        2.8,
        enemyPaint,
      );
    }

    // Player dot
    canvas.drawCircle(
      Offset(
        center.dx + state.playerPos.x * scale,
        center.dy - state.playerPos.z * scale,
      ),
      3.5,
      Paint()..color = Colors.white,
    );
  }

  @override
  bool shouldRepaint(covariant WorldPainter oldDelegate) => true;
}
