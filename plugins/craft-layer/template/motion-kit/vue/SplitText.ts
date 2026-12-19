import { defineComponent, h, nextTick, onBeforeUnmount, onMounted, ref, watch } from 'vue';
import type { PropType } from 'vue';
import { splitText } from '../core/index.js';
import type { SplitTextOptions } from '../core/index.js';

export const SplitText = defineComponent({
  name: 'MotionSplitText',
  props: {
    text: { type: String, required: true },
    /** the element to render, default 'h2'; a heading keeps the text as its aria-label */
    as: { type: String, default: 'h2' },
    options: { type: Object as PropType<SplitTextOptions>, default: () => ({}) },
  },
  setup(props) {
    const el = ref<HTMLElement | null>(null);
    let stop: (() => void) | null = null;
    const start = () => {
      stop?.();
      stop = el.value ? splitText(el.value, props.options) : null;
    };
    onMounted(start);
    watch(
      [() => props.text, () => JSON.stringify(props.options)],
      async () => {
        stop?.();
        stop = null;
        await nextTick();
        start();
      },
    );
    onBeforeUnmount(() => stop?.());
    return () => h(props.as, { ref: el, key: props.text }, props.text);
  },
});
