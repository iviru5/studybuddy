import 'package:material_ui/material_ui.dart';

import '../data/catalog.dart';
import '../logic/app_state.dart';
import '../scene/pose.dart';
import '../scene/room_painter.dart';
import '../scene/study_scene.dart';
import 'icons.dart';
import 'theme.dart';

/// The part of the room that shows each item best.
Rect _closeUp(ShopItem i) => switch (i.slot) {
  Slot.view => const Rect.fromLTWH(10, 42, 128, 128),
  Slot.layout =>
    i.id == 'layout_loft' ? const Rect.fromLTWH(-20, 40, 200, 200) : const Rect.fromLTWH(-16, 150, 160, 160),
  Slot.lamp => const Rect.fromLTWH(246, 198, 100, 100),
  Slot.outfit => const Rect.fromLTWH(98, 154, 164, 164),
  Slot.bow || Slot.hair || Slot.extras => const Rect.fromLTWH(100, 126, 160, 160),
  Slot.desk || Slot.decor => switch (i.id) {
    'plant' => const Rect.fromLTWH(168, 0, 116, 116),
    'fairy_lights' => const Rect.fromLTWH(0, -10, 130, 130),
    'rug' => const Rect.fromLTWH(0, 250, 180, 180),
    'bookshelf' => const Rect.fromLTWH(236, 60, 124, 180),
    'cat' => const Rect.fromLTWH(48, 170, 80, 80),
    'pen_holder' => const Rect.fromLTWH(74, 218, 70, 70),
    'mug' => const Rect.fromLTWH(232, 240, 62, 62),
    _ => const Rect.fromLTWH(28, 232, 76, 76),
  },
};

class ShopPage extends StatefulWidget {
  const ShopPage(this.app, {super.key});
  final AppState app;

  @override
  State<ShopPage> createState() => _ShopPageState();
}

class _ShopPageState extends State<ShopPage> {
  final _scene = GlobalKey();
  ShopItem? _trying;
  AppState get app => widget.app;

  Set<String> get _shown {
    final t = _trying;
    return t == null || app.room.contains(t.id) ? app.room : toggleItem(app.room, t);
  }

  void _tap(ShopItem i) {
    if (app.owned.contains(i.id)) {
      setState(() => _trying = null);
      app.place(i);
    } else {
      setState(() => _trying = _trying == i ? null : i);
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: app,
    builder: (context, _) => Scaffold(
      appBar: AppBar(
        title: const Text('My room'),
        actions: [
          const DoodleIcon(Doodle.drop, size: 22),
          const SizedBox(width: 6),
          Text('${app.points}', style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w600)),
          const SizedBox(width: 20),
        ],
      ),
      body: SafeArea(
        child: OrientationBuilder(
          builder: (context, way) {
            final room = StudyScene(key: _scene, companion: Companion.idle, room: _shown);
            return way == Orientation.portrait
                ? Column(
                    children: [
                      Expanded(flex: 5, child: room),
                      _offer(),
                      const Divider(height: 1, color: ink, thickness: 1.6),
                      Expanded(flex: 6, child: _items(context)),
                    ],
                  )
                : Row(
                    children: [
                      Expanded(
                        child: Column(
                          children: [
                            Expanded(child: room),
                            _offer(),
                          ],
                        ),
                      ),
                      const VerticalDivider(width: 1.6, color: ink, thickness: 1.6),
                      Expanded(child: _items(context)),
                    ],
                  );
          },
        ),
      ),
    ),
  );

  Widget _items(BuildContext context) => ListView(
    padding: const EdgeInsets.only(bottom: 24),
    children: [
      for (final s in Slot.values.where((s) => s.inShop)) ...[
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
          child: Text(s.label, style: Theme.of(context).textTheme.titleMedium),
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [for (final i in shopItems.where((i) => i.slot == s)) _card(i)],
          ),
        ),
      ],
    ],
  );

  Widget _offer() {
    final t = _trying;
    if (t == null || app.owned.contains(t.id)) return Container(height: 8, color: floor);
    final short = t.price - app.points;
    return Container(
      color: floor,
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 10),
      width: double.infinity,
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 12,
        children: [
          Text(short > 0 ? '$short more points needed' : 'Trying on: ${t.name}'),
          FilledButton(
            onPressed: short > 0
                ? null
                : () async {
                    await app.buy(t);
                    if (mounted) setState(() => _trying = null);
                  },
            child: Text('Unlock for ${t.price}'),
          ),
        ],
      ),
    );
  }

  Widget _card(ShopItem i) {
    final owned = app.owned.contains(i.id), placed = app.room.contains(i.id), trying = _trying == i;
    final status = placed
        ? 'In your room'
        : owned
        ? 'Yours'
        : '${i.price} points';
    return Semantics(
      button: true,
      selected: placed,
      label: '${i.name}, $status',
      excludeSemantics: true,
      child: InkWell(
        key: Key('item-${i.id}'),
        borderRadius: BorderRadius.circular(18),
        onTap: () => _tap(i),
        child: Padding(
          padding: const EdgeInsets.only(right: 12, bottom: 4),
          child: SizedBox(
            width: 112,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  height: 104,
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFFFFF),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: placed || trying ? ink : hairline, width: placed || trying ? 2.4 : 1.4),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: RepaintBoundary(
                    child: CustomPaint(
                      size: Size.infinite,
                      painter: RoomPainter(
                        room: starterRoom.contains(i.id) ? starterRoom : toggleItem(starterRoom, i),
                        pose: () => const Pose(pen: 0, smile: .8),
                        view: _closeUp(i),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Text(i.name, style: const TextStyle(fontSize: 15, height: 1.2)),
                Text(status, style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
