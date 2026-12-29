import { scrollProgress } from '../core/index.js';
import type { ScrollProgressOptions } from '../core/index.js';
import { motionDirective } from './directive';

export const vScrollProgress = motionDirective<ScrollProgressOptions>(scrollProgress);
