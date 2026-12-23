# hero-dock.py — example render-kit scene: a shipping container docking on a server unit, as two matched layers (subject, base) and one accent tile, coloured and marked by its arguments.
# Misses: a brand of its own (no --logo leaves the container with only its --label); --accent is read as sRGB.
# Why, limits, history: rationale/derivations/plugin-craft-layer.md § plugins/craft-layer/template/render-kit/examples/hero-dock.py
import kit

a = kit.args(accent='#3b6cff', logo='', label='KITU 204118', size=1400, samples=160, prefix='hero-')
kit.reset()

paint = kit.preset('painted_metal', a.accent, 'paint')
paint_dark = kit.preset('painted_metal', kit.shade(a.accent, -0.3), 'paint-dark')
gloss = kit.preset('gloss_plastic', a.accent, 'accent-gloss')
white = kit.preset('gloss_plastic', '#f3f4f6', 'white')
shell = kit.preset('painted_metal', '#dfe3e8', 'shell', metallic=0.35)
alu = kit.preset('brushed_metal', '#c4c9d0', 'aluminium')
gun = kit.preset('painted_metal', '#474d57', 'gunmetal', metallic=0.6, coat=0.2)
ink = kit.material('ink', '#15181d', roughness=0.42, metallic=0.3, micro=0.05)
bezel = kit.material('bezel', '#272b32', roughness=0.5, metallic=0.4, micro=0.05)
pad = kit.preset('painted_metal', '#9aa1ab', 'pad', metallic=0.5, roughness=0.45)
chrome = kit.preset('chrome', '#d9dce0')
rubber = kit.preset('rubber', '#1b1d21')
led_green = kit.preset('led', '#36f29a', 'led-green')
glow = kit.preset('led', a.accent, 'led-accent', emission_strength=5.0)

UNIT_W, UNIT_D, UNIT_H = 4.7, 2.5, 0.62
BOX_L, BOX_W, BOX_H = 4.0, 1.6, 1.7


def server_unit(z0, n, dock):
    zc = z0 + UNIT_H / 2
    front = -UNIT_D / 2
    kit.rounded_plate(UNIT_W, UNIT_D, UNIT_H, 0.14, (0, 0, zc), shell, bevel=0.045)
    kit.rounded_plate(UNIT_W - 0.5, UNIT_H - 0.16, 0.04, 0.05, (0, front - 0.01, zc), bezel, bevel=0.012, plane='Y')
    for i in range(25):
        kit.rounded_plate(0.034, UNIT_H - 0.3, 0.02, 0.017, (-1.92 + i * 0.075, front - 0.03, zc), gun, bevel=0.006, plane='Y')
    for k, x in enumerate((0.3, 0.8, 1.3)):
        kit.rounded_plate(0.42, 0.3, 0.03, 0.035, (x, front - 0.035, zc), gun, bevel=0.008, plane='Y')
        kit.rounded_box((0.28, 0.02, 0.04), (x - 0.03, front - 0.055, zc - 0.08), alu, radius=0.008)
        kit.cylinder(0.016, 0.02, (x + 0.15, front - 0.055, zc + 0.08), led_green if k != 2 or n else glow, axis='Y')
    for k, x in enumerate((1.72, 1.82, 1.92)):
        kit.cylinder(0.022, 0.02, (x, front - 0.04, zc + 0.12), glow if k == 2 else led_green, axis='Y')
    kit.cylinder(0.075, 0.03, (1.98, front - 0.04, zc - 0.05), chrome, axis='Y', bevel=0.008)
    kit.cylinder(0.05, 0.034, (1.98, front - 0.045, zc - 0.05), ink, axis='Y')
    for sx in (-1, 1):
        kit.rounded_box((0.06, 0.07, UNIT_H - 0.22), (sx * 2.17, front - 0.04, zc), alu, radius=0.025)
    for row in (-0.12, 0.12):
        for i in range(12):
            kit.rounded_plate(0.07, 0.16, 0.02, 0.03, (UNIT_W / 2 + 0.005, -1.0 + i * 0.11, zc + row), gun, bevel=0.005, plane='X')
    kit.text(f'NODE 0{n + 1}', 0.1, 0.006, (UNIT_W / 2 + 0.006, 0.72, zc), gun, plane='X')
    if dock:
        top = z0 + UNIT_H
        kit.rounded_plate(4.3, 2.1, 0.04, 0.12, (0, 0, top + 0.02), gun, bevel=0.012)
        kit.rounded_plate(4.2, 2.0, 0.03, 0.1, (0, 0, top + 0.045), glow, bevel=0.008)
        kit.rounded_plate(4.1, 1.9, 0.04, 0.08, (0, 0, top + 0.05), pad, bevel=0.01)
        for sx in (-1, 1):
            for sy in (-1, 1):
                kit.cylinder(0.11, 0.03, (sx * 1.89, sy * 0.7, top + 0.085), gun, bevel=0.008)
                kit.cylinder(0.055, 0.09, (sx * 1.89, sy * 0.7, top + 0.12), chrome, bevel=0.012)
    return z0 + UNIT_H


def container(zb):
    zc = zb + BOX_H / 2
    kit.rounded_box((BOX_L - 0.08, BOX_W - 0.1, BOX_H - 0.1), (0, 0, zc), paint, radius=0.02)
    for i in range(-9, 10):
        x = i * 0.19
        for sy in (-1, 1):
            kit.rounded_box((0.1, 0.05, BOX_H - 0.34), (x, sy * (BOX_W / 2 - 0.03), zc), paint, radius=0.014)
        kit.rounded_box((0.1, BOX_W - 0.3, 0.03), (x, 0, zb + BOX_H - 0.04), paint, radius=0.01)
    for sx in (-1, 1):
        for sy in (-1, 1):
            kit.rounded_box((0.18, 0.16, BOX_H), (sx * 1.91, sy * 0.72, zc), paint_dark, radius=0.02)
    for dz in (-1, 1):
        z = zc + dz * (BOX_H / 2 - 0.075)
        for sy in (-1, 1):
            kit.rounded_box((BOX_L - 0.36, 0.14, 0.15), (0, sy * 0.74, z), paint_dark, radius=0.02)
        for sx in (-1, 1):
            kit.rounded_box((0.14, BOX_W - 0.32, 0.15), (sx * 1.93, 0, z), paint_dark, radius=0.02)
        for sx in (-1, 1):
            for sy in (-1, 1):
                zz = zc + dz * (BOX_H / 2 - 0.095)
                kit.rounded_box((0.23, 0.21, 0.19), (sx * 1.89, sy * 0.7, zz), paint_dark, radius=0.02)
                if sy < 0:
                    kit.rounded_plate(0.1, 0.06, 0.01, 0.03, (sx * 1.89, -0.81, zz), ink, bevel=0.002, plane='Y')
                if sx > 0:
                    kit.rounded_plate(0.1, 0.06, 0.01, 0.03, (2.01, sy * 0.7, zz), ink, bevel=0.002, plane='X')
                if dz > 0:
                    kit.rounded_plate(0.1, 0.06, 0.01, 0.03, (sx * 1.89, sy * 0.7, zz + 0.096), ink, bevel=0.002)
    for sy in (-1, 1):
        y = sy * 0.36
        kit.rounded_box((0.05, 0.66, BOX_H - 0.34), (1.985, y, zc), paint, radius=0.012)
        for dz in (-0.5, -0.25, 0.0, 0.25, 0.5):
            kit.rounded_box((0.03, 0.6, 0.11), (2.02, y, zc + dz), paint, radius=0.01)
        for q in (-0.17, 0.17):
            kit.cylinder(0.022, BOX_H - 0.22, (2.07, y + q, zc), chrome, bevel=0.006)
            for dz in (-0.66, 0.66):
                kit.rounded_box((0.06, 0.08, 0.07), (2.05, y + q, zc + dz), paint_dark, radius=0.012)
            kit.rounded_box((0.04, 0.05, 0.24), (2.09, y + q + 0.05, zc - 0.18), chrome, radius=0.01)
    kit.text(a.label.replace(' ', '\n', 1), 0.068, 0.006, (2.04, -0.36, zc + 0.4), white, plane='X')
    if a.logo:
        kit.svg_logo(a.logo, 0.95, 0.02, (-0.35, -BOX_W / 2 - 0.02, zc + 0.05), white, plane='Y')
    kit.text(a.label, 0.07, 0.006, (-1.35, -BOX_W / 2 - 0.012, zc - 0.62), white, plane='Y')


with kit.group() as base:
    for sx in (-1, 1):
        for sy in (-1, 1):
            kit.cylinder(0.13, 0.06, (sx * 2.0, sy * 1.0, 0.03), rubber, bevel=0.015)
    top = server_unit(0.06, 0, dock=False)
    top = server_unit(top + 0.015, 1, dock=True)
    kit.shadow_catcher(0.0)
with kit.group() as subject:
    container(top + 0.165)

kit.render_settings(size=a.size, samples=a.samples)
kit.studio(azimuth=45, target=(0, 0, 1.4), distance=14)
kit.fit(kit.iso_camera(), base + subject, margin=0.04)
kit.render_layers([('base', base), ('subject', subject)], prefix=a.prefix)

for o in base + subject:
    o.hide_render = not o.is_shadow_catcher
with kit.group() as tile:
    kit.rounded_plate(1.2, 1.2, 0.12, 0.3, (0, 0, 0.06), white, bevel=0.03)
    kit.rounded_plate(1.02, 1.02, 0.16, 0.24, (0, 0, 0.2), gloss, bevel=0.05)
    if a.logo:
        kit.svg_logo(a.logo, 0.6, 0.03, (0, 0, 0.29), white, plane='Z')
    else:
        kit.text(a.label[:1], 0.5, 0.03, (0, 0, 0.29), white, plane='Z')
kit.fit(kit.iso_camera(), tile, margin=0.1)
kit.render(a.prefix + 'tile', scale=0.5)
