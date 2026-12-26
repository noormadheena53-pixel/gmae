import 'package:flutter_test/flutter_test.dart';
import 'package:isle_survive_3d/game/game_state.dart';
import 'package:isle_survive_3d/game/world_data.dart';

void main() {
  group('Isle Survive 3D GameState', () {
    test('terrain height is higher at center than ocean edge', () {
      final centerH = IslandTerrain.heightAt(0, 0);
      final edgeH = IslandTerrain.heightAt(42, 0);
      expect(centerH, greaterThan(2.0));
      expect(edgeH, lessThan(0.0));
    });

    test('crafting campfire consumes wood and stone and places object', () {
      final state = GameState();
      final initialObjects = state.objects.length;
      state.wood = 5;
      state.stone = 3;

      final crafted = state.craftCampfire();
      expect(crafted, isTrue);
      expect(state.wood, equals(2));
      expect(state.stone, equals(1));
      expect(state.objects.length, equals(initialObjects + 1));
    });

    test('eating berry restores hunger and health', () {
      final state = GameState();
      state.berries = 2;
      state.hunger = 50.0;
      state.health = 80.0;

      final ate = state.eatBerry();
      expect(ate, isTrue);
      expect(state.berries, equals(1));
      expect(state.hunger, greaterThan(50.0));
      expect(state.health, greaterThan(80.0));
    });

    test('player movement updates position on island', () {
      final state = GameState();
      final startPos = state.playerPos;
      state.update(0.03, 0.0, -1.0);
      expect(state.playerPos.distanceTo(startPos), greaterThan(0.05));
    });
  });
}
