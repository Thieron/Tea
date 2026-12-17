# Cozy Tea Shop (Godot 4.8)

Open with: Godot Project Manager > Import > select `project.godot`. Press F5 to play.

## Controls (first-person)
WASD / arrows move · Shift sprint · Space jump · E or Left-Click use · Esc pause menu.
Whatever you carry shows in your hand; look at an empty coaster or shelf slot and press E to put it down.
Default keys are added at startup by `scenes/player/player_input.gd`. To rebind, add an action
with the same name (move_forward, interact, ...) in Project Settings > Input Map; yours wins.

## Try in Step 2
- New game asks you to name your shop and make your barista (saved in your save slot).
- Look at a pendant lamp over the counter and press E to switch it off/on.
- Walk to the mirror (right wall, by the door), look at yourself, press E to restyle live.
- The POS computer on the left of the counter opens the shop (see Step 5 below).
- The back shelf shows a tin for each unlocked tea (Earl Grey and Sencha in a new game).
- Step 1's smoke test still works: open `scenes/debug/game_manager_test.tscn` and press F6.

## Try in Step 3 (brewing, day/night, shop hours)
A day: flip the OPEN/CLOSED sign on the door to OPEN. The clock jumps to opening time and runs
(top of the screen). At closing time the sign flips itself to CLOSED, the evening passes quickly,
and time stops late at night until you flip the sign to OPEN again, which starts the next day.
Closed early by mistake? Flip it back before closing time to reopen the same day.
The chalkboard next to the door (the hours board) sets opening/closing times and day speed.

Making a drink. Front counter (staff side, left to right): computer, bell, spare spots, kettle on
its base, prep mat with the teapot, cup stack. Back counter (turn around): spare spots,
a mini fridge with the milk, ice maker in the cabinet below, sink. The add-ins live at the back
so nothing gets added by accident while you serve.
1. Ring the bell for a practice order (customers arrive in Step 4). It appears top right.
2. Kettle: press E to boil.
3. Grab a tin from the back shelf, look at the teapot, press E to scoop leaves. Put the tin back
   (or on any spot).
4. Pour hot water: pick up the hot kettle and use the teapot, or pick up the teapot and use
   the kettle. (The kettle only boils on its base; put it back there to reboil.)
   The ring fills while it steeps, turns gold when ready, and slowly goes orange if left too long
   (that only trims the tip a little).
5. Take a cup from the stack. Turn around to add milk from the carton in the mini fridge and ice
   at the ice maker (it never runs out).
6. Put the cup on the prep mat, pick up the teapot, look at the cup, press E to pour.
   (Or hold the cup and use the teapot.)
7. Pick up the cup and put it on any mint coaster on the customer side. Paid!
Wrong add-ins only reduce the tip. A drink nobody ordered stays put; pour it out at the sink
(back counter), which also rinses the teapot.

## Try in Step 4 (customers)
Flip the sign to OPEN. A few in-game minutes later customers walk up the sidewalk, the door
swings open for them, and they take a free barstool. They think for a moment, then order (speech
bubble + the order list). Put their drink on the mint coaster in front of their seat. They
pick it up, sip, say something nice, and leave. Look at a customer to see what they want.
No timers: they wait as long as it takes. Customers only come while the sign says OPEN and it's
within shop hours. Anyone still around when the next day starts has gone home overnight.
The navmesh is baked automatically at startup (no editor baking needed).
Tune arrival rates on the TeaShop/Customers node (min/max minutes between customers).

## Try in Step 5 (shop computer)
Use the computer on the left end of the front counter.
- Tea Catalog: spend XP to unlock teas. The tin appears on the back shelf right away.
  Matcha Latte needs the Matcha Frother first.
- Supplies & Upgrades: restock cups and milk; buy the Faster Kettle, Big Teapot
  (3 cups per brew) and Matcha Frother; buy decorations (wall art, hanging plants, fairy lights,
  a sleepy shop cat on the window sill, and from Step 6 tea posters, a gallery wall and a neon
  sign). Decorations pop into the shop when bought.
Esc or Close shuts the computer.

## Try in Step 6 (sound, the street, more life)
- Sound: soft lo-fi music (a gentler, drum-free track in the evening), street ambience that's
  quieter indoors (birds by day, crickets at night), and effects for nearly everything: picking
  up and putting down, scooping, pouring, the kettle clicking on and bubbling, ice, the door
  bell, the register when you serve, footsteps, customers sipping, the cat purring up close.
  Cars whoosh past with doppler. Esc > pause menu has Music / Ambience / Effects sliders.
- The street: step outside. The shop has an upper floor, a "Cozy Tea Shop" sign and striped
  awnings, with neighbours either side and a row of shops across a two-lane road. Cars drive
  both ways (headlights at night), people stroll along both sidewalks (fewer at night), trees
  sway, a real sky changes colour through the day, street lamps and windows light up at dusk.
  The shop window is now clear glass, so you can watch it all from inside.
- Inside: a chalkboard menu on the left wall lists your teas and prices (updates when you
  unlock one), and a wall clock above the hours board shows shop time.
- Three new decorations at the computer: Tea Posters, Gallery Wall and a Neon Sign.
- Your counter is remembered: the teapot, kettle, tins and cups (and what's in them) are where
  you left them when you come back. Anything in your hands is put down on a free spot.
- Real models: see `docs/MODELS.md` for swapping any placeholder shape for a .glb model.
- The street is tuned in `TeaShop/Street/Traffic` (gaps between cars and walkers, day and
  night) and the time-of-day look in the KEYS table of `scenes/shop/day_night_lighting.gd`.

## Try in Step 7 (save slots, new characters, coffee, food)
- Title screen: **Continue** (your latest shop), **New game** (pick one of 3 slots, name your shop,
  make your barista) and **Load game** (load or delete any slot). Your old save moves into slot 1
  automatically. Each slot has its own barista; the shop's name goes on the sign outside.
  Esc > "Save & quit to menu" saves first.
- Characters: rounder, friendlier people with faces that blink, three body types and heights,
  11 hairstyles, eye and mouth styles, freckles or blush, facial hair, tees / sweaters / hoodies /
  collared shirts, trousers / shorts / skirts, shoe colours and more accessories. Customers and
  people outside all look different (and don't wear aprons).
- Coffee (computer > Supplies & Upgrades > Equipment):
  - **Coffee Maker** ($120): put the pot on the warming plate, press E to brew (uses coffee beans),
    then pour. House Coffee goes on the menu right away.
  - **Espresso Machine** ($320): put a cup on the drip tray and press E for a shot (again for a
    double). Fill the milk pitcher at a milk jar or fridge carton, put it under the steam wand,
    pick it up at "steamed" (latte, mocha, hot chocolate) or "foamy" (cappuccino), and pour.
    Americano = shot + hot water from a kettle. Iced lattes and mochas use cold milk and ice.
    Unlock each drink in the Menu Catalog with XP. The cocoa tin sits beside the machine.
  - **Syrup Station** ($90): vanilla and caramel pumps on the back counter (unlock them with XP).
- Food:
  - **Display Fridge** ($180) on the right wall: cakes ready to serve, plus oat, almond and coconut
    milk cartons (unlock the plant milks with XP; some customers then ask for them).
  - **Stove & Oven** ($260): take a plate from the stack, take food from the pantry shelf, put the
    plate in the oven (the door closes, then dings open) or on the griddle. Early or "extra crispy"
    only trims the tip.
  - Customers often order a drink and something to eat. Serve both on their coaster, one after the
    other; they eat and drink together.
- More equipment: Second and Third Kettle, Second Teapot (back counter), Tip Jar (+$1 an order).
  New decorations: Flower Boxes and Bunting.
- The cabinets have doors, open cubbies with baskets and bowls, a tea towel, and the shelves have
  plants, cookbooks, jars, a radio and ivy. The new coffee bar and kitchen corner are there from the
  start; the machines appear when you buy them. The mirror moved to the wall beside the door.
- The computer's catalog is now the Menu Catalog: Teas, Coffee & Cocoa, Food and Add-ins.

## Changes after Step 7
- The milk now lives in a little glass-door mini fridge on the back counter (where the jars were).
- (Honey and sugar were switched off here; they're back in Step 9, one per drink.)
- The yellow "static function" warnings are gone, and customers' paths are worked out from
  collision shapes (no more navigation warning at startup).

## Try in Step 8 (table service, lounge, fireplace)
- Buying equipment now costs cash **and** XP, and everything that comes with it works straight
  away: the Coffee Maker puts House Coffee on the menu, the Espresso Machine puts Espresso on the
  menu (with cocoa), the Syrup Station's vanilla and caramel, the Display Fridge's plant milks and
  Cheesecake, the Stove's croissants and the Matcha Frother's Matcha Latte. The card shows both
  prices ("$120 + 40 XP"). Other espresso drinks and foods are still unlocked with XP in the
  Menu Catalog. If you already own a machine, its add-ins are switched on when you load your save.
- New **Seating** section on the computer:
  - **Café Tables** ($150 + 30 XP): two tables with chairs on the rug.
  - **Patio Tables** ($160 + 40 XP, after the café tables): two bistro tables with sun umbrellas
    out front.
  - **Window Lounge** ($240 + 60 XP, after the café tables): sofa under the window, armchair, coffee
    table, side table, floor lamp, rug and a little book shelf.
- Table, patio and lounge customers walk up to the counter (right of the last barstool), order,
  say where they'll sit ("I'll be at Table 2") and go and sit down. Put their order on any coaster
  at their table (the order list says which table). You can take it over before they've even sat
  down; it waits for them. If someone's already ordering at the counter, the next one orders from
  their table instead. Barstool customers work exactly as before.
- **Fireplace** (Decorations, $200): in the front corner by the window, with a crackling fire,
  flickering light, candles and a garland on the mantel, and a log basket.
- People sit properly in chairs and on the sofa now (their knees bend), and bend their knees a
  little when they walk.
- The front-left plant moved next to the window to make room, and the syrups moved next to the mini
  fridge so they no longer overlap the matcha frother.

## Try in Step 9 (seasons, weather, sweeteners)
- **Seasons**: spring, summer, autumn and winter, 21 days each (a year is 84 days). Day 1 is the
  first day of spring. The HUD shows the date and the weather, e.g. "Spring, Day 3 · Rainy".
- **Weather** is rolled each morning from the season's odds and lasts all day:
  - Sunny, Cloudy, Rainy (spring, summer showers, autumn), Snowy (winter) and Foggy.
  - Clouds dim the sun and grey the sky. Rain and snow fall over the street (watch through the
    window), fog pulls the haze in, the sidewalk goes dark and shiny in the rain, and you hear the
    rain (snow muffles the street).
  - People on the sidewalk carry umbrellas on wet days. Nobody sits on the patio in rain or snow,
    and fewer customers come out in bad weather.
  - Iced drinks are more popular in summer and on sunny days; hot ones in winter and when it's wet.
- **The street changes**: tree leaves are fresh green and blossom in spring, deep green in
  summer, orange, red and gold in autumn, and snowy in winter. Autumn leaves blow down the
  street, blossom petals drift in spring, fireflies come out on summer nights, and in winter
  there's snow on the roofs, sills, awnings, signs and planters, and banks of snow along the curbs.
- **Seasonal specials**: free, and on the menu only in their season (customers love them then):
  - Spring: Cherry Blossom Tea, Lavender Latte, Strawberry Shortcake, Lavender syrup.
  - Summer: Peach Iced Tea, Strawberry Latte (iced), Lemon Tart, Strawberry syrup.
  - Autumn: Apple Cinnamon Tea, Pumpkin Spice Latte, Pumpkin Pie, Pumpkin Spice syrup.
  - Winter: Peppermint Tea, Gingerbread Latte, Gingerbread Cookies, Gingerbread syrup.
  The seasonal tea tin appears on the tea shelf and the dessert in the display fridge; the lattes
  need the Espresso Machine, the desserts the Display Fridge, and the syrup the Syrup Station. A
  fresh batch of the season's syrup (10) arrives each season (third pump on the syrup station).
  Restock it at the computer while it's in season. Seasonal syrups also turn up in
  cappuccinos, hot chocolates and matcha lattes. The chalkboard sign out front and the top of the
  menu board list the specials. The catalog shows when each one comes back.
- **Seasonal decorations** (computer > Decorations): Spring Blossoms, Summer Sunshine, Autumn
  Harvest and Winter Lights. Buy them any time; each comes out only in its season (counter
  centrepiece, window garland, planters or pumpkins by the door, and in winter a little tree, a
  wreath, window lights and stockings on the fireplace).
- **Sugar and honey are back**: a sugar jar and a honey pot (on a tray next to the mini fridge
  since Step 10), from the start. One sweetener per drink: customers ask for sugar or honey, never both, and a cup
  that has one won't take the other.
- The matcha frother moved a little to the right to make room for the third syrup pump.
- Testing (only when you play from the editor): **F9** jumps to the first day of the next season,
  **F10** switches to the next kind of weather, **F11** starts a rush. They're saved, so use a
  spare save slot.

## Try in Step 10 (rushes, calendar, tidier counter)
- **Rushes**: some days (not every day, and none on your first two) have a busy spell: a morning,
  lunch, afternoon or dinner rush, about an hour to an hour and a half long. Sunny days are more
  likely to be busy; rainy, snowy and foggy days less. During a rush customers pour in (often in
  pairs), the top bar says RUSH HOUR, and every order pays $2 extra. You get a heads-up in the
  morning message and on the calendar, and a message when it starts and ends. Buying more seats
  (tables, patio, lounge) means more people can come in during a rush.
- **Wall calendar**: on the left wall behind the counter, beside the menu board. It shows the
  season, all 21 days with today circled and the past days crossed off, today's weather and any
  rush. Use it to hear the details (date, weather, rush, days until next season). The date is no
  longer in the top bar, which now shows the weather, time and OPEN/CLOSED.
- The sugar jar and honey pot moved off the mini fridge onto their own little tray on the back
  counter, just left of it.
- The tea tins now start at the other end of the shelf (the right-hand end, by the kettle,
  teapot and sink). Existing saves move them there on load.
- Testing (from the editor): **F11** starts a rush right now (with the shop open).

## Try in Step 11 (main counter)
- No barstool in front of the register any more: the five stools (and their coasters) are spread
  along the rest of the counter, and customers order a little further right.
- The main counter is livelier on both sides:
  - Customer side: panelled front with a kick plate and trim, a brass foot rail, an "ORDER HERE"
    chalkboard at the ordering end, and a little take-home tea shelf by the register.
  - Your side: drawers and cabinet doors with brass pulls and knobs, a tea towel, and three open
    cubbies with to-go cups and lids, napkins, tea gift boxes and loose tea, saucers, teacups and
    a spare teapot.

## Adding content in the Inspector
- New tea / coffee / food: right-click `data/teas/`, `data/coffee/` or `data/food/` > Create New >
  Resource > TeaRecipe, CoffeeRecipe or FoodRecipe. Give it a unique `id`. GameManager picks up
  every menu item in those folders automatically, no code changes. A CoffeeRecipe is defined by
  what's in the cup (base, hot water, milk style, required add-ins); a FoodRecipe by where it's
  prepared (fridge, oven, griddle), its shape and the stock item it uses.
- New add-in: `data/addins/` > AddIn. The flag must be one of MenuItem.EXTRA_* (they're fixed in
  code); put a Dispenser with the same add_in_id somewhere in the shop.
- Seasonal anything: set `season` on a menu item, add-in or decoration UpgradeItem (and on the
  owned_decoration.gd node in the shop). Tweak the weather odds, iced-drink chances and customer
  numbers per season in `resources/seasons.gd`.
- New swatch colour: add a hex code to a palette in `resources/character_appearance.gd`.
- New hair style / accessory: add it to the enum in `character_appearance.gd`, then add a child
  node with the same name under HeadPivot/Hair or HeadPivot/Accessories in `character_model.tscn`.
- Anything usable: add an Area3D with `scenes/interaction/interactable.gd` + a CollisionShape3D
  as a child of the object, set its prompt text, and connect its `interacted` signal.
- New shop item: right-click `data/upgrades/` > Create New > Resource > UpgradeItem. Pick a
  category: SUPPLIES (repeatable restock: set stock_item_id + stock_amount), EQUIPMENT (check it
  in code with GameManager.has_upgrade(id); set xp_cost to charge XP too), DECORATION or SEATING.
  Menu items and add-ins whose required_upgrade_id is an equipment id come with it (menu items
  need unlocked_by_default ticked; add-ins get their starter_stock once).
- New seat: add a Marker3D with `scenes/customers/customer_seat.gd` at hip height (about 0.42 m
  for a chair), facing the way the customer should face, with a unique seat_index (10 and up) and
  a place_name. Put a ServingSpot with the same seat_index on the table. Put both inside a node
  with owned_decoration.gd so they only count once bought.
- New decoration: build/import the model anywhere in tea_shop.tscn, add `scenes/shop/owned_decoration.gd`
  to its root node and set upgrade_id to your UpgradeItem's id. It stays hidden until bought.

## Palette (materials/)
Sampled from the reference photo. The photo's colours already include warm light and shadow,
so each albedo is lifted and slightly neutralised; the in-game pendant lights add the warmth back.

| Material            | Albedo   | Photo sample | Notes                          |
|---------------------|----------|--------------|--------------------------------|
| wall_ochre          | #D4973F  | #A4652D      | back wall, mustard ochre       |
| counter_wood        | #A8482A  | #B44B21      | roughness 0.35, varnished top  |
| panel_mint          | #A6D3D8  | #54A5BF      | lower counter paneling         |
| shelf_white         | #F1ECE2  | #D6A771      | upper shelving (warm-lit)      |
| ceiling_cream       | #D8C6A6  | #9C7147      | ceiling                        |
| duct_metal          | #B7B3AA  | #84735C      | metallic 0.85, ducts           |
| stool_wood          | #7A4228  | #441F14      | barstools                      |
| floor_wood          | #5C4636  | #35261D      | floor                          |
| pendant_shade       | #EEE7D8  | #C1B398      | emission #FFF1C1               |
| pendant light color | #FFD49A  | #FEFEB7 (clipped) | SpotLight3D / OmniLight3D  |
