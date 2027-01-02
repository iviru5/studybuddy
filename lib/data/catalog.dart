/// The room shop. To change a price, a name or the order, edit this list.
/// Keep an item's [ShopItem.id] as it is: phones remember purchases by id.
library;

/// A place in the scene. In a `single` slot, wearing one item replaces another.
/// In the other slots each item is on or off by itself.
enum Slot {
  view('Outside the window', single: true, inShop: false),
  bow('Bows', single: true),
  layout('Room layout', single: true),
  decor('Furniture and decor'),
  desk('On the desk'),
  lamp('Desk lamp', single: true),
  outfit('Outfit', single: true),
  hair('Hairstyle', single: true),
  extras('Accessories');

  const Slot(this.label, {this.single = false, this.inShop = true});
  final String label;
  final bool single;

  /// The others are free, and chosen in Settings.
  final bool inShop;
}

class ShopItem {
  const ShopItem(this.id, this.name, this.slot, this.price);
  final String id;
  final String name;
  final Slot slot;

  /// In points. 0 means everyone owns it from the start.
  final int price;
}

const shopItems = [
  ShopItem('view_clear', 'Cloudy sky', Slot.view, 0),
  ShopItem('view_rain', 'Rainy window', Slot.view, 0),
  ShopItem('view_morning', 'Sunlit morning', Slot.view, 0),
  ShopItem('view_stars', 'Starry night', Slot.view, 0),

  ShopItem('bow_none', 'No bow', Slot.bow, 0),
  ShopItem('bow_pink', 'Two pink bows', Slot.bow, 60),
  ShopItem('bow_black', 'Two black bows', Slot.bow, 60),
  ShopItem('bow_big', 'One big bow', Slot.bow, 80),

  ShopItem('layout_bed', 'Cozy bed', Slot.layout, 0),
  ShopItem('layout_loft', 'Loft bed', Slot.layout, 500),

  ShopItem('plant', 'Hanging plant', Slot.decor, 80),
  ShopItem('fairy_lights', 'Fairy lights', Slot.decor, 120),
  ShopItem('rug', 'Cozy rug', Slot.decor, 150),
  ShopItem('bookshelf', 'Tall bookshelf', Slot.decor, 250),
  ShopItem('cat', 'Cat on the bed', Slot.decor, 400),

  ShopItem('pen_holder', 'Pen holder', Slot.desk, 40),
  ShopItem('books', 'Stack of books', Slot.desk, 50),
  ShopItem('mug', 'Bunny mug', Slot.desk, 60),

  ShopItem('lamp_classic', 'Classic lamp', Slot.lamp, 0),
  ShopItem('lamp_mushroom', 'Mushroom lamp', Slot.lamp, 100),
  ShopItem('lamp_paper', 'Paper lantern', Slot.lamp, 100),

  ShopItem('outfit_sweater', 'No outfit', Slot.outfit, 0),
  ShopItem('outfit_cardigan', 'Cardigan', Slot.outfit, 150),
  ShopItem('outfit_hoodie', 'Oversized hoodie', Slot.outfit, 200),

  ShopItem('hair_down', 'No hair', Slot.hair, 0),
  ShopItem('hair_bun', 'Hair bun', Slot.hair, 100),

  ShopItem('glasses', 'Glasses', Slot.extras, 80),
];

ShopItem itemById(String id) => shopItems.firstWhere((i) => i.id == id);

/// What the room looks like before anything is bought: in each single slot,
/// the first item.
final Set<String> starterRoom = {
  for (final s in Slot.values)
    if (s.single) shopItems.firstWhere((i) => i.slot == s).id,
};

/// A saved [room] may be from before a slot was added. This fills the gaps.
Set<String> withEverySlot(Set<String> room) => {
  ...room,
  for (final id in starterRoom)
    if (!room.any((r) => itemById(r).slot == itemById(id).slot)) id,
};

/// The room after tapping [item]: swaps it in, or takes it out again if it is
/// something that can be left out.
Set<String> toggleItem(Set<String> room, ShopItem item) {
  final next = {...room};
  if (item.slot.single) {
    next.removeWhere((id) => itemById(id).slot == item.slot);
    next.add(item.id);
  } else if (!next.remove(item.id)) {
    next.add(item.id);
  }
  return next;
}
