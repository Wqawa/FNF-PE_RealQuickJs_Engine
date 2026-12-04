mods/body/ - mods for the modified 1.0.4 engine (the default one).

This is one of three mods folders, one per engine. Each engine only reads its own:
  mods/body/     this one
  mods/1.0.4/    original Psych Engine 1.0.4
  mods/0.6.3/    Psych Engine 0.6.3
Switch engines in Options -> Switch Engine. A mod you want in more than one engine
has to be copied into each folder.

The list of mods and their on/off state is NOT kept here. It lives next to the
executable as modsList_body.txt, so the three engines never overwrite each other.

If you're a beginner, we recommend you extract modTemplate.zip to get started on developing your mod.
Read the Psych GitHub wiki here:
https://github.com/ShadowMario/FNF-PsychEngine/wiki
Read the Lua Script API here:
https://shadowmario.github.io/psychengine.lua/

You can also add or edit specific files without the mod template, you just have to re-create the path to said file.

ABOUT EDITING:
If you want to change something, for example, within assets/body/shared/images,
said edited files *must* be put in mods/body/images, the engine will handle the rest.
