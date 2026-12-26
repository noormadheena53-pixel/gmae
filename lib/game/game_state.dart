import 'dart:math' as math;
import 'dart:ui';
import '../engine/mesh3d.dart';
import '../engine/vec3.dart';
import 'world_data.dart';

class GameState {
  Vec3 playerPos = const Vec3(0, 2.0, 12.0);
  double playerYaw = math.pi; // Facing inland
  double cameraYaw = math.pi;
  double cameraPitch = 0.38;

  double health = 100.0;
  double hunger = 100.0;
  double stamina = 100.0;

  int wood = 4;
  int stone = 2;
  int berries = 2;
  bool hasStoneAxe = false;

  int dayCount = 1;
  double timeOfDay = 0.18; // 0.0..0.55 = Day, 0.55..1.0 = Night
  double animTime = 0.0;
  double walkPhase = 0.0;
  double swingTimer = 0.0;
  int score = 0;
  bool isGameOver = false;

  String statusMessage = 'Explore the island! Gather wood, stone & berries.';
  double statusTimer = 4.0;

  final List<Face3D> terrainFaces = IslandTerrain.buildTerrainFaces();
  final List<WorldObject> objects = [];
  final List<Enemy> enemies = [];

  int _nextId = 1;
  double _enemySpawnTimer = 0.0;
  double _respawnTimer = 0.0;
  final math.Random _rng = math.Random(42);

  GameState() {
    reset();
  }

  void reset() {
    playerPos = Vec3(0, IslandTerrain.heightAt(0, 14.0), 14.0);
    playerYaw = math.pi;
    cameraYaw = math.pi;
    cameraPitch = 0.38;
    health = 100.0;
    hunger = 100.0;
    stamina = 100.0;
    wood = 4;
    stone = 2;
    berries = 2;
    hasStoneAxe = false;
    dayCount = 1;
    timeOfDay = 0.18;
    animTime = 0.0;
    walkPhase = 0.0;
    swingTimer = 0.0;
    score = 0;
    isGameOver = false;
    statusMessage = 'Day 1: Gather Wood & Stone before nightfall!';
    statusTimer = 4.5;
    objects.clear();
    enemies.clear();
    _populateIsland();
  }

  void _populateIsland() {
    for (int i = 0; i < 38; i++) {
      _spawnRandomObject(WorldObjectType.tree);
    }
    for (int i = 0; i < 20; i++) {
      _spawnRandomObject(WorldObjectType.rock);
    }
    for (int i = 0; i < 16; i++) {
      _spawnRandomObject(WorldObjectType.berryBush);
    }
  }

  void _spawnRandomObject(WorldObjectType type) {
    for (int attempt = 0; attempt < 15; attempt++) {
      final angle = _rng.nextDouble() * math.pi * 2;
      final minR = type == WorldObjectType.rock ? 8.0 : 5.0;
      const maxR = IslandTerrain.islandRadius - 6.0;
      final r = minR + _rng.nextDouble() * (maxR - minR);
      final x = math.cos(angle) * r;
      final z = math.sin(angle) * r;
      final y = IslandTerrain.heightAt(x, z);
      if (y < 0.25) continue;
      if ((Vec3(x, y, z) - playerPos).length < 4.5) continue;

      final hp = type == WorldObjectType.rock
          ? 40
          : type == WorldObjectType.tree
              ? 30
              : 10;
      objects.add(WorldObject(
        id: _nextId++,
        type: type,
        pos: Vec3(x, y, z),
        yaw: _rng.nextDouble() * math.pi * 2,
        scale: 0.85 + _rng.nextDouble() * 0.45,
        hp: hp,
      ));
      return;
    }
  }

  bool get isNight => timeOfDay >= 0.55;

  /// Smoothly transitions 1.0 (full day) -> 0.0 (midnight).
  double get dayFactor {
    if (timeOfDay < 0.48) {
      // Morning ramp up
      return (timeOfDay / 0.12).clamp(0.15, 1.0);
    } else if (timeOfDay < 0.58) {
      // Sunset
      return (1.0 - (timeOfDay - 0.48) / 0.10).clamp(0.0, 1.0);
    } else if (timeOfDay < 0.92) {
      return 0.0;
    } else {
      // Dawn
      return ((timeOfDay - 0.92) / 0.08 * 0.35).clamp(0.0, 0.35);
    }
  }

  Vec3 get sunDirection {
    final angle = timeOfDay * math.pi * 2;
    return Vec3(math.cos(angle) * 0.6, math.sin(angle) + 0.4, 0.4).normalized();
  }

  void showStatus(String msg) {
    statusMessage = msg;
    statusTimer = 2.8;
  }

  void update(double dt, double moveX, double moveY, {bool sprint = false}) {
    if (isGameOver) return;
    final clampedDt = dt.clamp(0.0, 0.05);
    animTime += clampedDt;
    if (swingTimer > 0) swingTimer = math.max(0.0, swingTimer - clampedDt);
    if (statusTimer > 0) statusTimer = math.max(0.0, statusTimer - clampedDt);

    // Day/night progression (~90 seconds per full day-night cycle)
    final prevNight = isNight;
    timeOfDay += clampedDt / 90.0;
    if (timeOfDay >= 1.0) {
      timeOfDay -= 1.0;
      dayCount += 1;
      score += 100;
      showStatus('Day $dayCount! You survived the night (+100 pts)');
    } else if (!prevNight && isNight) {
      showStatus('Night is falling! Stay near a campfire!');
    }

    // Player movement relative to camera yaw
    final inputMag = math.sqrt(moveX * moveX + moveY * moveY);
    if (inputMag > 0.08) {
      final canSprint = sprint && stamina > 5.0;
      final speed = (canSprint ? 10.5 : 6.5) * math.min(1.0, inputMag);
      if (canSprint) {
        stamina = math.max(0.0, stamina - clampedDt * 22.0);
      } else {
        stamina = math.min(100.0, stamina + clampedDt * 10.0);
      }

      // Forward is (sin(yaw), cos(yaw)), Right is (cos(yaw), -sin(yaw))
      final fwdX = math.sin(cameraYaw);
      final fwdZ = math.cos(cameraYaw);
      final rightX = math.cos(cameraYaw);
      final rightZ = -math.sin(cameraYaw);

      final wx = (fwdX * (-moveY) + rightX * moveX);
      final wz = (fwdZ * (-moveY) + rightZ * moveX);
      final dirLen = math.sqrt(wx * wx + wz * wz);
      if (dirLen > 0.01) {
        final nx = wx / dirLen;
        final nz = wz / dirLen;
        playerYaw = math.atan2(nx, nz);

        final nextX = playerPos.x + nx * speed * clampedDt;
        final nextZ = playerPos.z + nz * speed * clampedDt;
        final r = math.sqrt(nextX * nextX + nextZ * nextZ);
        if (r < IslandTerrain.islandRadius - 1.5) {
          final nextY = math.max(0.0, IslandTerrain.heightAt(nextX, nextZ));
          playerPos = Vec3(nextX, nextY, nextZ);
        }
        walkPhase += clampedDt * (canSprint ? 14.0 : 9.0);
      }
    } else {
      stamina = math.min(100.0, stamina + clampedDt * 18.0);
    }

    // Hunger drain & health effects
    hunger = math.max(0.0, hunger - clampedDt * 0.75);
    if (hunger <= 0.0) {
      health -= clampedDt * 2.5;
    }

    // Campfire warmth & healing
    bool nearFire = false;
    for (final obj in objects) {
      if (obj.type == WorldObjectType.campfire &&
          obj.pos.distance2D(playerPos) < 6.0) {
        nearFire = true;
        break;
      }
    }
    if (nearFire && hunger > 20.0) {
      health = math.min(100.0, health + clampedDt * 3.5);
    }

    // Night enemy spawning
    if (isNight) {
      _enemySpawnTimer += clampedDt;
      if (_enemySpawnTimer >= 8.0 && enemies.length < 4 + dayCount) {
        _enemySpawnTimer = 0.0;
        _spawnEnemy();
      }
    } else {
      // Enemies burn away in daylight
      enemies.removeWhere((e) {
        e.hp -= 1;
        return e.hp <= 0;
      });
    }

    // Update enemies
    for (final enemy in enemies) {
      if (enemy.attackCooldown > 0) {
        enemy.attackCooldown = math.max(0.0, enemy.attackCooldown - clampedDt);
      }
      final toPlayer = playerPos - enemy.pos;
      final dist = enemy.pos.distance2D(playerPos);
      if (dist > 0.1) {
        enemy.yaw = math.atan2(toPlayer.x, toPlayer.z);
      }

      // Campfires repel/damage enemies slightly
      bool blockedByWall = false;
      for (final obj in objects) {
        if (obj.type == WorldObjectType.woodenWall &&
            obj.pos.distance2D(enemy.pos) < 1.8) {
          blockedByWall = true;
          break;
        }
      }

      if (dist > 1.5 && !blockedByWall) {
        const enemySpeed = 3.8;
        final nx = toPlayer.x / dist;
        final nz = toPlayer.z / dist;
        final ex = enemy.pos.x + nx * enemySpeed * clampedDt;
        final ez = enemy.pos.z + nz * enemySpeed * clampedDt;
        enemy.pos = Vec3(ex, math.max(0.0, IslandTerrain.heightAt(ex, ez)), ez);
      } else if (dist <= 1.7 && enemy.attackCooldown <= 0) {
        health -= 12.0;
        enemy.attackCooldown = 1.4;
        showStatus('Attacked by Night Stalker! (-12 HP)');
      }
    }

    // Respawn trees/bushes occasionally
    _respawnTimer += clampedDt;
    if (_respawnTimer >= 12.0) {
      _respawnTimer = 0.0;
      if (objects.where((o) => o.type == WorldObjectType.tree).length < 28) {
        _spawnRandomObject(WorldObjectType.tree);
      }
      if (objects.where((o) => o.type == WorldObjectType.berryBush).length < 12) {
        _spawnRandomObject(WorldObjectType.berryBush);
      }
    }

    if (health <= 0) {
      health = 0;
      isGameOver = true;
    }
  }

  void _spawnEnemy() {
    final angle = _rng.nextDouble() * math.pi * 2;
    final dist = 16.0 + _rng.nextDouble() * 8.0;
    final x = (playerPos.x + math.cos(angle) * dist)
        .clamp(-IslandTerrain.islandRadius + 4, IslandTerrain.islandRadius - 4);
    final z = (playerPos.z + math.sin(angle) * dist)
        .clamp(-IslandTerrain.islandRadius + 4, IslandTerrain.islandRadius - 4);
    final y = math.max(0.0, IslandTerrain.heightAt(x, z));
    enemies.add(Enemy(id: _nextId++, pos: Vec3(x, y, z), hp: 30 + dayCount * 5));
  }

  /// Interacts with nearest resource or attacks nearest enemy.
  void interactOrAttack() {
    if (isGameOver || swingTimer > 0.05) return;
    swingTimer = 0.28;
    final damage = hasStoneAxe ? 20 : 10;

    // Prioritize nearby enemies
    Enemy? closestEnemy;
    double bestEnemyDist = 3.2;
    for (final e in enemies) {
      final d = e.pos.distance2D(playerPos);
      if (d < bestEnemyDist) {
        bestEnemyDist = d;
        closestEnemy = e;
      }
    }
    if (closestEnemy != null) {
      closestEnemy.hp -= damage;
      if (closestEnemy.hp <= 0) {
        enemies.remove(closestEnemy);
        score += 25;
        showStatus('Defeated Night Stalker! (+25 pts)');
      } else {
        showStatus('Hit Stalker! (-$damage HP)');
      }
      return;
    }

    // Otherwise gather from nearest resource
    WorldObject? closestObj;
    double bestObjDist = 3.5;
    for (final obj in objects) {
      if (obj.type == WorldObjectType.campfire ||
          obj.type == WorldObjectType.woodenWall) {
        continue;
      }
      final d = obj.pos.distance2D(playerPos);
      if (d < bestObjDist) {
        bestObjDist = d;
        closestObj = obj;
      }
    }

    if (closestObj == null) {
      showStatus('Move closer to a tree, rock, or bush!');
      return;
    }

    closestObj.hp -= damage;
    if (closestObj.hp <= 0) {
      objects.remove(closestObj);
      switch (closestObj.type) {
        case WorldObjectType.tree:
          wood += 3;
          score += 10;
          showStatus('+3 Wood');
          break;
        case WorldObjectType.rock:
          stone += 3;
          score += 15;
          showStatus('+3 Stone');
          break;
        case WorldObjectType.berryBush:
          berries += 2;
          score += 5;
          showStatus('+2 Berries');
          break;
        default:
          break;
      }
    } else {
      showStatus('Gathering...');
    }
  }

  bool craftCampfire() {
    if (wood < 3 || stone < 2) {
      showStatus('Need 3 Wood & 2 Stone for Campfire');
      return false;
    }
    wood -= 3;
    stone -= 2;
    final px = playerPos.x + math.sin(playerYaw) * 2.2;
    final pz = playerPos.z + math.cos(playerYaw) * 2.2;
    final py = math.max(0.0, IslandTerrain.heightAt(px, pz));
    objects.add(WorldObject(
      id: _nextId++,
      type: WorldObjectType.campfire,
      pos: Vec3(px, py, pz),
      hp: 100,
    ));
    score += 30;
    showStatus('Placed Campfire! Warmth & light at night.');
    return true;
  }

  bool craftWall() {
    if (wood < 4) {
      showStatus('Need 4 Wood for Shelter Wall');
      return false;
    }
    wood -= 4;
    final px = playerPos.x + math.sin(playerYaw) * 2.2;
    final pz = playerPos.z + math.cos(playerYaw) * 2.2;
    final py = math.max(0.0, IslandTerrain.heightAt(px, pz));
    objects.add(WorldObject(
      id: _nextId++,
      type: WorldObjectType.woodenWall,
      pos: Vec3(px, py, pz),
      yaw: playerYaw,
      hp: 120,
    ));
    score += 20;
    showStatus('Built Wooden Wall!');
    return true;
  }

  bool craftStoneAxe() {
    if (hasStoneAxe) {
      showStatus('You already have the Stone Axe!');
      return false;
    }
    if (wood < 3 || stone < 3) {
      showStatus('Need 3 Wood & 3 Stone for Stone Axe');
      return false;
    }
    wood -= 3;
    stone -= 3;
    hasStoneAxe = true;
    score += 50;
    showStatus('Crafted Stone Axe! 2x Gather & Attack!');
    return true;
  }

  bool eatBerry() {
    if (berries <= 0) {
      showStatus('No berries! Harvest red berry bushes.');
      return false;
    }
    berries -= 1;
    hunger = math.min(100.0, hunger + 28.0);
    health = math.min(100.0, health + 12.0);
    showStatus('Ate Berry (+28 Hunger, +12 HP)');
    return true;
  }

  /// Collects all visible 3D faces for the current frame.
  List<Face3D> buildFrameFaces() {
    final faces = <Face3D>[...terrainFaces];

    for (final obj in objects) {
      if (obj.pos.distance2D(playerPos) < 52.0) {
        obj.appendFaces(faces, animTime);
      }
    }

    for (final e in enemies) {
      e.appendFaces(faces, animTime);
    }

    // 3rd-person low-poly survivor character
    final bob = math.sin(walkPhase).abs() * 0.1;
    // Legs
    MeshBuilder.addBox(
      faces,
      cx: playerPos.x,
      y0: playerPos.y,
      cz: playerPos.z,
      w: 0.45,
      h: 0.65,
      d: 0.35,
      color: const Color(0xFF1E88E5),
      yaw: playerYaw,
    );
    // Torso
    MeshBuilder.addBox(
      faces,
      cx: playerPos.x,
      y0: playerPos.y + 0.65 + bob,
      cz: playerPos.z,
      w: 0.58,
      h: 0.72,
      d: 0.38,
      color: const Color(0xFFFF7043),
      yaw: playerYaw,
    );
    // Head
    MeshBuilder.addBox(
      faces,
      cx: playerPos.x,
      y0: playerPos.y + 1.37 + bob,
      cz: playerPos.z,
      w: 0.44,
      h: 0.44,
      d: 0.44,
      color: const Color(0xFFFFCC80),
      yaw: playerYaw,
    );
    // Tool/Axe in hand (swings forward on attack)
    final swingOffset = swingTimer > 0 ? math.sin(swingTimer * 18.0) * 0.6 : 0.0;
    final ax = playerPos.x + math.sin(playerYaw + 0.5) * (0.55 + swingOffset);
    final az = playerPos.z + math.cos(playerYaw + 0.5) * (0.55 + swingOffset);
    MeshBuilder.addBox(
      faces,
      cx: ax,
      y0: playerPos.y + 0.85 + bob,
      cz: az,
      w: 0.14,
      h: 0.65,
      d: hasStoneAxe ? 0.32 : 0.18,
      color: hasStoneAxe ? const Color(0xFFB0BEC5) : const Color(0xFF8D6E63),
      yaw: playerYaw,
    );

    return faces;
  }
}
