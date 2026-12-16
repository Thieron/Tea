All sounds in this folder were synthesised from scratch for this project (numpy, no samples),
so they are free to use, change or ship with no licence or credit needed.

music/      day_lofi.ogg (72 BPM, soft beat) and evening_lofi.ogg (slower, no drums).
            They loop seamlessly and crossfade at 5:30 pm and 6:00 am in-game.
ambience/   street_day.ogg / street_night.ogg (birds and distant traffic / crickets),
            plus short loops for car engines, the boiling kettle and the shop cat's purr.
sfx/        one-shot effects (pickup, place, pour, scoop, door_bell, register, ...).

Swapping in your own: keep the same file name (or edit the paths at the top of
autoload/audio_manager.gd). Music and ambience should be .ogg; they are set to loop in code.
Effects can be .wav or .ogg (change SFX_DIR / the extension in audio_manager.gd for .ogg).
Volumes: Esc > pause menu > Music / Ambience / Effects sliders (saved to user://settings.json).
