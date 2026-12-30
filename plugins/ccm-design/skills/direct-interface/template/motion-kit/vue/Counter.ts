import { defineComponent, h, onBeforeUnmount, onMounted, ref, watch } from 'vue';
import type { PropType } from 'vue';
import { counter } from '../core/index.js';
import type { CounterController, DurationToken, EasingToken } from '../core/index.js';

/** Renders the final value on the server and without JS; counts to it once in view, and to every new `to` after. */
export const Counter = defineComponent({
  name: 'MotionCounter',
  props: {
    to: { type: Number, required: true },
    from: { type: Number, default: 0 },
    locale: { type: [String, Array] as PropType<string | string[]>, default: undefined },
    format: { type: Object as PropType<Intl.NumberFormatOptions>, default: undefined },
    duration: { type: [String, Number] as PropType<DurationToken | number>, default: undefined },
    easing: { type: String as PropType<EasingToken | string>, default: undefined },
    startOnView: { type: Boolean, default: true },
    tag: { type: String, default: 'span' },
  },
  setup(props) {
    const el = ref<HTMLElement | null>(null);
    let controller: CounterController | null = null;
    const initial = new Intl.NumberFormat(props.locale, props.format).format(props.to);
    onMounted(() => {
      if (!el.value) return;
      const { tag: _tag, ...options } = props;
      controller = counter(el.value, options);
    });
    watch(
      () => props.to,
      (to) => controller?.set(to),
    );
    onBeforeUnmount(() => controller?.());
    return () => h(props.tag, { ref: el }, initial);
  },
});
