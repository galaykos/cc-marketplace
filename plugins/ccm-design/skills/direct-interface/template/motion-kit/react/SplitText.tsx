import { useEffect, useRef } from 'react';
import type { ElementType, HTMLAttributes } from 'react';
import { splitText } from '../core/index.js';
import type { SplitTextOptions } from '../core/index.js';

export interface SplitTextProps extends SplitTextOptions, Omit<HTMLAttributes<HTMLElement>, 'children'> {
  /** the element to render, default 'h2'; a heading keeps the text as its aria-label */
  as?: ElementType;
  children: string;
}

export function SplitText({ as: Tag = 'h2', children, by, trigger, step, max, from, distance, scale, duration, easing, delay, reduced, once, threshold, rootMargin, ...rest }: SplitTextProps) {
  const ref = useRef<HTMLElement>(null);
  const options: SplitTextOptions = { by, trigger, step, max, from, distance, scale, duration, easing, delay, reduced, once, threshold, rootMargin };
  const key = JSON.stringify(options);
  useEffect(() => {
    if (!ref.current) return;
    return splitText(ref.current, options);
    // eslint-disable-next-line react-hooks/exhaustive-deps -- key stands for options by value; a new text is a new element (key below)
  }, [key, children]);
  return (
    <Tag key={children} ref={ref} {...rest}>
      {children}
    </Tag>
  );
}
