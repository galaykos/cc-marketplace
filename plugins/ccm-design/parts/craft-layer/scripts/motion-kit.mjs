#!/usr/bin/env node
// motion-kit.mjs list | add <primitive...> --dest <dir> [--adapter react|vue] [--dry-run] [--force | --skip-conflicts] [--json] — lists the motion kit, or copies the chosen primitives with every core module they import, their adapter files, and barrels and types trimmed to what the project has.
// Misses: stack and folder detection, and type stripping for a JS project (the /ccm-design:motion-kit command does those); a file the project changed is reported, never overwritten without --force.
// Why, limits, history: rationale/derivations/plugin-craft-layer.md § plugins/craft-layer/scripts/motion-kit.mjs
import { existsSync, mkdirSync, readFileSync, writeFileSync } from 'node:fs';
import { dirname, join, posix, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const KIT = join(dirname(fileURLToPath(import.meta.url)), '..', 'template', 'motion-kit');
const { primitives } = JSON.parse(readFileSync(join(KIT, 'manifest.json'), 'utf8'));
const NAMES = Object.keys(primitives);

const argv = process.argv.slice(2);
const flag = (name) => argv.includes(name);
const option = (name) => {
  const i = argv.indexOf(name);
  return i >= 0 ? argv[i + 1] : undefined;
};
const valued = new Set(['--dest', '--adapter']);
const positional = argv.filter((a, i) => !a.startsWith('--') && !valued.has(argv[i - 1]));
const [command, ...names] = positional;
const json = flag('--json');

function fail(code, message) {
  process.stderr.write('motion-kit: ' + message + '\n');
  process.exit(code);
}

if (command === 'list' || !command) {
  if (json) process.stdout.write(JSON.stringify(primitives, null, 2) + '\n');
  else for (const n of NAMES) process.stdout.write(n.padEnd(16) + primitives[n].summary + '\n');
  process.exit(0);
}
if (command !== 'add') fail(2, 'unknown command ' + command + ' (list | add)');

const unknown = names.filter((n) => !NAMES.includes(n));
if (!names.length || unknown.length) fail(2, (unknown.length ? 'unknown primitive: ' + unknown.join(', ') : 'name at least one primitive') + ' (known: ' + NAMES.join(', ') + ')');
const destArg = option('--dest');
if (!destArg) fail(2, '--dest <dir> is required');
const adapter = option('--adapter');
if (adapter && adapter !== 'react' && adapter !== 'vue') fail(2, '--adapter is react or vue');
const dest = resolve(destArg);

const read = (p) => readFileSync(p, 'utf8');
const specifiers = (text) => [...text.matchAll(/(?:import|export)\s[^'"]*?from\s+['"](\.{1,2}\/[^'"]+)['"]/g)].map((m) => m[1]);

// Kit-relative paths a file pulls in; the core barrel is generated, so an import of it adds nothing.
function closure(start) {
  const out = new Set();
  const queue = [...start];
  while (queue.length) {
    const rel = queue.shift();
    if (out.has(rel)) continue;
    out.add(rel);
    for (const spec of specifiers(read(join(KIT, rel)))) {
      const target = posix.normalize(posix.join(posix.dirname(rel), spec));
      if (target === 'core/index.js') continue;
      const hit = [target, target + '.ts', target + '.tsx'].find((c) => existsSync(join(KIT, c)));
      if (hit) queue.push(hit);
    }
  }
  return [...out];
}

const core = closure(names.map((n) => 'core/' + n + '.js'));
const adapted = adapter ? closure(names.flatMap((n) => primitives[n][adapter].map((f) => adapter + '/' + f))) : [];
const stripped = (rel) => rel.replace(/\.tsx$/, '.jsx').replace(/\.ts$/, '.js');

const plan = [];
for (const rel of [...core, ...adapted]) {
  const target = join(dest, rel);
  const source = read(join(KIT, rel));
  let action;
  if (existsSync(target)) action = read(target) === source ? 'same' : flag('--force') ? 'overwrite' : flag('--skip-conflicts') ? 'kept' : 'conflict';
  else if (rel !== stripped(rel) && existsSync(join(dest, stripped(rel)))) action = 'kept-js';
  else action = 'write';
  plan.push({ path: rel, action, content: source });
}

const present = (rel) => plan.some((p) => p.path === rel && p.action !== 'conflict') || existsSync(join(dest, rel));
// A project block that declares a name the kit also writes would declare it twice: a conflict, or under a flag one of the two goes.
function barrel(templateRel, targetRel, keep, sep = '\n', declares = () => []) {
  const split = (text) => text.split(sep).map((b) => b.replace(/^\n+|\n+$/g, '')).filter(Boolean);
  const blocks = split(read(join(KIT, templateRel)));
  let kept = blocks.filter(keep);
  const target = join(dest, targetRel);
  let own = existsSync(target) ? split(read(target)).filter((b) => !blocks.includes(b)) : [];
  const kitNames = new Set(kept.flatMap(declares));
  const clashes = own.filter((b) => declares(b).some((n) => kitNames.has(n)));
  const mine = (b) => {
    const m = clashes.filter((c) => declares(c).some((n) => declares(b).includes(n)));
    return m.length ? m : [b];
  };
  if (flag('--skip-conflicts') && !flag('--force')) kept = [...new Set(kept.flatMap(mine))];
  own = own.filter((b) => !clashes.includes(b));
  const content = [...kept, ...own].join(sep) + '\n';
  const action = clashes.length && !flag('--force') && !flag('--skip-conflicts') ? 'conflict' : !existsSync(target) ? 'write' : read(target) === content ? 'same' : 'update';
  plan.push({ path: targetRel, action, content, barrel: kept.length + (sep === '\n' ? ' lines' : ' blocks') });
}
const exportsFrom = (has) => (l) => {
  const spec = /from\s+['"](\.\/[^'"]+)['"]/.exec(l)?.[1];
  return spec ? has(spec.slice(2)) : true;
};
const coreHas = (f) => present('core/' + f);
barrel('core/index.js', 'core/index.js', exportsFrom(coreHas));
const moduleOf = new Map();
for (const l of read(join(KIT, 'core', 'index.js')).split('\n')) {
  const m = /export\s*\{([^}]*)\}\s*from\s*['"]\.\/([^'"]+)['"]/.exec(l);
  for (const name of m ? m[1].split(',') : []) moduleOf.set(name.trim(), m[2]);
}
barrel('core/index.d.ts', 'core/index.d.ts', (block) => {
  const values = [...block.matchAll(/^export declare (?:function|const) (\w+)/gm)].map((m) => moduleOf.get(m[1]));
  return !values.length || values.some((f) => f && coreHas(f));
}, '\n\n', (block) => [...block.matchAll(/^export (?:declare )?(?:function|const|let|class|enum|type|interface) (\w+)/gm)].map((m) => m[1]));
if (adapter) {
  const jsBarrel = !existsSync(join(dest, adapter, 'index.ts')) && existsSync(join(dest, adapter, 'index.js'));
  const has = (stem) => ['.ts', '.tsx', '.js', '.jsx'].some((ext) => present(adapter + '/' + stem + ext));
  barrel(adapter + '/index.ts', adapter + (jsBarrel ? '/index.js' : '/index.ts'), exportsFrom(has));
}

const conflicts = plan.filter((p) => p.action === 'conflict').map((p) => p.path);
const dry = flag('--dry-run') || conflicts.length > 0;
if (!dry) {
  for (const p of plan) {
    if (p.action === 'same' || p.action === 'kept-js' || p.action === 'kept') continue;
    mkdirSync(dirname(join(dest, p.path)), { recursive: true });
    writeFileSync(join(dest, p.path), p.content);
  }
}

const tally = (a) => plan.filter((p) => p.action === a).length;
if (json) {
  process.stdout.write(JSON.stringify({ dest, adapter: adapter ?? null, primitives: names, written: !dry, files: plan.map(({ path, action }) => ({ path, action })), conflicts }, null, 2) + '\n');
} else {
  const out = ['motion-kit: ' + (dry ? 'plan for ' : 'added ') + names.join(', ') + ' → ' + dest + (adapter ? ' (' + adapter + ')' : '')];
  for (const p of plan) out.push('  ' + p.action.padEnd(10) + p.path + (p.barrel !== undefined ? '  (barrel: ' + p.barrel + ')' : ''));
  out.push(tally('write') + ' new, ' + (tally('update') + tally('overwrite')) + ' updated, ' + tally('same') + ' unchanged, ' + tally('kept') + ' kept as the project changed them, ' + conflicts.length + ' conflicts' + (dry ? ' — nothing written' : ''));
  if (conflicts.length) out.push('A conflict is a kit file the project changed; show the difference and ask which copy stays, then re-run with --skip-conflicts to keep the project copy and write the rest, or --force to replace it.');
  process.stdout.write(out.join('\n') + '\n');
}
process.exit(conflicts.length ? 3 : 0);
