-- Sample cafes and menu. Safe to run repeatedly: existing rows (including any
-- edits a vendor has made) are left untouched.

insert into fortbite.cafes (
  id, name, description, address, latitude, longitude, image_url,
  has_wifi, has_ac, has_outdoor_seating, is_vegan, is_vegetarian, is_halal, is_gluten_free
) values
  (
    1,
    'Pedlar Street Roasters',
    'Single-origin Ceylon highland espresso, Alba cinnamon lattes, and plant-based pastries inside a restored Dutch townhouse.',
    '92 Pedlar Street, Galle Fort',
    6.0267000,
    80.2170000,
    '',
    true, true, false, true, true, true, true
  ),
  (
    2,
    'Rampart Courtyard Cafe',
    'Shaded frangipani courtyard serving cardamom cold brew tonics, hopper bowls, and fresh coconut tarts.',
    '14 Rampart Street, Galle Fort',
    6.0255000,
    80.2161000,
    '',
    true, false, true, false, true, true, false
  ),
  (
    3,
    'Lighthouse Espresso Bar',
    'Small-batch pour-overs overlooking the Utrecht Bastion and Galle Lighthouse.',
    '5 Church Street, Galle Fort',
    6.0249000,
    80.2193000,
    '',
    false, true, true, true, true, false, true
  )
on conflict (id) do nothing;

insert into fortbite.menu_items (
  id, cafe_id, name, description, price_lkr, category,
  is_available, is_vegan, is_vegetarian, is_halal, is_gluten_free, is_organic, is_plastic_free
) values
  (1, 1, 'Ceylon Spiced Iced Coffee', 'Double espresso infused with Matale Alba cinnamon and jaggery.', 1250.00, 'coffee', true, true, true, true, true, true, true),
  (2, 1, 'Oat Milk Cardamom Cortado', 'Velvety oat microfoam over highland espresso and crushed green cardamom.', 1100.00, 'coffee', true, true, true, true, true, true, true),
  (3, 1, 'Coconut Jaggery Croissant', 'Flaky laminated pastry glazed with unrefined kitul treacle.', 950.00, 'pastry', true, false, true, true, false, false, true),
  (4, 2, 'Rampart Cold Brew Tonic', '18-hour Kandy cold brew over artisanal tonic and lime peel.', 1350.00, 'beverage', true, true, true, true, true, true, true),
  (5, 2, 'Fort Heritage Egg Hopper', 'Crisp fermented rice-flour hopper with seeni sambol and katta sambol.', 1450.00, 'food', true, false, true, true, true, false, true),
  (6, 3, 'Galle V60 Pour-Over', 'Single-estate Ratnapura light roast with citrus and honey notes.', 1400.00, 'coffee', true, true, true, true, true, true, true),
  (7, 1, 'Kithul Banana Bread', 'Red banana loaf with cashew crumble and kithul drizzle.', 750.00, 'pastry', true, true, true, true, false, false, true),
  (8, 2, 'Vegetable Kottu Bowl', 'Chopped godamba roti tossed with leeks, carrot and curry gravy.', 1650.00, 'food', true, false, true, true, false, false, false),
  (9, 2, 'Love Cake Slice', 'Semolina, cashew, pumpkin preserve and rose water.', 700.00, 'pastry', true, false, true, true, false, false, true),
  (10, 3, 'Kurakkan Millet Cookie', 'Gluten-free finger-millet cookie with roasted sesame.', 450.00, 'pastry', true, true, true, true, true, true, true)
on conflict (id) do nothing;

-- Explicit IDs bypass the identity sequences, so move them past the highest ID.
-- Never move a sequence backwards, or a deleted row's ID could be reused.
select setval(
  pg_get_serial_sequence('fortbite.cafes', 'id'),
  greatest((select max(id) from fortbite.cafes), nextval(pg_get_serial_sequence('fortbite.cafes', 'id')) - 1, 1)
);
select setval(
  pg_get_serial_sequence('fortbite.menu_items', 'id'),
  greatest((select max(id) from fortbite.menu_items), nextval(pg_get_serial_sequence('fortbite.menu_items', 'id')) - 1, 1)
);
