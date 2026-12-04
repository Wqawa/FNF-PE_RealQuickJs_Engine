mods/0.6.3/ - mods for Psych Engine 0.6.3.

Each engine only reads its own mods folder, so a mod has to be copied into each
one you want it in. Switch engines in Options -> Switch Engine.

The list of mods and their on/off state is NOT kept here. It lives next to the
executable as modsList_0.6.3.txt.

Assets for this engine are under assets/0.6.3/, so an override of, say,
assets/0.6.3/images has to go in mods/0.6.3/images.

To start a new mod, grab modTemplate.zip from mods/body/. Note that 0.6.3 is an
older engine: it does not read Animate 2019+ spritemaps, and its note / stage /
event script API is the old one.
