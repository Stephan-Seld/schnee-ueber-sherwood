"""Rendert eine .glb-Figur von vorn, schräg, seitlich und hinten,
wie auf dem Figurenblatt.

    Blender --background --factory-startup --python werkzeuge/vorschau.py \
        -- figuren/robin/robin.glb bau/vorschau/robin
"""

import math
import os
import sys

import bpy
from mathutils import Vector

quelle, ziel = sys.argv[sys.argv.index("--") + 1:][:2]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=os.path.abspath(quelle))

szene = bpy.context.scene
szene.render.engine = "BLENDER_EEVEE"
szene.render.resolution_x = 700
szene.render.resolution_y = 1100
szene.view_settings.view_transform = "Standard"
welt = bpy.data.worlds.new("Welt")
welt.use_nodes = True
welt.node_tree.nodes["Background"].inputs[0].default_value = (1, 1, 1, 1)
welt.node_tree.nodes["Background"].inputs[1].default_value = 0.9
szene.world = welt

sonne = bpy.data.objects.new("Sonne", bpy.data.lights.new("Sonne", "SUN"))
sonne.data.energy = 3.0
sonne.rotation_euler = (math.radians(50), 0, math.radians(30))
szene.collection.objects.link(sonne)

hoehe = max((o.matrix_world @ Vector(c)).z for o in szene.objects if o.type == "MESH" for c in o.bound_box)
kamera = bpy.data.objects.new("Kamera", bpy.data.cameras.new("Kamera"))
kamera.data.type = "ORTHO"
kamera.data.ortho_scale = hoehe * 1.12
szene.collection.objects.link(kamera)
szene.camera = kamera

os.makedirs(os.path.dirname(ziel), exist_ok=True)
# Die Figur schaut in Blender nach -Y; die Kamera wandert um sie herum.
for i, (name, winkel) in enumerate([("vorn", 0), ("schraeg", 35), ("seite", 90), ("hinten", 180)]):
    a = math.radians(winkel)
    kamera.location = (6 * math.sin(a), -6 * math.cos(a), hoehe / 2)
    kamera.rotation_euler = (math.radians(90), 0, a)
    szene.render.filepath = os.path.abspath(f"{ziel}_{i}{name}.png")
    bpy.ops.render.render(write_still=True)
print("VORSCHAU", ziel)
