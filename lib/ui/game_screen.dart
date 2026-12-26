import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import '../game/game_state.dart';
import 'virtual_joystick.dart';
import 'world_painter.dart';

class GameScreen extends StatefulWidget {
  const GameScreen({super.key});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen>
    with SingleTickerProviderStateMixin {
  final GameState _state = GameState();
  late final Ticker _ticker;
  Duration _lastTick = Duration.zero;

  double _moveX = 0.0;
  double _moveY = 0.0;
  bool _isSprinting = false;
  bool _showCraftMenu = false;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker((elapsed) {
      if (_lastTick == Duration.zero) {
        _lastTick = elapsed;
        return;
      }
      final dt = (elapsed - _lastTick).inMicroseconds / 1000000.0;
      _lastTick = elapsed;
      setState(() {
        _state.update(dt, _moveX, _moveY, sprint: _isSprinting);
      });
    })..start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // 3D Viewport + Drag-to-orbit camera
          GestureDetector(
            onPanUpdate: (details) {
              setState(() {
                _state.cameraYaw += details.delta.dx * 0.008;
                _state.cameraPitch =
                    (_state.cameraPitch + details.delta.dy * 0.005)
                        .clamp(0.15, 0.85);
              });
            },
            child: CustomPaint(
              painter: WorldPainter(_state),
              size: Size.infinite,
            ),
          ),

          // Top-left Survival HUD
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      _statBadge(
                        _state.isNight ? Icons.nightlight_round : Icons.wb_sunny,
                        'Day ${_state.dayCount}',
                        _state.isNight ? Colors.indigo : Colors.orange,
                      ),
                      const SizedBox(width: 8),
                      _statBadge(
                        Icons.star,
                        '${_state.score}',
                        Colors.amber.shade700,
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  _progressBar('HP', _state.health, Colors.redAccent),
                  const SizedBox(height: 4),
                  _progressBar('Food', _state.hunger, Colors.orangeAccent),
                  const SizedBox(height: 4),
                  _progressBar('Stam', _state.stamina, Colors.lightBlueAccent),
                  const SizedBox(height: 8),
                  // Resources row
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black54,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      'Wood: ${_state.wood}   Stone: ${_state.stone}   Berries: ${_state.berries}'
                      '${_state.hasStoneAxe ? '   [Axe]' : ''}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Status Toast
          if (_state.statusTimer > 0)
            Positioned(
              top: 56,
              left: 0,
              right: 0,
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.72),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    _state.statusMessage,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),

          // Bottom-left Virtual Joystick
          Positioned(
            left: 20,
            bottom: 24,
            child: VirtualJoystick(
              onChanged: (x, y) {
                _moveX = x;
                _moveY = y;
              },
            ),
          ),

          // Bottom-right Action Buttons
          Positioned(
            right: 18,
            bottom: 22,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Row(
                  children: [
                    _actionPill(
                      icon: Icons.build,
                      label: 'Craft',
                      color: Colors.teal,
                      onTap: () =>
                          setState(() => _showCraftMenu = !_showCraftMenu),
                    ),
                    const SizedBox(width: 8),
                    _actionPill(
                      icon: Icons.restaurant,
                      label: 'Eat (${_state.berries})',
                      color: Colors.deepOrange,
                      onTap: () => setState(() => _state.eatBerry()),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    GestureDetector(
                      onTapDown: (_) => setState(() => _isSprinting = true),
                      onTapUp: (_) => setState(() => _isSprinting = false),
                      onTapCancel: () => setState(() => _isSprinting = false),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 14,
                        ),
                        decoration: BoxDecoration(
                          color: _isSprinting ? Colors.amber : Colors.black54,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white38, width: 2),
                        ),
                        child: const Icon(
                          Icons.directions_run,
                          color: Colors.white,
                          size: 24,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    GestureDetector(
                      onTap: () => setState(() => _state.interactOrAttack()),
                      child: Container(
                        width: 74,
                        height: 74,
                        decoration: BoxDecoration(
                          color: Colors.redAccent.withOpacity(0.88),
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white70, width: 2.5),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.35),
                              blurRadius: 8,
                            ),
                          ],
                        ),
                        child: const Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.hardware, color: Colors.white, size: 28),
                            Text(
                              'HIT',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Crafting Overlay
          if (_showCraftMenu)
            Center(
              child: Container(
                width: 300,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFF1A242F).withOpacity(0.95),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.tealAccent, width: 1.5),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'CRAFTING',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close, color: Colors.white70),
                          onPressed: () =>
                              setState(() => _showCraftMenu = false),
                        ),
                      ],
                    ),
                    const Divider(color: Colors.white24),
                    _craftTile(
                      'Campfire (Heals & Lights Night)',
                      '3 Wood + 2 Stone',
                      () => setState(() {
                        if (_state.craftCampfire()) _showCraftMenu = false;
                      }),
                    ),
                    _craftTile(
                      'Wooden Wall (Blocks Stalkers)',
                      '4 Wood',
                      () => setState(() {
                        if (_state.craftWall()) _showCraftMenu = false;
                      }),
                    ),
                    _craftTile(
                      'Stone Axe (2x Gather & Damage)',
                      _state.hasStoneAxe ? 'Crafted!' : '3 Wood + 3 Stone',
                      () => setState(() {
                        if (_state.craftStoneAxe()) _showCraftMenu = false;
                      }),
                    ),
                  ],
                ),
              ),
            ),

          // Game Over Overlay
          if (_state.isGameOver)
            Container(
              color: Colors.black87,
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'YOU DIED',
                      style: TextStyle(
                        color: Colors.redAccent,
                        fontSize: 36,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 2,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Survived ${_state.dayCount} Days  •  Score: ${_state.score}',
                      style: const TextStyle(color: Colors.white, fontSize: 18),
                    ),
                    const SizedBox(height: 24),
                    ElevatedButton.icon(
                      onPressed: () => setState(() => _state.reset()),
                      icon: const Icon(Icons.refresh),
                      label: const Text('PLAY AGAIN'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.teal,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 28,
                          vertical: 14,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _statBadge(IconData icon, String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.85),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: Colors.white, size: 15),
          const SizedBox(width: 4),
          Text(
            text,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget _progressBar(String label, double value, Color color) {
    return SizedBox(
      width: 150,
      child: Row(
        children: [
          SizedBox(
            width: 34,
            child: Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 11,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: (value / 100.0).clamp(0.0, 1.0),
                minHeight: 8,
                backgroundColor: Colors.black45,
                valueColor: AlwaysStoppedAnimation(color),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _actionPill({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: color.withOpacity(0.9),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.white38),
        ),
        child: Row(
          children: [
            Icon(icon, color: Colors.white, size: 16),
            const SizedBox(width: 5),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _craftTile(String title, String cost, VoidCallback onTap) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(
        title,
        style: const TextStyle(color: Colors.white, fontSize: 14),
      ),
      subtitle: Text(
        cost,
        style: const TextStyle(color: Colors.tealAccent, fontSize: 12),
      ),
      trailing: ElevatedButton(
        onPressed: onTap,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.teal,
          foregroundColor: Colors.white,
        ),
        child: const Text('Craft'),
      ),
    );
  }
}
