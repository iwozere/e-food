/// The "patch layer" between everyday food names and the bundled USDA table.
///
/// USDA SR Legacy describes foods for scientists ("Rice, white, medium-grain,
/// enriched, cooked"), so text matching alone picks wrong rows for common names:
/// "avocado" used to resolve to avocado *oil*. Each entry pins everyday names to
/// one USDA row. Only the link is stored here — the nutrition values still come
/// from the database, so rebuilding it updates them automatically.
///
/// Conventions:
///  - Names mean the food as it is usually served: "rice" and "pasta" are cooked.
///  - Word order, plurals and neutral words ("fresh", "sliced") don't matter;
///    UsdaService normalises both sides.
///  - `test/usda_lookup_test.dart` checks that every id exists and no name is
///    claimed twice. Run it after editing this file or rebuilding the database.
library;

const Map<int, List<String>> usdaAliases = {
  // ── Fruit ──
  // Avocados, raw, all commercial varieties (160 kcal)
  171705: ['avocado'],
  // Apples, raw, with skin (Includes foods for USDA's Food Distribution Program) (52 kcal)
  171688: ['apple'],
  // Bananas, raw (89 kcal)
  173944: ['banana'],
  // Oranges, raw, all commercial varieties (47 kcal)
  169097: ['orange'],
  // Pears, raw (57 kcal)
  169118: ['pear'],
  // Peaches, yellow, raw (39 kcal)
  169928: ['peach'],
  // Plums, raw (46 kcal)
  169949: ['plum'],
  // Apricots, raw (48 kcal)
  171697: ['apricot'],
  // Mangos, raw (60 kcal)
  169910: ['mango'],
  // Pineapple, raw, all varieties (50 kcal)
  169124: ['pineapple'],
  // Kiwifruit, green, raw (61 kcal)
  168153: ['kiwi', 'kiwifruit', 'kiwi fruit'],
  // Grapes, red or green (European type, such as Thompson seedless), raw (69 kcal)
  174683: ['grape', 'red grapes', 'green grapes'],
  // Strawberries, raw (32 kcal)
  167762: ['strawberry'],
  // Blueberries, raw (57 kcal)
  171711: ['blueberry'],
  // Raspberries, raw (52 kcal)
  167755: ['raspberry'],
  // Blackberries, raw (43 kcal)
  173946: ['blackberry'],
  // Cherries, sweet, raw (63 kcal)
  171719: ['cherry', 'sweet cherry'],
  // Watermelon, raw (30 kcal)
  167765: ['watermelon'],
  // Melons, cantaloupe, raw (34 kcal)
  169092: ['cantaloupe', 'cantaloupe melon', 'melon'],
  // Melons, honeydew, raw (36 kcal)
  169911: ['honeydew', 'honeydew melon'],
  // Lemons, raw, without peel (29 kcal)
  167746: ['lemon', 'lemon wedge', 'lemon slice'],
  // Limes, raw (30 kcal)
  168155: ['lime', 'lime wedge'],
  // Grapefruit, raw, pink and red, Florida (30 kcal)
  174675: ['grapefruit', 'pink grapefruit'],
  // Papayas, raw (43 kcal)
  169926: ['papaya'],
  // Pomegranates, raw (83 kcal)
  169134: ['pomegranate', 'pomegranate seeds'],
  // Figs, raw (74 kcal)
  173021: ['fig'],
  // Dates, medjool (277 kcal)
  168191: ['date', 'medjool date'],
  // Raisins, dark, seedless (Includes foods for USDA's Food Distribution Program) (299 kcal)
  168165: ['raisin'],
  // ── Vegetables ──
  // Tomatoes, red, ripe, raw, year round average (18 kcal)
  170457: ['tomato', 'cherry tomato', 'red tomato'],
  // Cucumber, with peel, raw (15 kcal)
  168409: ['cucumber'],
  // Lettuce, butterhead (includes boston and bibb types), raw (13 kcal)
  168429: ['butterhead lettuce'],
  // Lettuce, iceberg (includes crisphead types), raw (14 kcal)
  169248: ['lettuce', 'iceberg lettuce'],
  // Lettuce, cos or romaine, raw (17 kcal)
  169247: ['romaine', 'romaine lettuce'],
  // Lettuce, green leaf, raw (15 kcal)
  169249: ['lettuce leaf', 'green leaf lettuce', 'leaf lettuce', 'mixed greens', 'green lettuce'],
  // Arugula, raw (25 kcal)
  169387: ['arugula', 'rocket'],
  // Spinach, raw (23 kcal)
  168462: ['spinach', 'baby spinach', 'spinach leaves'],
  // Kale, raw (35 kcal)
  168421: ['kale'],
  // Carrots, raw (41 kcal)
  170393: ['carrot', 'carrot sticks'],
  // Carrots, baby, raw (35 kcal)
  168568: ['baby carrot'],
  // Broccoli, cooked, boiled, drained, without salt (35 kcal)
  169967: ['broccoli', 'broccoli florets'],
  // Broccoli, raw (34 kcal)
  170379: ['raw broccoli'],
  // Cauliflower, cooked, boiled, drained, without salt (23 kcal)
  170397: ['cauliflower', 'cauliflower florets'],
  // Beans, snap, green, cooked, boiled, drained, without salt (35 kcal)
  169141: ['green bean', 'french bean', 'string bean'],
  // Asparagus, cooked, boiled, drained (22 kcal)
  168390: ['asparagus', 'asparagus spears'],
  // Brussels sprouts, cooked, boiled, drained, without salt (36 kcal)
  169971: ['brussels sprouts'],
  // Peas, green, cooked, boiled, drained, without salt (84 kcal)
  170420: ['pea', 'green pea'],
  // Corn, sweet, yellow, cooked, boiled, drained, without salt (96 kcal)
  169999: ['corn', 'sweet corn', 'corn kernels', 'corn on the cob', 'corn cob'],
  // Peppers, sweet, red, raw (26 kcal)
  170108: ['bell pepper', 'red bell pepper', 'red pepper', 'sweet pepper'],
  // Peppers, sweet, green, raw (20 kcal)
  170427: ['green bell pepper', 'green pepper'],
  // Peppers, sweet, yellow, raw (27 kcal)
  169383: ['yellow bell pepper', 'yellow pepper'],
  // Peppers, jalapeno, raw (29 kcal)
  168576: ['jalapeno'],
  // Onions, raw (40 kcal)
  170000: ['onion', 'red onion', 'white onion'],
  // Onions, spring or scallions (includes tops and bulb), raw (32 kcal)
  170005: ['spring onion', 'green onion', 'scallion'],
  // Onions, yellow, sauteed (123 kcal)
  170004: ['sauteed onion', 'fried onion', 'caramelized onion'],
  // Leeks, (bulb and lower leaf-portion), raw (61 kcal)
  169246: ['raw leek'],
  // Leeks, (bulb and lower leaf-portion), cooked, boiled, drained, without salt (31 kcal)
  168426: ['leek'],
  // Garlic, raw (149 kcal)
  169230: ['garlic', 'garlic clove'],
  // Mushrooms, white, raw (22 kcal)
  169251: ['mushroom', 'white mushroom', 'button mushroom', 'champignon'],
  // Mushrooms, white, stir-fried (26 kcal)
  169253: ['sauteed mushroom', 'fried mushroom'],
  // Squash, summer, zucchini, includes skin, cooked, boiled, drained, without salt (15 kcal)
  169292: ['zucchini', 'courgette'],
  // Eggplant, cooked, boiled, drained, without salt (35 kcal)
  169229: ['eggplant', 'aubergine'],
  // Squash, winter, butternut, cooked, baked, without salt (40 kcal)
  169296: ['butternut squash'],
  // Pumpkin, cooked, boiled, drained, without salt (20 kcal)
  168449: ['pumpkin'],
  // Cabbage, raw (25 kcal)
  169975: ['cabbage', 'white cabbage', 'green cabbage'],
  // Cabbage, red, raw (31 kcal)
  169977: ['red cabbage'],
  // Sauerkraut, canned, solids and liquids (19 kcal)
  169279: ['sauerkraut'],
  // Cabbage, kimchi (15 kcal)
  170392: ['kimchi'],
  // Celery, raw (14 kcal)
  169988: ['celery', 'celery sticks'],
  // Radishes, raw (16 kcal)
  169276: ['radish'],
  // Beets, cooked, boiled, drained (44 kcal)
  169146: ['beet', 'beetroot'],
  // Parsley, fresh (36 kcal)
  170416: ['parsley', 'fresh parsley'],
  // Basil, fresh (23 kcal)
  172232: ['basil', 'basil leaves'],
  // Pickles, cucumber, sour (11 kcal)
  169379: ['pickle', 'gherkin', 'pickled cucumber'],
  // Olives, ripe, canned (small-extra large) (116 kcal)
  169094: ['black olive', 'olive'],
  // Olives, pickled, canned or bottled, green (145 kcal)
  169096: ['green olive'],
  // ── Potatoes, grains and bread ──
  // Potatoes, boiled, cooked in skin, flesh, without salt (87 kcal)
  170438: ['potato', 'boiled potato', 'new potato'],
  // Potatoes, baked, flesh and skin, without salt (93 kcal)
  170093: ['baked potato', 'jacket potato'],
  // Potatoes, mashed, home-prepared, whole milk and butter added (113 kcal)
  168555: ['mashed potato', 'potato mash'],
  // Fast foods, potato, french fried in vegetable oil (312 kcal)
  170698: ['french fries', 'fries', 'chips and fries', 'potato fries'],
  // Potatoes, hash brown, home-prepared (265 kcal)
  170036: ['hash brown', 'hash browns'],
  // Potato salad, home-prepared (143 kcal)
  169269: ['potato salad'],
  // Sweet potato, cooked, baked in skin, flesh, with salt (90 kcal)
  170134: ['sweet potato', 'baked sweet potato', 'roasted sweet potato'],
  // Snacks, potato chips, plain, salted (532 kcal)
  169677: ['potato chips', 'potato crisps', 'crisps'],
  // Rice, white, medium-grain, enriched, cooked (130 kcal)
  168880: ['rice', 'white rice', 'steamed rice', 'jasmine rice', 'basmati rice'],
  // Rice, brown, medium-grain, cooked (Includes foods for USDA's Food Distribution Program) (112 kcal)
  168875: ['brown rice'],
  // Pasta, cooked, enriched, without added salt (158 kcal)
  169737: ['pasta', 'spaghetti', 'penne', 'macaroni', 'fusilli', 'noodle pasta', 'linguine', 'tagliatelle'],
  // Noodles, egg, enriched, cooked (138 kcal)
  169732: ['egg noodle', 'noodle'],
  // Rice noodles, cooked (108 kcal)
  168914: ['rice noodle'],
  // Quinoa, cooked (120 kcal)
  168917: ['quinoa'],
  // Couscous, cooked (112 kcal)
  169700: ['couscous'],
  // Bulgur, cooked (83 kcal)
  170287: ['bulgur'],
  // Barley, pearled, cooked (123 kcal)
  170285: ['barley', 'pearl barley'],
  // Cereals, oats, regular and quick, unenriched, cooked with water (includes boiling and mi (71 kcal)
  173905: ['oatmeal', 'porridge', 'cooked oats', 'oat porridge'],
  // Oats (Includes foods for USDA's Food Distribution Program) (389 kcal)
  169705: ['oat', 'rolled oats', 'dry oats'],
  // Bread, white, commercially prepared (includes soft bread crumbs) (266 kcal)
  174924: ['bread', 'white bread', 'toast bread'],
  // Bread, white, commercially prepared, toasted (290 kcal)
  174925: ['toast', 'white toast', 'toasted bread', 'toasted white bread'],
  // Bread, whole-wheat, commercially prepared (252 kcal)
  172688: ['whole wheat bread', 'wholemeal bread', 'whole grain bread', 'wholegrain bread', 'brown bread'],
  // Bread, rye (259 kcal)
  172684: ['rye bread'],
  // Bread, french or vienna (includes sourdough) (272 kcal)
  172675: ['baguette', 'french bread', 'sourdough', 'sourdough bread', 'ciabatta'],
  // Bagels, plain, enriched, with calcium propionate (includes onion, poppy, sesame) (264 kcal)
  174899: ['bagel'],
  // Croissants, butter (406 kcal)
  174987: ['croissant', 'butter croissant'],
  // Pancakes, plain, prepared from recipe (227 kcal)
  175009: ['pancake'],
  // Waffles, plain, prepared from recipe (291 kcal)
  175039: ['waffle'],
  // Tortillas, ready-to-bake or -fry, corn (218 kcal)
  175036: ['corn tortilla'],
  // Tortillas, ready-to-bake or -fry, flour, refrigerated (306 kcal)
  175037: ['tortilla', 'flour tortilla', 'wheat tortilla'],
  // Pizza, cheese topping, regular crust, frozen, cooked (268 kcal)
  170317: ['cheese pizza', 'pizza margherita', 'margherita pizza', 'pizza'],
  // ── Meat, fish and eggs ──
  // Chicken, broilers or fryers, breast, meat only, cooked, roasted (165 kcal)
  171477: ['chicken breast', 'roasted chicken breast', 'baked chicken breast', 'chicken', 'cooked chicken', 'chicken breast fillet', 'chicken fillet'],
  // Chicken, broiler or fryers, breast, skinless, boneless, meat only, cooked, grilled (151 kcal)
  171534: ['grilled chicken breast', 'grilled chicken'],
  // Chicken, broilers or fryers, breast, meat only, cooked, fried (187 kcal)
  171078: ['fried chicken breast'],
  // Chicken, broilers or fryers, thigh, meat only, cooked, roasted (179 kcal)
  172388: ['chicken thigh', 'roasted chicken thigh'],
  // Chicken, broilers or fryers, dark meat, drumstick, meat only, cooked, roasted (155 kcal)
  172376: ['chicken drumstick', 'chicken leg'],
  // Chicken, broilers or fryers, meat and skin, cooked, roasted (239 kcal)
  171450: ['roast chicken', 'roasted chicken', 'chicken with skin'],
  // Turkey, whole, breast, meat only, cooked, roasted (147 kcal)
  171496: ['turkey', 'turkey breast', 'roasted turkey'],
  // Turkey, Ground, cooked (203 kcal)
  171506: ['ground turkey', 'minced turkey'],
  // Duck, domesticated, meat only, cooked, roasted (201 kcal)
  172411: ['duck', 'roasted duck'],
  // Beef, ground, 80% lean meat / 20% fat, crumbles, cooked, pan-browned (272 kcal)
  171799: ['ground beef', 'minced beef', 'beef mince'],
  // Beef, ground, 80% lean meat / 20% fat, patty, cooked, pan-broiled (246 kcal)
  171798: ['beef patty', 'burger patty', 'hamburger patty'],
  // Beef, top sirloin, steak, separable lean only, trimmed to 0" fat, all grades, cooked, br (183 kcal)
  168634: ['steak', 'beef steak', 'grilled steak', 'sirloin steak', 'grilled beef steak'],
  // Beef, round, bottom round, roast, separable lean only, trimmed to 0" fat, choice, cooked (185 kcal)
  170631: ['roast beef', 'beef roast'],
  // Pork, fresh, loin, center loin (chops), bone-in, separable lean only, cooked, broiled (180 kcal)
  168240: ['pork chop', 'grilled pork chop', 'pork steak'],
  // Pork, fresh, loin, tenderloin, separable lean only, cooked, roasted (143 kcal)
  168250: ['pork tenderloin', 'pork fillet'],
  // Pork, fresh, loin, whole, separable lean only, cooked, roasted (209 kcal)
  168233: ['pork', 'roast pork', 'pork roast', 'pork loin'],
  // Pork, cured, bacon, pre-sliced, cooked, pan-fried (468 kcal)
  168322: ['bacon', 'bacon strips', 'fried bacon', 'crispy bacon'],
  // Ham, sliced, regular (approximately 11% fat) (164 kcal)
  173864: ['ham', 'ham slices', 'cooked ham'],
  // Salami, Italian, pork (425 kcal)
  174603: ['salami'],
  // Frankfurter, meat (290 kcal)
  172968: ['hot dog sausage', 'frankfurter', 'wiener'],
  // Lamb, leg, whole (shank and sirloin), separable lean only, trimmed to 1/4" fat, choice,  (191 kcal)
  174314: ['lamb', 'roast lamb', 'leg of lamb'],
  // Fish, salmon, sockeye, cooked, dry heat (156 kcal)
  173692: ['salmon', 'salmon fillet', 'grilled salmon', 'baked salmon'],
  // Fish, tuna, yellowfin, fresh, cooked, dry heat (130 kcal)
  172006: ['tuna steak', 'grilled tuna'],
  // Fish, tuna, light, canned in water, drained solids (Includes foods for USDA's Food Distr (86 kcal)
  173709: ['tuna', 'canned tuna'],
  // Fish, cod, Atlantic, cooked, dry heat (105 kcal)
  171956: ['cod', 'cod fillet', 'baked cod'],
  // Fish, trout, rainbow, farmed, cooked, dry heat (168 kcal)
  173718: ['trout', 'trout fillet'],
  // Crustaceans, shrimp, cooked (99 kcal)
  175180: ['shrimp', 'prawn', 'grilled shrimp'],
  // Egg, whole, cooked, hard-boiled (155 kcal)
  173424: ['egg', 'boiled egg', 'hard boiled egg', 'soft boiled egg'],
  // Egg, whole, cooked, fried (196 kcal)
  173423: ['fried egg', 'sunny side up egg'],
  // Egg, whole, cooked, scrambled (149 kcal)
  172187: ['scrambled egg'],
  // Egg, whole, cooked, poached (143 kcal)
  172186: ['poached egg'],
  // Egg, whole, cooked, omelet (154 kcal)
  172185: ['omelet', 'omelette'],
  // Egg, white, raw, fresh (52 kcal)
  172183: ['egg white'],
  // Egg, yolk, raw, fresh (322 kcal)
  172184: ['egg yolk'],
  // ── Dairy, legumes and nuts ──
  // Cheese, cheddar (Includes foods for USDA's Food Distribution Program) (403 kcal)
  173414: ['cheese', 'cheddar', 'cheddar cheese', 'hard cheese'],
  // Cheese, mozzarella, whole milk (299 kcal)
  170845: ['mozzarella', 'mozzarella cheese'],
  // Cheese, feta (265 kcal)
  173420: ['feta', 'feta cheese'],
  // Cheese, parmesan, hard (392 kcal)
  170848: ['parmesan', 'parmesan cheese'],
  // Cheese, parmesan, grated (420 kcal)
  171247: ['grated parmesan', 'grated parmesan cheese'],
  // Cheese, swiss (393 kcal)
  171251: ['swiss cheese', 'emmental', 'emmentaler'],
  // Cheese, gouda (356 kcal)
  171241: ['gouda', 'gouda cheese'],
  // Cheese, brie (334 kcal)
  172177: ['brie', 'brie cheese', 'camembert'],
  // Cheese, goat, soft type (264 kcal)
  173435: ['goat cheese'],
  // Cheese, blue (353 kcal)
  172175: ['blue cheese'],
  // Cheese, cream (350 kcal)
  173418: ['cream cheese'],
  // Cheese, ricotta, whole milk (150 kcal)
  170851: ['ricotta', 'ricotta cheese'],
  // Cheese, cottage, lowfat, 2% milkfat (81 kcal)
  172182: ['cottage cheese'],
  // Yogurt, plain, whole milk (61 kcal)
  171284: ['yogurt', 'plain yogurt', 'yoghurt', 'natural yogurt'],
  // Yogurt, Greek, plain, whole milk (97 kcal)
  171304: ['greek yogurt', 'greek yoghurt'],
  // Cream, sour, cultured (198 kcal)
  171257: ['sour cream'],
  // Milk, whole, 3.25% milkfat, with added vitamin D (61 kcal)
  171265: ['milk', 'whole milk'],
  // Butter, salted (717 kcal)
  173410: ['butter'],
  // Ice creams, vanilla (207 kcal)
  167575: ['ice cream', 'vanilla ice cream'],
  // Tofu, extra firm, prepared with nigari (83 kcal)
  174290: ['tofu', 'firm tofu'],
  // Tofu, fried (270 kcal)
  172451: ['fried tofu'],
  // Tempeh (192 kcal)
  174272: ['tempeh'],
  // Edamame, frozen, prepared (121 kcal)
  168411: ['edamame'],
  // Lentils, mature seeds, cooked, boiled, without salt (116 kcal)
  172421: ['lentil'],
  // Chickpeas (garbanzo beans, bengal gram), mature seeds, cooked, boiled, without salt (164 kcal)
  173757: ['chickpea', 'garbanzo bean'],
  // Beans, black, mature seeds, cooked, boiled, without salt (132 kcal)
  173735: ['black bean'],
  // Beans, kidney, red, mature seeds, cooked, boiled, without salt (127 kcal)
  175194: ['kidney bean', 'red kidney bean', 'red bean'],
  // Beans, white, mature seeds, cooked, boiled, without salt (139 kcal)
  175203: ['white bean', 'cannellini bean'],
  // Beans, pinto, mature seeds, cooked, boiled, without salt (143 kcal)
  175200: ['pinto bean'],
  // Beans, baked, home prepared (155 kcal)
  173731: ['baked beans'],
  // Hummus, commercial (237 kcal)
  174289: ['hummus'],
  // Nuts, almonds (579 kcal)
  170567: ['almond'],
  // Nuts, walnuts, english (654 kcal)
  170187: ['walnut'],
  // Nuts, cashew nuts, raw (553 kcal)
  170162: ['cashew', 'cashew nut'],
  // Peanuts, all types, dry-roasted, without salt (587 kcal)
  173806: ['peanut'],
  // Nuts, pistachio nuts, raw (560 kcal)
  170184: ['pistachio'],
  // Nuts, coconut meat, raw (354 kcal)
  170169: ['coconut', 'coconut meat'],
  // Seeds, sunflower seed kernels, dried (584 kcal)
  170562: ['sunflower seed'],
  // Seeds, chia seeds, dried (486 kcal)
  170554: ['chia seed'],
  // ── Fats, sauces and sweets ──
  // Oil, olive, salad or cooking (884 kcal)
  171413: ['olive oil'],
  // Oil, canola (884 kcal)
  172336: ['canola oil', 'rapeseed oil'],
  // Oil, sunflower, linoleic, (approx. 65%) (884 kcal)
  171025: ['sunflower oil'],
  // Salad dressing, mayonnaise, regular (680 kcal)
  171009: ['mayonnaise', 'mayo'],
  // Catsup (101 kcal)
  168556: ['ketchup', 'tomato ketchup', 'catsup'],
  // Sauce, salsa, ready-to-serve (29 kcal)
  174524: ['salsa', 'tomato salsa'],
  // Sauce, pasta, spaghetti/marinara, ready-to-serve (50 kcal)
  171192: ['tomato sauce', 'marinara', 'marinara sauce', 'pasta sauce'],
  // Soy sauce made from soy and wheat (shoyu) (53 kcal)
  174277: ['soy sauce'],
  // Peanut Butter, smooth (Includes foods for USDA's Food Distribution Program) (588 kcal)
  174294: ['peanut butter'],
  // Honey (304 kcal)
  169640: ['honey'],
  // Jams and preserves (278 kcal)
  169641: ['jam', 'strawberry jam', 'fruit jam'],
  // Sugars, granulated (387 kcal)
  169655: ['sugar', 'white sugar'],
  // Chocolate, dark, 70-85% cacao solids (598 kcal)
  170273: ['dark chocolate'],
  // Orange juice, canned, unsweetened (47 kcal)
  169099: ['orange juice'],
};
