# Swapping placeholder shapes for real 3D models

Everything in the shop is built from CSG boxes, cylinders and spheres so the game runs with no
art files. You can replace any of it with real models one piece at a time; the game keeps working
the whole way through. This guide covers where models go, how to swap each kind of object, and
which named child nodes the scripts need you to keep.

Scale: 1 unit = 1 metre. Floor at y = 0, counter tops at about 1.06 m, cups about 0.1 m tall,
characters about 1.75 m. Godot's forward direction is -Z.

## 1. Getting models in

1. Export from Blender (or download) as **.glb** (glTF binary). It keeps meshes, materials,
   textures and animations in one file.
2. Drop it into the project, for example `res://models/furniture/barstool.glb`. Godot imports
   it automatically the next time the editor has focus.
3. Double-click the .glb in the FileSystem dock to open the Advanced Import Settings if you need
   to fix scale (Root Scale), generate collision, or extract materials to edit them.

Free sources worth a look: Kenney (kenney.nl) and Quaternius (quaternius.com) publish low-poly
packs under CC0, and Poly Pizza (poly.pizza) collects many more. Check the licence of each pack
you use and credit the authors if it asks you to.

Keeping the cozy look: in the model's import settings (or on a MeshInstance3D's Surface Material
Override) you can use the existing palette materials in `materials/` (wall_ochre, counter_wood,
panel_mint, shelf_white, ...) so new models match the rest of the shop.

## 2. Static props (walls, counters, shelves, stools, buildings)

1. Open `scenes/shop/tea_shop.tscn` and find the object (for example `FrontCounter/CounterBase`).
2. Drag your .glb from the FileSystem dock onto the **same parent node** and move it into place.
3. Delete (or hide) the CSG pieces it replaces.
4. **Collision.** CSG nodes with "Use Collision" were what you and customers bumped into. Give
   the model collision one of two ways:
   - Import settings > select the mesh > Physics > Body Type: Static, Shape Type: Simple Convex
     (or Trimesh for hollow things like shelves), or
   - add a `StaticBody3D` with a `CollisionShape3D` (BoxShape3D) next to the model.
5. **Customers' walking map.** The nodes `Structure`, `FrontCounter`, `BackCounter`, `Barstools`,
   `Outside` and the two floor plants are in the group `navigation_geometry`; the navmesh is baked from everything
   under them at startup. Keep your models (or their collision) under those same nodes and
   customers will walk around them automatically. Nothing to bake in the editor.

Buildings across the street, the neighbours and the shop's upper floor (`Street`, `Neighbours`,
`ShopFront`) are only scenery: swap them freely, no collision needed. If you want their windows
to keep lighting up at night, use `materials/building_window_lit.tres` on the window surfaces
(DayNightLighting turns its glow up after dark). Street lamp heads use
`materials/street_lamp_glow.tres` the same way, and any OmniLight3D in the group
`street_lights` switches on at dusk.

## 3. Things you can pick up (cup, teapot, tea tin, kettle)

Each lives in its own scene in `scenes/brewing/`. The root node (an Area3D with the script and
its collision shape) must stay. Replace the visible meshes under it, but **keep these named
children**, because the script moves, hides or recolours them:

| Scene            | Keep these children                                              |
|------------------|------------------------------------------------------------------|
| cup.tscn         | `LiquidPivot`, `LiquidPivot/Liquid` (drink level), `LiquidPivot/Foam`, `Ice` |
| carafe.tscn      | `LiquidPivot`, `LiquidPivot/Liquid`, `StatusLabel`, `Steam`      |
| milk_pitcher.tscn | `Milk`, `SteamRing`, `StatusLabel`, `Steam`, `Hiss`             |
| plate.tscn       | `Food` (food models are built under it), `CookRing`, `StatusLabel` |
| teapot.tscn      | `SteepRing`, `StatusLabel`, `Steam`                              |
| tea_tin.tscn     | `Visual`, `Visual/Body`, `Visual/LabelBand`, `Visual/Lid` (tinted per tea) |
| kettle.tscn      | `HeatRing`, `StatusLabel`, `Steam`, `BoilSound`                  |
| dispenser.tscn   | `JarLook`, `CartonLook`, `BottleLook`, `TinLook` (each with a `Body`), `NameTag` |
| food_source.tscn | `Sample`, `NameTag`                                              |
| ice_maker.tscn   | `DoorPivot` (the flap that swings open)                          |
| cup_stack.tscn   | `Cups` (children are hidden as the stack shrinks)                |
| placement_spot   | `Coaster`                                                        |

Easiest route: make your model a child of the node it replaces (for example put
`teapot_body.glb` inside the teapot scene and delete the CSG body), and leave the named
nodes alone. `Liquid` is scaled on Y to show the tea level, so it should be a simple cylinder
whose origin sits at the bottom.

## 4. Other scripted props

Machines (each is its own scene in `scenes/brewing/`):

| Scene                 | Keep these children                                         |
|-----------------------|-------------------------------------------------------------|
| coffee_maker.tscn     | `Body`, `WarmingPlate` (with the pot on it), `BrewRing`, `StatusLabel`, `Drip` |
| espresso_machine.tscn | `Body`, `DripTray`, `SteamSpot`, `PitcherRest`, `ShotRing`, `StatusLabel`, `Stream` |

Appliances built in `tea_shop.tscn` (under `KitchenCounter`): the oven needs `Range/OvenSpot`
and `Range/OvenDoor` (rotates around its local X axis), the griddle `Range/GriddleSpot`; trays
appear at the Marker3D children of `Range/PantryTrays` and `Fridge/Desserts`. A spot's `station`
property is what makes it an oven, griddle, steam wand, warming plate or kettle base.

Other props:

| Scene / node             | Keep these children                                          |
|--------------------------|--------------------------------------------------------------|
| pendant_lamp.tscn        | `Shade`, `Bulb`, `SpotLight`, `GlowLight`, `Interactable`    |
| TeaShop/Entrance/FrontDoor | `Hinge` (rotates; put the door model under it), `Sensor` |
| open_sign.tscn           | `Board`, `FrontText`, `BackText`                             |
| hours_board.tscn         | `Text`                                                       |
| mirror.tscn              | `Frame`, `Glass`, `Interactable`, `OnScreenNotifier`, `SubViewport/MirrorCamera` |
| TeaShop/Interior/MenuBoard | `Items` (Label3D, rewritten when teas unlock)             |
| TeaShop/Interior/WallClock | `HourHand`, `MinuteHand` (rotate around their local Z)    |

## 5. Decorations sold at the computer

Put your model anywhere in `tea_shop.tscn`, add `scenes/shop/owned_decoration.gd` to its root
node, and set `upgrade_id` to the id of an UpgradeItem in `data/upgrades/`. It stays hidden
until bought and pops in when you buy it. Optional extras on the same script: `breathing_path`
(a child that gently breathes, like the cat) and `loop_sound` (any key from `LOOPS` in
`autoload/audio_manager.gd`, like `cat_purr`).

## 6. Characters (player, customers, people outside)

The character is a set of rigid parts on a simple rig (hips, knees, shoulders, neck), so it
animates without bones. The parts are `models/characters/*.obj` (sculpted, smooth meshes; the
face is painted-on shapes laid on the head). To replace one, drop your own .obj or .glb mesh in and
point that MeshInstance3D's `mesh` at it; keep the node name and its colour group.

Styles are child nodes named after their enum value (e.g. `TwinBuns`) in `HeadPivot/Hair`,
`HeadPivot/Face/Eyes`, `HeadPivot/Face/Mouths`, `HeadPivot/Face/Cheeks`, `HeadPivot/FacialHair`,
`HeadPivot/Accessories`, `Body/Tops`, `Body/Aprons` and `Body/Bottoms`, so you can replace one
hairstyle or hat with a model without touching the rest. Body type scales `Body`; height scales the
whole model; meshes take their colour from the group they're in (skin, hair, shirt...).

The player, customers, people outside and the character creator's preview all use `scenes/player/character_model.tscn`. Other scripts only talk to it through these
functions, so a rigged, animated character works as long as its scene keeps them:

`apply_appearance(look)`, `set_walk_speed(speed)`, `set_look_pitch(angle)`, `set_sitting(bool)`,
`set_arm_raise(amount)`, `get_hand_anchor()`.

Suggested route for a rigged model:
1. Make a new scene with your .glb as a child and an `AnimationTree` driving idle / walk / sit.
2. Attach a copy of `character_model.gd` and rewrite the bodies of those functions to set
   AnimationTree parameters instead of rotating the placeholder limbs.
3. `get_hand_anchor()` should return a Node3D attached to the right hand (a `BoneAttachment3D`
   on the hand bone works); held items are parented there.
4. Customisation: swap meshes or change material colours in `apply_appearance` using the
   colours in `CharacterAppearance` (skin, hair, apron, shirt).
5. Point `player.tscn`, `customer.tscn` and `scenes/street/passerby.tscn` at the new scene.
   On the player, put the body meshes on render layer 2 (player_body) so you don't see the
   inside of your own head; the mirror still shows them.

## 7. Cars

`scenes/street/car.tscn`. The front of the car points along **+X**. Keep `Body` and `Roof`
(painted a random colour), `HeadlightLeft`/`HeadlightRight` (glow at night), `HeadlightBeam`
(SpotLight3D) and `Engine` (the engine hum). If your car model is one mesh, point `car.gd`'s
`_body` at it and delete `_roof`, or put the paint on one material slot with
`set_surface_override_material`.

## 8. Checklist after swapping

- Press F5 and walk around: can you still bump into it and reach everything you need?
- Open the shop and watch a customer walk in: do they route around the new model?
- Look at it from the street and from inside in the evening: does the lighting still feel warm?
- If something stops working, the Output panel will usually name the missing child node
  (for example "Node not found: SteepRing"). Put a node with that name back.
