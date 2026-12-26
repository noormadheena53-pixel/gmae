import 'dart:math' as math;
import 'dart:ui';
import 'mesh3d.dart';
import 'vec3.dart';

class Camera3D {
  Vec3 position;
  double yaw;
  double pitch;
  double fov;

  Camera3D({
    required this.position,
    this.yaw = 0.0,
    this.pitch = 0.35,
    this.fov = 520.0,
  });
}

class _ProjectedTri {
  final Offset p0;
  final Offset p1;
  final Offset p2;
  final double depth;
  final Color color;

  const _ProjectedTri(this.p0, this.p1, this.p2, this.depth, this.color);
}

/// Software 3D low-poly renderer using painter's algorithm and flat shading.
class Renderer3D {
  static void render({
    required Canvas canvas,
    required Size size,
    required Camera3D camera,
    required List<Face3D> faces,
    required Vec3 sunDir,
    required double dayFactor,
    required List<Vec3> campfirePositions,
  }) {
    final cosYaw = math.cos(-camera.yaw);
    final sinYaw = math.sin(-camera.yaw);
    final cosPitch = math.cos(camera.pitch);
    final sinPitch = math.sin(camera.pitch);
    final halfW = size.width * 0.5;
    final halfH = size.height * 0.5;
    final scale = math.min(size.width, size.height) / 420.0;
    final fov = camera.fov * scale;

    Vec3 toCameraSpace(Vec3 world) {
      final dx = world.x - camera.position.x;
      final dy = world.y - camera.position.y;
      final dz = world.z - camera.position.z;
      // Rotate around Y (yaw)
      final rx = dx * cosYaw - dz * sinYaw;
      final rz = dx * sinYaw + dz * cosYaw;
      // Rotate around X (pitch)
      final ry = dy * cosPitch - rz * sinPitch;
      final fz = dy * sinPitch + rz * cosPitch;
      return Vec3(rx, ry, fz);
    }

    final projected = <_ProjectedTri>[];
    const nearPlane = 0.35;
    const maxDistSq = 68.0 * 68.0;

    for (final face in faces) {
      final center = face.center;
      final distSq = (center - camera.position).lengthSq;
      if (distSq > maxDistSq) continue;

      final ca = toCameraSpace(face.a);
      final cb = toCameraSpace(face.b);
      final cc = toCameraSpace(face.c);

      if (ca.z <= nearPlane || cb.z <= nearPlane || cc.z <= nearPlane) {
        continue;
      }

      final sx0 = halfW + (ca.x / ca.z) * fov;
      final sy0 = halfH - (ca.y / ca.z) * fov;
      final sx1 = halfW + (cb.x / cb.z) * fov;
      final sy1 = halfH - (cb.y / cb.z) * fov;
      final sx2 = halfW + (cc.x / cc.z) * fov;
      final sy2 = halfH - (cc.y / cc.z) * fov;

      // Screen-space bounding box culling
      final minX = math.min(sx0, math.min(sx1, sx2));
      final maxX = math.max(sx0, math.max(sx1, sx2));
      final minY = math.min(sy0, math.min(sy1, sy2));
      final maxY = math.max(sy0, math.max(sy1, sy2));
      if (maxX < 0 || minX > size.width || maxY < 0 || minY > size.height) {
        continue;
      }

      // Compute flat-shaded lighting
      Color shaded;
      if (face.emissive) {
        shaded = face.color;
      } else {
        final n = face.normal;
        final sunIntensity = math.max(0.0, n.dot(sunDir));
        final ambient = 0.24 + 0.30 * dayFactor;
        var light = ambient + sunIntensity * (0.20 + 0.55 * dayFactor);

        // Warm campfire point light boost at night
        var fireBoost = 0.0;
        if (campfirePositions.isNotEmpty) {
          for (final fire in campfirePositions) {
            final dSq = (center - fire).lengthSq;
            if (dSq < 100.0) {
              fireBoost += (1.0 - math.sqrt(dSq) / 10.0) * 0.65;
            }
          }
        }
        light = (light + fireBoost).clamp(0.18, 1.15);

        // Subtle distance fog blending into sky/horizon
        final dist = math.sqrt(distSq);
        final fogT = ((dist - 36.0) / 30.0).clamp(0.0, 0.75);
        final fogColor = Color.lerp(
          const Color(0xFF0D1B2A),
          const Color(0xFF87CEEB),
          dayFactor,
        )!;

        final r = ((face.color.r * 255.0) * light + fireBoost * 45)
            .round()
            .clamp(0, 255);
        final g = ((face.color.g * 255.0) * light + fireBoost * 18)
            .round()
            .clamp(0, 255);
        final b = ((face.color.b * 255.0) * light).round().clamp(0, 255);
        final a = (face.color.a * 255.0).round().clamp(0, 255);
        final lit = Color.fromARGB(a, r, g, b);
        shaded = Color.lerp(lit, fogColor, fogT)!;
      }

      final avgDepth = (ca.z + cb.z + cc.z) / 3.0;
      projected.add(_ProjectedTri(
        Offset(sx0, sy0),
        Offset(sx1, sy1),
        Offset(sx2, sy2),
        avgDepth,
        shaded,
      ));
    }

    // Painter's algorithm: farthest first
    projected.sort((a, b) => b.depth.compareTo(a.depth));

    final paint = Paint()..style = PaintingStyle.fill;
    final path = Path();
    for (final tri in projected) {
      paint.color = tri.color;
      path.reset();
      path.moveTo(tri.p0.dx, tri.p0.dy);
      path.lineTo(tri.p1.dx, tri.p1.dy);
      path.lineTo(tri.p2.dx, tri.p2.dy);
      path.close();
      canvas.drawPath(path, paint);
    }
  }
}
