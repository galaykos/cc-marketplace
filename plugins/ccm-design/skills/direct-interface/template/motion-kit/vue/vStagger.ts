import { stagger } from '../core/index.js';
import type { StaggerOptions } from '../core/index.js';
import { motionDirective } from './directive';

export const vStagger = motionDirective<StaggerOptions>(stagger);
