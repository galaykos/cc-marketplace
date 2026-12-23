import { magnetic } from '../core/index.js';
import type { MagneticOptions } from '../core/index.js';
import { motionDirective } from './directive';

export const vMagnetic = motionDirective<MagneticOptions>(magnetic);
