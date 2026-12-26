import 'dart:math' as math;
import 'dart:ui';
import '../engine/mesh3d.dart';
import '../engine/vec3.dart';

enum WorldObjectType {
  tree,
  rock,
  berryBush,
  campfire,
  woodenWall,
}

class WorldObject {
  final int id;
  final WorldObjectType type;
  final Vec3 pos;
  final double yaw;
  final double scale;
  int hp;
  final int maxHp;

  WorldObject({
    required this.id,
    required this.type,
    required this.pos,
    this.yaw = 0.0,
    this.scale = 1.0,
    required this.hp,
  }) : maxHp = hp;

  void appendFaces(List<Face3D> faces, double animTime) {
    switch (type) {
      case WorldObjectType.tree:
        final s = scale;
        // Trunk
        MeshBuilder.addBox(
          faces,
          cx: pos.x,
          y0: pos.y,
          cz: pos.z,
          w: 0.45 * s,
          h: 1.8 * s,
          d: 0.45 * s,
          color: const Color(0xFF6D4C41),
          yaw: yaw,
        );
        // 2-tier low-poly pine foliage
        MeshBuilder.addCone(
          faces,
          cx: pos.x,
          y0: pos.y + 1.3 * s,
          cz: pos.z,
          radius: 1.55 * s,
          height: 2.0 * s,
          color: const Color(0xFF2E7D32),
          sides: 5,
          yaw: yaw,
        );
        MeshBuilder.addCone(
          faces,
          cx: pos.x,
          y0: pos.y + 2.4 * s,
          cz: pos.z,
          radius: 1.15 * s,
          height: 1.8 * s,
          color: const Color(0xFF43A047),
          sides: 5,
          yaw: yaw + 0.4,
        );
        break;

      case WorldObjectType.rock:
        MeshBuilder.addBoulder(
          faces,
          cx: pos.x,
          y0: pos.y,
          cz: pos.z,
          radius: 1.05 * scale,
          height: 1.15 * scale,
          color: const Color(0xFF78909C),
          sides: 5,
          yaw: yaw,
        );
        break;

      case WorldObjectType.berryBush:
        MeshBuilder.addBoulder(
          faces,
          cx: pos.x,
          y0: pos.y,
          cz: pos.z,
          radius: 0.85 * scale,
          height: 0.9 * scale,
          color: const Color(0xFF388E3C),
          sides: 5,
          yaw: yaw,
        );
        // Bright red berries
        MeshBuilder.addBox(
          faces,
          cx: pos.x + 0.32,
          y0: pos.y + 0.55,
          cz: pos.z + 0.25,
          w: 0.22,
          h: 0.22,
          d: 0.22,
          color: const Color(0xFFE53935),
        );
        MeshBuilder.addBox(
          faces,
          cx: pos.x - 0.28,
          y0: pos.y + 0.48,
          cz: pos.z - 0.2,
          w: 0.22,
          h: 0.22,
          d: 0.22,
          color: const Color(0xFFE53935),
        );
        break;

      case WorldObjectType.campfire:
        // Stone ring base
        MeshBuilder.addBoulder(
          faces,
          cx: pos.x,
          y0: pos.y,
          cz: pos.z,
          radius: 0.75,
          height: 0.28,
          color: const Color(0xFF546E7A),
          sides: 6,
        );
        // Logs
        MeshBuilder.addBox(
          faces,
          cx: pos.x,
          y0: pos.y + 0.1,
          cz: pos.z,
          w: 0.9,
          h: 0.2,
          d: 0.2,
          color: const Color(0xFF4E342E),
          yaw: 0.5,
        );
        // Animated flickering flame
        final flicker = 0.85 + 0.25 * math.sin(animTime * 9.0 + id);
        MeshBuilder.addCone(
          faces,
          cx: pos.x,
          y0: pos.y + 0.2,
          cz: pos.z,
          radius: 0.38,
          height: 1.05 * flicker,
          color: const Color(0xFFFF9800),
          sides: 4,
          yaw: animTime * 1.5,
          emissive: true,
        );
        MeshBuilder.addCone(
          faces,
          cx: pos.x,
          y0: pos.y + 0.25,
          cz: pos.z,
          radius: 0.22,
          height: 0.65 * flicker,
          color: const Color(0xFFFFEB3B),
          sides: 4,
          yaw: -animTime * 2.0,
          emissive: true,
        );
        break;

      case WorldObjectType.woodenWall:
        MeshBuilder.addBox(
          faces,
          cx: pos.x,
          y0: pos.y,
          cz: pos.z,
          w: 2.2,
          h: 1.8,
          d: 0.45,
          color: const Color(0xFF8D6E63),
          yaw: yaw,
        );
        break;
    }
  }
}

class Enemy {
  final int id;
  Vec3 pos;
  double yaw;
  int hp;
  double attackCooldown;

  Enemy({
    required this.id,
    required this.pos,
    this.yaw = 0.0,
    this.hp = 40,
    this.attackCooldown = 0.0,
  });

  void appendFaces(List<Face3D> faces, double animTime) {
    final bob = math.sin(animTime * 6.0 + id) * 0.08;
    // Shadow wolf / island stalker body
    MeshBuilder.addBox(
      faces,
      cx: pos.x,
      y0: pos.y + 0.25 + bob,
      cz: pos.z,
      w: 0.85,
      h: 0.7,
      d: 1.25,
      color: const Color(0xFF263238),
      yaw: yaw,
    );
    // Head
    final hx = pos.x + math.sin(yaw) * 0.65;
    final hz = pos.z + math.cos(yaw) * 0.65;
    MeshBuilder.addBox(
      faces,
      cx: hx,
      y0: pos.y + 0.6 + bob,
      cz: hz,
      w: 0.62,
      h: 0.55,
      d: 0.62,
      color: const Color(0xFF37474F),
      yaw: yaw,
    );
    // Glowing red eyes
    final ex = pos.x + math.sin(yaw) * 0.96;
    final ez = pos.z + math.cos(yaw) * 0.96;
    MeshBuilder.addBox(
      faces,
      cx: ex,
      y0: pos.y + 0.85 + bob,
      cz: ez,
      w: 0.36,
      h: 0.12,
      d: 0.1,
      color: const Color(0xFFFF1744),
      yaw: yaw,
      emissive: true,
    );
  }
}

/// Procedural heightmap and terrain mesh generator for the survival island.
class IslandTerrain {
  static const double islandRadius = 38.0;
  static const double gridStep = 4.0;
  static const int gridHalf = 11; // -44 to +44

  static double heightAt(double x, double z) {
    final r = math.sqrt(x * x + z * z);
    if (r >= islandRadius) return -0.6;
    final norm = 1.0 - (r / islandRadius);
    final base = math.pow(norm, 1.35) * 4.8;
    final hills =
        math.sin(x * 0.18) * math.cos(z * 0.18) * 1.15 * norm +
        math.sin(x * 0.42 + z * 0.31) * 0.35 * norm;
    return math.max(-0.4, base + hills - 0.15);
  }

  static Color _colorForHeight(double avgY) {
    if (avgY < 0.05) return const Color(0xFF0288D1); // Shallow ocean
    if (avgY < 0.75) return const Color(0xFFE6C88A); // Sand beach
    if (avgY < 2.2) return const Color(0xFF66BB6A); // Lush grass
    if (avgY < 3.6) return const Color(0xFF43A047); // Highland grass
    return const Color(0xFF78909C); // Rocky peak
  }

  static List<Face3D> buildTerrainFaces() {
    final faces = <Face3D>[];
    for (int gx = -gridHalf; gx < gridHalf; gx++) {
      for (int gz = -gridHalf; gz < gridHalf; gz++) {
        final x0 = gx * gridStep;
        final z0 = gz * gridStep;
        final x1 = (gx + 1) * gridStep;
        final z1 = (gz + 1) * gridStep;

        final y00 = math.max(0.0, heightAt(x0, z0));
        final y10 = math.max(0.0, heightAt(x1, z0));
        final y01 = math.max(0.0, heightAt(x0, z1));
        final y11 = math.max(0.0, heightAt(x1, z1));

        final p00 = Vec3(x0, y00, z0);
        final p10 = Vec3(x1, y10, z0);
        final p01 = Vec3(x0, y01, z1);
        final p11 = Vec3(x1, y11, z1);

        final avg1 = (y00 + y10 + y11) / 3.0;
        final avg2 = (y00 + y11 + y01) / 3.0;

        faces.add(Face3D(p00, p01, p11, _colorForHeight(avg2)));
        faces.add(Face3D(p00, p11, p10, _colorForHeight(avg1)));
      }
    }
    return faces;
  }
}
