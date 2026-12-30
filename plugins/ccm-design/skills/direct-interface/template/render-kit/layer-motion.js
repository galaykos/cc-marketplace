// layer-motion.js — parallax(stage) writes --rk-x and --rk-y (-1 to 1) on a .rk-stage from the pointer over its section, so layer-motion.css shifts each layer by its depth; writes nothing on touch, under reduced motion (the OS, or the motion kit's <html data-motion="reduce">, whose "full" overrides the OS) or while <html> has .paused; returns its cleanup.
// Misses: keyboard and scroll input (the parallax is decoration with no non-pointer twin), and stages added after the call.
// Why, limits, history: rationale/derivations/plugin-craft-layer.md § plugins/craft-layer/template/render-kit/layer-motion.js
let fine
let osReduce

const tracking = () => {
  const root = document.documentElement
  const site = root.dataset.motion
  if (site === 'reduce' || root.classList.contains('paused')) return false
  fine ??= matchMedia('(pointer: fine)')
  osReduce ??= matchMedia('(prefers-reduced-motion: reduce)')
  return fine.matches && (site === 'full' || !osReduce.matches)
}

export function parallax(stage, area = stage.closest('section') ?? stage) {
  let frame = 0
  let x = 0
  let y = 0
  const write = () => {
    frame = 0
    stage.style.setProperty('--rk-x', x.toFixed(3))
    stage.style.setProperty('--rk-y', y.toFixed(3))
  }
  const move = (event) => {
    if (!tracking()) return
    const box = stage.getBoundingClientRect()
    x = Math.max(-1, Math.min(1, ((event.clientX - box.left) / box.width - 0.5) * 2))
    y = Math.max(-1, Math.min(1, ((event.clientY - box.top) / box.height - 0.5) * 2))
    frame ||= requestAnimationFrame(write)
  }
  const leave = () => {
    x = 0
    y = 0
    frame ||= requestAnimationFrame(write)
  }
  area.addEventListener('pointermove', move, { passive: true })
  area.addEventListener('pointerleave', leave)
  return () => {
    area.removeEventListener('pointermove', move)
    area.removeEventListener('pointerleave', leave)
    cancelAnimationFrame(frame)
    stage.style.removeProperty('--rk-x')
    stage.style.removeProperty('--rk-y')
  }
}
