import 'dart:math' as math;
import 'dart:ui';
import 'vec3.dart';

/// A single triangle in 3D world space with a base color and shading options.
class Face3D {
  final Vec3 a;
  final Vec3 b;
  final Vec3 c;
  final Color color;
  final bool emissive;

  const Face3D(
    this.a,
    this.b,
    this.c,
    this.color, {
    this.emissive = false,
  });

  Vec3 get center => Vec3(
        (a.x + b.x + c.x) / 3.0,
        (a.y + b.y + c.y) / 3.0,
        (a.z + b.z + c.z) / 3.0,
      );

  Vec3 get normal => (b - a).cross(c - a).normalized();
}

/// Helper builders for low-poly 3D primitives.
class MeshBuilder {
  /// Appends a 3D box centered horizontally at (cx, cz) with base at y0.
  static void addBox(
    List<Face3D> faces, {
    required double cx,
    required double y0,
    required double cz,
    required double w,
    required double h,
    required double d,
    required Color color,
    double yaw = 0.0,
    bool emissive = false,
  }) {
    final hw = w * 0.5;
    final hd = d * 0.5;
    Vec3 rot(double lx, double ly, double lz) {
      final v = yaw == 0.0 ? Vec3(lx, ly, lz) : Vec3(lx, ly, lz).rotateY(yaw);
      return Vec3(cx + v.x, y0 + v.y, cz + v.z);
    }

    final p0 = rot(-hw, 0, -hd);
    final p1 = rot(hw, 0, -hd);
    final p2 = rot(hw, 0, hd);
    final p3 = rot(-hw, 0, hd);
    final p4 = rot(-hw, h, -hd);
    final p5 = rot(hw, h, -hd);
    final p6 = rot(hw, h, hd);
    final p7 = rot(-hw, h, hd);

    // Top
    faces.add(Face3D(p4, p7, p6, color, emissive: emissive));
    faces.add(Face3D(p4, p6, p5, color, emissive: emissive));
    // Front (+Z)
    faces.add(Face3D(p3, p2, p6, color, emissive: emissive));
    faces.add(Face3D(p3, p6, p7, color, emissive: emissive));
    // Back (-Z)
    faces.add(Face3D(p1, p0, p4, color, emissive: emissive));
    faces.add(Face3D(p1, p4, p5, color, emissive: emissive));
    // Left (-X)
    faces.add(Face3D(p0, p3, p7, color, emissive: emissive));
    faces.add(Face3D(p0, p7, p4, color, emissive: emissive));
    // Right (+X)
    faces.add(Face3D(p2, p1, p5, color, emissive: emissive));
    faces.add(Face3D(p2, p5, p6, color, emissive: emissive));
  }

  /// Appends a low-poly cone/pyramid (e.g., pine foliage or campfire flame).
  static void addCone(
    List<Face3D> faces, {
    required double cx,
    required double y0,
    required double cz,
    required double radius,
    required double height,
    required Color color,
    int sides = 5,
    double yaw = 0.0,
    bool emissive = false,
  }) {
    final apex = Vec3(cx, y0 + height, cz);
    final ring = <Vec3>[];
    for (int i = 0; i < sides; i++) {
      final a = yaw + (i / sides) * math.pi * 2;
      ring.add(Vec3(
        cx + math.cos(a) * radius,
        y0,
        cz + math.sin(a) * radius,
      ));
    }
    for (int i = 0; i < sides; i++) {
      final next = (i + 1) % sides;
      faces.add(Face3D(ring[i], ring[next], apex, color, emissive: emissive));
    }
  }

  /// Appends a faceted low-poly boulder/crystal shape.
  static void addBoulder(
    List<Face3D> faces, {
    required double cx,
    required double y0,
    required double cz,
    required double radius,
    required double height,
    required Color color,
    int sides = 5,
    double yaw = 0.0,
  }) {
    final midY = y0 + height * 0.55;
    final top = Vec3(cx, y0 + height, cz);
    final baseRing = <Vec3>[];
    final midRing = <Vec3>[];
    for (int i = 0; i < sides; i++) {
      final a = yaw + (i / sides) * math.pi * 2;
      final rVar = radius * (0.85 + ((i * 37) % 10) * 0.03);
      baseRing.add(Vec3(cx + math.cos(a) * rVar, y0, cz + math.sin(a) * rVar));
      midRing.add(Vec3(
        cx + math.cos(a + 0.2) * (rVar * 0.8),
        midY,
        cz + math.sin(a + 0.2) * (rVar * 0.8),
      ));
    }
    for (int i = 0; i < sides; i++) {
      final next = (i + 1) % sides;
      faces.add(Face3D(baseRing[i], baseRing[next], midRing[next], color));
      faces.add(Face3D(baseRing[i], midRing[next], midRing[i], color));
      faces.add(Face3D(midRing[i], midRing[next], top, color));
    }
  }
}
