import { defineComponent, h, onBeforeUnmount, onMounted, ref } from 'vue';
import type { PropType } from 'vue';
import { marquee } from '../core/index.js';

/** Give it a new key when the items change: the copies are made once. */
export const Marquee = defineComponent({
  name: 'MotionMarquee',
  props: {
    speed: { type: Number, default: undefined },
    direction: { type: String as PropType<'start' | 'end'>, default: undefined },
    pauseOnHover: { type: Boolean, default: true },
    /** the visible pause button's text; null renders none (then stop it within five seconds yourself) */
    pauseLabel: { type: String as PropType<string | null>, default: 'Pause motion' },
    controlClass: { type: String, default: undefined },
  },
  setup(props, { slots, attrs }) {
    const viewport = ref<HTMLElement | null>(null);
    const button = ref<HTMLButtonElement | null>(null);
    let stop: (() => void) | null = null;
    onMounted(() => {
      if (!viewport.value) return;
      stop = marquee(viewport.value, {
        speed: props.speed,
        direction: props.direction,
        pauseOnHover: props.pauseOnHover,
        control: button.value,
      });
    });
    onBeforeUnmount(() => stop?.());
    return () =>
      h('div', { 'data-mk-marquee': '' }, [
        h('div', { ...attrs, ref: viewport }, [h('div', { style: { display: 'flex', gap: 'inherit' } }, slots.default?.())]),
        props.pauseLabel === null ? null : h('button', { ref: button, type: 'button', class: props.controlClass }, props.pauseLabel),
      ]);
  },
  inheritAttrs: false,
});
