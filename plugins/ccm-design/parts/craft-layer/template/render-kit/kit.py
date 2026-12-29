# kit.py — helpers a Blender 4.2+ scene script imports (`import kit`, on sys.path through render.sh): materials, bevelled primitives, studio light, cameras, Cycles settings and matched-camera layer passes.
# Misses: art direction (composition, palette, what to model) and any check of the result; tested on Blender 5.2 and 5.3, and 4.2 to 5.1 are untested.
# Why, limits, history: rationale/derivations/plugin-craft-layer.md § plugins/craft-layer/template/render-kit/kit.py
import math
import os
import sys
import time
from contextlib import contextmanager
from pathlib import Path
from types import SimpleNamespace

import bmesh
import bpy
from mathutils import Matrix, Vector

_groups = []


def args(**defaults):
    """The scene's `-- --name value` arguments, each typed like its default; an unknown name exits."""
    argv = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
    out = dict(defaults)
    pairs = iter(argv)
    for flag in pairs:
        key = flag[2:].replace('-', '_') if flag.startswith('--') else None
        if key not in out:
            raise SystemExit(f'render-kit: unknown argument {flag!r}; this scene takes '
                             + ', '.join('--' + k.replace('_', '-') for k in defaults))
        value = next(pairs, None)
        if value is None:
            raise SystemExit(f'render-kit: {flag} needs a value')
        kind = type(defaults[key])
        out[key] = (value.lower() in ('1', 'true', 'yes', 'on')) if kind is bool else (value if defaults[key] is None else kind(value))
    return SimpleNamespace(**out)


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    _groups.clear()
    return bpy.context.scene


def color(hex_str, alpha=1.0):
    """sRGB hex (#rgb or #rrggbb) to the linear RGBA Blender's colour inputs take."""
    h = hex_str.strip().lstrip('#')
    if len(h) == 3:
        h = ''.join(c * 2 for c in h)
    if len(h) != 6:
        raise ValueError(f'render-kit: {hex_str!r} is not a #rgb or #rrggbb colour')

    def linear(pair):
        c = int(pair, 16) / 255
        return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4
    return (linear(h[0:2]), linear(h[2:4]), linear(h[4:6]), alpha)


def shade(hex_str, amount):
    """Darker (amount < 0, toward black) or lighter (amount > 0, toward white) sRGB hex."""
    h = hex_str.strip().lstrip('#')
    h = ''.join(c * 2 for c in h) if len(h) == 3 else h
    rgb = [int(h[i:i + 2], 16) for i in (0, 2, 4)]
    rgb = [c + (255 - c) * amount if amount > 0 else c * (1 + amount) for c in rgb]
    return '#' + ''.join(f'{round(max(0, min(255, c))):02x}' for c in rgb)


# Principled BSDF sockets were renamed in 4.0; an older or newer name for the same input is tried in turn.
_SOCKETS = {
    'Coat Weight': ('Coat Weight', 'Coat'),
    'Emission Color': ('Emission Color', 'Emission'),
    'Specular IOR Level': ('Specular IOR Level', 'Specular'),
    'Transmission Weight': ('Transmission Weight', 'Transmission'),
    'Subsurface Weight': ('Subsurface Weight', 'Subsurface'),
}


def _socket(node, name):
    for n in _SOCKETS.get(name, (name,)):
        s = node.inputs.get(n)
        if s is not None:
            return s
    raise KeyError(f'render-kit: the Principled BSDF in Blender {bpy.app.version_string} has no {name!r} input; '
                   f'it has {", ".join(i.name for i in node.inputs)}')


def material(name, base='#cccccc', *, metallic=0.0, roughness=0.5, coat=0.0, coat_roughness=0.05,
             specular=0.5, transmission=0.0, ior=1.45, anisotropic=0.0, emission=None,
             emission_strength=0.0, micro=0.0):
    """A Principled material; `micro` varies roughness by that much with a fine noise so a flat face is not a mirror."""
    m = bpy.data.materials.new(name)
    if m.node_tree is None:
        m.use_nodes = True
    nodes, links = m.node_tree.nodes, m.node_tree.links
    bsdf = next((n for n in nodes if n.type == 'BSDF_PRINCIPLED'), None)
    if bsdf is None:
        bsdf = nodes.new('ShaderNodeBsdfPrincipled')
        out = next((n for n in nodes if n.type == 'OUTPUT_MATERIAL'), None) or nodes.new('ShaderNodeOutputMaterial')
        links.new(bsdf.outputs[0], out.inputs['Surface'])
    for socket, value in (('Base Color', color(base)), ('Metallic', metallic), ('Roughness', roughness),
                          ('Coat Weight', coat), ('Coat Roughness', coat_roughness),
                          ('Specular IOR Level', specular), ('Transmission Weight', transmission), ('IOR', ior),
                          ('Anisotropic', anisotropic), ('Emission Color', color(emission or base)),
                          ('Emission Strength', emission_strength)):
        _socket(bsdf, socket).default_value = value
    if micro:
        noise = nodes.new('ShaderNodeTexNoise')
        noise.inputs['Scale'].default_value = 60.0
        noise.inputs['Detail'].default_value = 6.0
        spread = nodes.new('ShaderNodeMapRange')
        spread.inputs['To Min'].default_value = max(0.0, roughness - micro)
        spread.inputs['To Max'].default_value = min(1.0, roughness + micro)
        links.new(noise.outputs['Fac'], spread.inputs['Value'])
        links.new(spread.outputs['Result'], _socket(bsdf, 'Roughness'))
    return m


PRESETS = {
    'gloss_plastic': dict(roughness=0.24, coat=0.35, coat_roughness=0.06, micro=0.04),
    'painted_metal': dict(metallic=0.15, roughness=0.36, coat=0.5, coat_roughness=0.12, micro=0.06),
    'brushed_metal': dict(metallic=1.0, roughness=0.3, anisotropic=0.45, micro=0.05),
    'chrome': dict(metallic=1.0, roughness=0.06),
    'rubber': dict(roughness=0.82, specular=0.3, micro=0.06),
    'glass': dict(roughness=0.02, transmission=1.0, ior=1.45),
    'led': dict(roughness=0.25, emission_strength=8.0),
}


def preset(kind, base, name=None, **overrides):
    """A material from PRESETS (gloss_plastic, painted_metal, brushed_metal, chrome, rubber, glass, led)."""
    if kind not in PRESETS:
        raise KeyError(f'render-kit: no preset {kind!r}; presets: {", ".join(PRESETS)}')
    return material(name or f'{kind}-{base}', base, **{**PRESETS[kind], **overrides})


@contextmanager
def group():
    """Collects every object a primitive creates inside the block, for render_layers()."""
    objs = []
    _groups.append(objs)
    try:
        yield objs
    finally:
        _groups.remove(objs)


def _link(obj, mat=None, loc=(0, 0, 0), rot=None):
    bpy.context.scene.collection.objects.link(obj)
    for g in _groups:
        g.append(obj)
    obj.location = loc
    if rot:
        obj.rotation_euler = rot
    if mat is not None and obj.data is not None:
        obj.data.materials.append(mat)
    return obj


def _mesh_object(name, bm, mat, loc, rot, smooth=True):
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    if smooth:
        me.polygons.foreach_set('use_smooth', [True] * len(me.polygons))
    me.update()
    return _link(bpy.data.objects.new(name, me), mat, loc, rot)


def _bevel(obj, width, segments=4, angle=30):
    if width <= 0:
        return obj
    b = obj.modifiers.new('bevel', 'BEVEL')
    b.width = width
    b.segments = segments
    b.limit_method = 'ANGLE'
    b.angle_limit = math.radians(angle)
    b.harden_normals = True
    b.miter_outer = 'MITER_ARC'
    obj.modifiers.new('normals', 'WEIGHTED_NORMAL').keep_sharp = True
    return obj


_PLANES = {'Z': None, 'Y': (math.pi / 2, 0, 0), 'X': (math.pi / 2, 0, math.pi / 2)}


def _plane_rotation(plane):
    if plane not in _PLANES:
        raise ValueError(f'render-kit: plane {plane!r} is not one of Z, Y, X')
    return _PLANES[plane]


def rounded_box(size, loc=(0, 0, 0), mat=None, radius=0.02, segments=4, rot=None, name='box'):
    """A box of size (x, y, z) centred on loc, every edge rounded by `radius` through a bevel modifier."""
    w, d, h = size
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    for v in bm.verts:
        v.co = Vector((v.co.x * w, v.co.y * d, v.co.z * h))
    obj = _mesh_object(name, bm, mat, loc, rot)
    return _bevel(obj, min(radius, 0.49 * min(size)), segments)


def cylinder(radius, depth, loc=(0, 0, 0), mat=None, axis='Z', bevel=0.005, vertices=64, name='cylinder'):
    """A capped cylinder along axis X, Y or Z, its cap rims rounded by `bevel`."""
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=vertices,
                          radius1=radius, radius2=radius, depth=depth)
    rot = {'Z': None, 'X': (0, math.pi / 2, 0), 'Y': (math.pi / 2, 0, 0)}[axis]
    obj = _mesh_object(name, bm, mat, loc, rot)
    return _bevel(obj, min(bevel, radius * 0.5, depth * 0.45), 3)


def rounded_plate(w, d, h, corner=0.1, loc=(0, 0, 0), mat=None, bevel=0.01, plane='Z', steps=10, name='plate'):
    """A w x d slab, h thick, with `corner`-radius corners in plan and `bevel`-rounded rims.
    plane Z lies flat facing up, Y stands facing -Y (the front), X stands facing +X."""
    c = max(0.0, min(corner, w / 2 * 0.999, d / 2 * 0.999))
    n_arc = steps if c > 1e-6 else 0
    ring = []
    for sx, sy, a0 in ((1, 1, 0), (-1, 1, 90), (-1, -1, 180), (1, -1, 270)):
        cx, cy = sx * (w / 2 - c), sy * (d / 2 - c)
        for i in range(n_arc + 1):
            a = math.radians(a0 + 90 * i / max(n_arc, 1))
            ring.append((cx + c * math.cos(a), cy + c * math.sin(a)))
    n = len(ring)
    bm = bmesh.new()
    bottom = [bm.verts.new((x, y, -h / 2)) for x, y in ring]
    top = [bm.verts.new((x, y, h / 2)) for x, y in ring]
    bm.faces.new(list(reversed(bottom)))
    bm.faces.new(top)
    for i in range(n):
        j = (i + 1) % n
        bm.faces.new((bottom[i], bottom[j], top[j], top[i]))
    obj = _mesh_object(name, bm, mat, loc, _plane_rotation(plane))
    return _bevel(obj, min(bevel, h * 0.47), 4)


def tube(points, radius, mat=None, smooth=False, resolution=6, name='tube'):
    """A round tube through points (world coordinates), capped; smooth=True rounds the path through them."""
    cv = bpy.data.curves.new(name, 'CURVE')
    cv.dimensions = '3D'
    cv.bevel_depth = radius
    cv.bevel_resolution = resolution
    cv.use_fill_caps = True
    spline = cv.splines.new('NURBS' if smooth else 'POLY')
    spline.points.add(len(points) - 1)
    for p, xyz in zip(spline.points, points):
        p.co = (*xyz, 1.0)
    if smooth:
        spline.use_endpoint_u = True
        spline.order_u = min(4, len(points))
        spline.resolution_u = 16
    return _link(bpy.data.objects.new(name, cv), mat)


def text(body, size=0.3, depth=0.02, loc=(0, 0, 0), mat=None, font=None, align='CENTER', plane='Y', bevel=0.0,
         name='text'):
    """Extruded text `depth` thick, centred on its plane; font is a .ttf/.otf path, else Blender's built-in face."""
    cv = bpy.data.curves.new(name, 'FONT')
    cv.body = body
    cv.size = size
    cv.extrude = depth / 2
    cv.bevel_depth = bevel
    cv.align_x = align
    cv.align_y = 'CENTER'
    if font:
        cv.font = bpy.data.fonts.load(str(font), check_existing=True)
    return _link(bpy.data.objects.new(name, cv), mat, loc, _plane_rotation(plane))


def svg_logo(path, size=1.0, depth=0.03, loc=(0, 0, 0), mat=None, plane='Y', bevel=0.0, name='logo'):
    """An SVG file's filled shapes as one extruded mark `size` across its longer side, centred on loc."""
    import addon_utils
    path = Path(path)
    if not path.is_file():
        raise FileNotFoundError(f'render-kit: logo {path} not found')
    addon_utils.enable('io_curve_svg', default_set=False)
    before = set(bpy.data.objects)
    bpy.ops.import_curve.svg(filepath=str(path))
    curves = [o for o in bpy.data.objects if o not in before and o.type == 'CURVE']
    if not curves:
        raise ValueError(f'render-kit: {path} holds no filled shape Blender can import')
    corners = _bounds_points(curves)
    lo = Vector(tuple(min(p[i] for p in corners) for i in range(3)))
    hi = Vector(tuple(max(p[i] for p in corners) for i in range(3)))
    scale = size / max(hi.x - lo.x, hi.y - lo.y)
    pivot = _link(bpy.data.objects.new(name, None))
    for o in curves:
        for c in list(o.users_collection):
            c.objects.unlink(o)
        _link(o, None, o.location)
        o.parent = pivot
        o.matrix_parent_inverse = Matrix.Translation((lo + hi) / 2).inverted()
        o.data.extrude = depth / 2 / scale
        o.data.bevel_depth = bevel / scale
        o.data.materials.clear()
        if mat is not None:
            o.data.materials.append(mat)
    pivot.scale = (scale, scale, scale)
    pivot.location = loc
    pivot.rotation_euler = _plane_rotation(plane) or (0, 0, 0)
    return pivot


def _direction(azimuth, elevation):
    """Unit vector toward a viewer at azimuth degrees (0 = front, -Y; 90 = right, +X) and elevation degrees."""
    a, e = math.radians(azimuth), math.radians(elevation)
    return Vector((math.sin(a) * math.cos(e), -math.cos(a) * math.cos(e), math.sin(e)))


def aim(obj, target):
    obj.rotation_euler = (Vector(target) - obj.location).to_track_quat('-Z', 'Y').to_euler()


def _area(name, azimuth, elevation, distance, target, power, size, tint, shadow=True, ground=True):
    light = bpy.data.lights.new(name, 'AREA')
    light.shape = 'DISK'
    light.size = size
    light.energy = power
    light.use_shadow = shadow
    light.color = color(tint)[:3]
    obj = _link(bpy.data.objects.new(name, light), None, Vector(target) + _direction(azimuth, elevation) * distance)
    obj['rk_ground'] = ground
    aim(obj, target)
    return obj


def _ground_links():
    """Light linking for lights marked rk_ground: False keeps one off the shadow catchers, 'only' keeps it on them."""
    catchers = [o for o in bpy.context.scene.objects if o.is_shadow_catcher]
    for mode, state in ((False, 'EXCLUDE'), ('only', 'INCLUDE')):
        name = f'rk-ground-{state.lower()}'
        coll = bpy.data.collections.get(name) or bpy.data.collections.new(name)
        for o in list(coll.objects):
            coll.objects.unlink(o)
        for o in catchers:
            coll.objects.link(o)
        for entry in coll.collection_objects:
            entry.light_linking.link_state = state
        for light in (o for o in bpy.context.scene.objects if o.type == 'LIGHT' and o.get('rk_ground') == mode):
            light.light_linking.receiver_collection = coll if catchers else None


def studio(azimuth=45.0, target=(0, 0, 0), distance=12.0, strength=1.0, key_tint='#fff3e6', fill_tint='#eef3ff',
           sky='#e9edf3', floor='#7d838d', world_strength=0.35):
    """Key (camera-left, high), fill (camera-right, low) and rim (behind) area lights around the camera's
    azimuth, an overhead light for the ground, and a sky-over-floor world that lights softly and gives metal a
    horizon to reflect. The key shadows the product but never reaches a shadow catcher, and the overhead light
    reaches only the catcher, so the ground holds one compact contact shadow instead of a long one that runs out
    of the frame, and the product's colours are lit by key, fill, rim and world alone."""
    k = strength * (distance / 12.0) ** 2
    lights = [
        _area('key', azimuth - 65, 58, distance, target, 1700 * k, distance * 0.55, key_tint, ground=False),
        _area('fill', azimuth + 55, 18, distance, target, 450 * k, distance * 0.8, fill_tint, shadow=False),
        _area('rim', azimuth + 140, 16, distance, target, 700 * k, distance * 0.35, '#ffffff', shadow=False),
        _area('top', azimuth, 89, distance, target, 500 * k, distance * 0.4, '#ffffff', ground='only'),
    ]
    world = bpy.context.scene.world or bpy.data.worlds.new('studio')
    bpy.context.scene.world = world
    if world.node_tree is None:
        world.use_nodes = True
    nodes, links = world.node_tree.nodes, world.node_tree.links
    bg = next(n for n in nodes if n.type == 'BACKGROUND')
    coords = nodes.new('ShaderNodeTexCoord')
    split = nodes.new('ShaderNodeSeparateXYZ')
    ramp = nodes.new('ShaderNodeValToRGB')
    ramp.color_ramp.elements[0].position = 0.42
    ramp.color_ramp.elements[0].color = color(floor)
    ramp.color_ramp.elements[1].position = 0.62
    ramp.color_ramp.elements[1].color = color(sky)
    remap = nodes.new('ShaderNodeMapRange')
    remap.inputs['From Min'].default_value = -1.0
    links.new(coords.outputs['Generated'], split.inputs[0])
    links.new(split.outputs['Z'], remap.inputs['Value'])
    links.new(remap.outputs['Result'], ramp.inputs['Fac'])
    links.new(ramp.outputs['Color'], bg.inputs['Color'])
    bg.inputs['Strength'].default_value = world_strength
    return lights


def shadow_catcher(z=0.0, size=80.0, name='ground'):
    """An invisible ground at height z that keeps only the shadows falling on it, in the render's alpha."""
    bm = bmesh.new()
    bmesh.ops.create_grid(bm, x_segments=1, y_segments=1, size=size / 2)
    obj = _mesh_object(name, bm, material('ground', '#ffffff', roughness=1.0), (0, 0, z), None, smooth=False)
    obj.is_shadow_catcher = True
    return obj


def _camera(name, kind):
    data = bpy.data.cameras.new(name)
    data.type = kind
    data.clip_start = 0.05
    data.clip_end = 500.0
    obj = bpy.data.objects.new(name, data)
    bpy.context.scene.collection.objects.link(obj)
    bpy.context.scene.camera = obj
    return obj


def iso_camera(target=(0, 0, 0), azimuth=45.0, elevation=35.264, scale=6.0, name='iso'):
    """True isometric at the defaults (orthographic, 45 degrees round, arctan(1/sqrt 2) up); fit() frames it."""
    cam = _camera(name, 'ORTHO')
    cam.data.ortho_scale = scale
    cam.location = Vector(target) + _direction(azimuth, elevation) * 60.0
    aim(cam, target)
    return cam


def perspective_camera(target=(0, 0, 0), azimuth=35.0, elevation=22.0, distance=14.0, lens=70.0, name='three-quarter'):
    """A three-quarter perspective view; a long lens keeps a product's verticals close to parallel."""
    cam = _camera(name, 'PERSP')
    cam.data.lens = lens
    cam.location = Vector(target) + _direction(azimuth, elevation) * distance
    aim(cam, target)
    return cam


def _bounds_points(objects, boxes=False):
    """World-space vertices of the objects' evaluated geometry, or with boxes=True each object's 8 box corners."""
    bpy.context.view_layer.update()
    deps = bpy.context.evaluated_depsgraph_get()
    pts = []
    for o in objects:
        if o.type in {'MESH', 'CURVE', 'FONT', 'SURFACE', 'META'} and not o.hide_render:
            ev = o.evaluated_get(deps)
            vs = [ev.matrix_world @ v.co for v in ev.to_mesh().vertices]
            ev.to_mesh_clear()
            if boxes and vs:
                lo, hi = [min(v[i] for v in vs) for i in range(3)], [max(v[i] for v in vs) for i in range(3)]
                vs = [Vector((x, y, z)) for x in (lo[0], hi[0]) for y in (lo[1], hi[1]) for z in (lo[2], hi[2])]
            pts += vs
    if not pts:
        raise ValueError('render-kit: fit() was given no visible geometry')
    return pts


def _shadow_points(objects):
    """Where the objects' bounding-box corners land on each visible shadow catcher's plane, seen from the centre
    and the rim of every shadow-casting light, so a frame that holds them holds the shadow and its penumbra."""
    catchers = [o.matrix_world.translation.z for o in bpy.context.scene.objects if o.is_shadow_catcher and not o.hide_render]
    sources = []
    lights = (o for o in bpy.context.scene.objects
              if o.type == 'LIGHT' and o.data.use_shadow and not o.hide_render and o.get('rk_ground') is not False)
    for light in lights:
        r = light.data.size / 2 if light.data.type == 'AREA' else 0.0
        sources += [light.matrix_world @ Vector(c) for c in ((0, 0, 0), (r, 0, 0), (-r, 0, 0), (0, r, 0), (0, -r, 0))]
    corners = _bounds_points(objects, boxes=True)
    return [p + (p - s) * ((p.z - z) / (s.z - p.z)) for z in catchers for s in sources for p in corners if s.z > p.z > z]


def fit(cam, objects, margin=0.06, shadows=True):
    """Re-centre `cam` on the objects and size the frame so all of them fit with `margin` of the frame on each
    side. With shadows=True (call studio() first) the frame also holds their shadows on a shadow catcher, which a
    page would otherwise show cut off at the image edge."""
    shown = [o for o in objects if not o.is_shadow_catcher]
    pts = _bounds_points(shown) + (_shadow_points(shown) if shadows else [])
    r = bpy.context.scene.render
    aspect = r.resolution_x / r.resolution_y
    basis = cam.matrix_world.to_3x3()
    right, up, back = basis.col[0].normalized(), basis.col[1].normalized(), basis.col[2].normalized()
    grow = 1 + 2 * margin
    if cam.data.type == 'ORTHO':
        xs, ys = [p.dot(right) for p in pts], [p.dot(up) for p in pts]
        cam.location += right * ((max(xs) + min(xs)) / 2 - cam.location.dot(right))
        cam.location += up * ((max(ys) + min(ys)) / 2 - cam.location.dot(up))
        w, h = (max(xs) - min(xs)) * grow, (max(ys) - min(ys)) * grow
        cam.data.ortho_scale = max(w, h * aspect) if aspect >= 1 else max(w / aspect, h)
        return cam
    centre = sum(pts, Vector()) / len(pts)
    half = cam.data.angle / 2
    tan_w = math.tan(half) * (1 if aspect >= 1 else aspect)
    tan_h = math.tan(half) / (aspect if aspect >= 1 else 1)
    dist = max((p - centre).dot(back) + max(abs((p - centre).dot(right)) / tan_w, abs((p - centre).dot(up)) / tan_h) * grow
               for p in pts)
    cam.location = centre + back * dist
    return cam


def _gpu():
    prefs = bpy.context.preferences.addons['cycles'].preferences
    for kind in ('OPTIX', 'CUDA', 'HIP', 'METAL', 'ONEAPI'):
        try:
            prefs.compute_device_type = kind
        except TypeError:
            continue
        (prefs.refresh_devices if hasattr(prefs, 'refresh_devices') else prefs.get_devices)()
        devices = prefs.get_devices_for_type(kind)
        gpus = [d for d in devices if d.type != 'CPU']
        if gpus:
            for d in devices:
                d.use = d.type != 'CPU'
            return f'{kind}: {gpus[0].name}'
    prefs.compute_device_type = 'NONE'
    return None


def render_settings(size=1200, aspect=1.0, samples=128, view='Khronos PBR Neutral', look='None', exposure=0.0,
                    device='auto', denoise=True, transparent=True):
    """Cycles with a transparent film. The default view keeps a brand hex close to true on lit faces, where AgX
    turns a saturated accent pastel and Standard clips it toward yellow. RENDER_SIZE, RENDER_SAMPLES and
    RENDER_DEVICE (auto, gpu, cpu) in the environment override size, samples and device for a quick draft."""
    scene = bpy.context.scene
    size = int(os.environ.get('RENDER_SIZE') or size)
    samples = int(os.environ.get('RENDER_SAMPLES') or samples)
    device = (os.environ.get('RENDER_DEVICE') or device).lower()
    scene.render.engine = 'CYCLES'
    scene.render.resolution_percentage = 100
    scene.render.resolution_x = size if aspect >= 1 else round(size * aspect)
    scene.render.resolution_y = round(size / aspect) if aspect >= 1 else size
    gpu = _gpu() if device != 'cpu' else None
    if device == 'gpu' and not gpu:
        raise SystemExit('render-kit: RENDER_DEVICE=gpu but Cycles sees no GPU')
    scene.cycles.device = 'GPU' if gpu else 'CPU'
    scene.cycles.samples = samples
    scene.cycles.use_adaptive_sampling = True
    scene.cycles.use_denoising = denoise
    if denoise:
        scene.cycles.denoiser = 'OPENIMAGEDENOISE'
    scene.cycles.max_bounces = 10
    scene.cycles.glossy_bounces = 6
    scene.cycles.transmission_bounces = 10
    scene.cycles.sample_clamp_indirect = 6.0
    scene.cycles.blur_glossy = 0.5
    scene.render.film_transparent = transparent
    scene.cycles.film_transparent_glass = transparent
    try:
        scene.view_settings.view_transform = view
        scene.view_settings.look = look
    except TypeError as e:
        raise SystemExit(f'render-kit: Blender {bpy.app.version_string} rejects view {view!r} or look {look!r}: {e}')
    scene.view_settings.exposure = exposure
    settings = scene.render.image_settings
    settings.file_format = 'PNG'
    settings.color_mode = 'RGBA'
    settings.color_depth = '8'
    print(f'render-kit: Blender {bpy.app.version_string}, Cycles on {gpu or "CPU"}, '
          f'{scene.render.resolution_x}x{scene.render.resolution_y}, {samples} samples, {view}')
    return scene


def out_dir():
    d = Path(os.environ.get('RENDER_OUT') or Path.cwd() / 'renders')
    d.mkdir(parents=True, exist_ok=True)
    return d


def render(name, scale=1.0):
    """Renders the scene camera to <RENDER_OUT>/<name>.png, `scale` times the set resolution; returns the path."""
    r = bpy.context.scene.render
    size = (r.resolution_x, r.resolution_y)
    r.resolution_x, r.resolution_y = max(8, round(size[0] * scale)), max(8, round(size[1] * scale))
    path = out_dir() / f'{name}.png'
    r.filepath = str(path)
    _ground_links()
    started = time.time()
    try:
        bpy.ops.render.render(write_still=True)
    finally:
        r.resolution_x, r.resolution_y = size
    print(f'render-kit: wrote {path} in {time.time() - started:.1f}s')
    if os.environ.get('RENDER_LIST'):
        with open(os.environ['RENDER_LIST'], 'a', encoding='utf-8') as f:
            f.write(f'{path}\n')
    return path


def render_layers(layers, prefix=''):
    """Renders [(name, objects), ...] listed back to front as one PNG each through the same camera.
    In a layer's pass the layers behind it are holdouts (they cut it where they cover it and still shadow it) and
    the layers in front are hidden from the camera only, so their shadows and reflections land on it: the back
    layer carries the front layers' shadows, and the stacked PNGs recompose the full render."""
    every = [o for _, objs in layers for o in objs]
    saved = {o.name: (o.visible_camera, o.is_holdout, o.hide_render) for o in every}
    paths = []
    try:
        for i, (name, _) in enumerate(layers):
            for j, (_, objs) in enumerate(layers):
                for o in objs:
                    o.hide_render = False
                    o.visible_camera = j <= i
                    o.is_holdout = j < i
            paths.append(render(prefix + name))
    finally:
        for o in every:
            o.visible_camera, o.is_holdout, o.hide_render = saved[o.name]
    return paths
