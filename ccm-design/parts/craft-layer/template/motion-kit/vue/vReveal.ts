import { reveal } from '../core/index.js';
import type { RevealOptions } from '../core/index.js';
import { motionDirective } from './directive';

export const vReveal = motionDirective<RevealOptions>(reveal);
