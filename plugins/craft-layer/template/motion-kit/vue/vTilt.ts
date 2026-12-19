import { tilt } from '../core/index.js';
import type { TiltOptions } from '../core/index.js';
import { motionDirective } from './directive';

export const vTilt = motionDirective<TiltOptions>(tilt);
