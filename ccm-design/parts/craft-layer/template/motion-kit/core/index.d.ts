export type Cleanup = () => void;

export type DurationToken = 'instant' | 'fast' | 'base' | 'slow' | 'deliberate';
export type EasingToken = 'standard' | 'emphasized-in' | 'emphasized-out' | 'linear';
export type SpringToken = 'gentle' | 'snappy' | 'bouncy';
export interface SpringConfig {
  stiffness: number;
  damping: number;
  mass: number;
}
export type SpringInput = SpringToken | Partial<SpringConfig>;
export interface MotionTokens {
  /** milliseconds */
  durations: Record<DurationToken, number>;
  easings: Record<EasingToken, string>;
  springs: Record<SpringToken, SpringConfig>;
  /** milliseconds between staggered items */
  stagger: number;
}

export declare const durations: Readonly<Record<DurationToken, number>>;
export declare const easings: Readonly<Record<EasingToken, string>>;
export declare const springs: Readonly<Record<SpringToken, Readonly<SpringConfig>>>;
export declare const staggerStep: number;
export declare function parseTime(value: string | null | undefined): number | null;
/** Reads --motion-duration-*, --motion-ease-*, --motion-spring-*, --motion-stagger (and --duration-*, --ease-in/out), falling back per token. */
export declare function readTokens(style?: { getPropertyValue(name: string): string }): MotionTokens;
export declare function tokens(): MotionTokens;
export declare function refreshTokens(): void;
export declare function duration(value: DurationToken | number | string | undefined, fallback?: DurationToken): number;
export declare function seconds(value: DurationToken | number): number;
export declare function easing(value: EasingToken | string | undefined, fallback?: EasingToken): string;
export declare function bezier(value: EasingToken | string): [number, number, number, number] | null;
export declare function springConfig(value: SpringInput | undefined): SpringConfig;
export declare function tokensCss(t?: MotionTokens): string;

export type EasingFunction = (t: number) => number;
export declare function cubicBezier(x1: number, y1: number, x2: number, y2: number): EasingFunction;
export declare function toEasingFunction(css: string): EasingFunction;

export type MotionPreference = 'reduce' | 'no-preference' | null;
export interface MotionContext {
  reduced: boolean;
  finePointer: boolean;
}
/** Overrides the OS reduced-motion setting for every kit primitive, live; null returns to the OS setting. */
export declare function setMotionPreference(preference: MotionPreference): void;
export declare function getMotionPreference(): MotionPreference;
export declare function prefersReducedMotion(): boolean;
export declare function hasFinePointer(): boolean;
export declare function onMotionChange(fn: (ctx: MotionContext) => void): Cleanup;
/** Runs setup now and re-runs it, after its teardown, whenever reduced motion (or, with usesPointer, the pointer type) flips. */
export declare function adaptive(setup: (ctx: MotionContext) => Cleanup | void, usesPointer?: boolean): Cleanup;

export interface SpringRange {
  from?: number;
  to?: number;
  /** units per second */
  velocity?: number;
  /** settled within this distance of the target, and slower than ten times it per second */
  precision?: number;
}
export interface SpringState {
  value: number;
  velocity: number;
  done: boolean;
}
export declare function solveSpring(config: SpringConfig & SpringRange): (seconds: number) => SpringState;
/** Milliseconds until the spring settles. */
export declare function settleTime(spring: SpringInput): number;
/** The spring as a CSS linear() easing plus the duration it needs. */
export declare function springEasing(spring: SpringInput): { easing: string; duration: number };
export interface Spring {
  readonly target: number;
  readonly value: number;
  sample(now: number): SpringState;
  retarget(to: number, now: number): void;
  jump(value: number): void;
}
export declare function createSpring(spring?: SpringInput, options?: { from?: number; precision?: number }): Spring;
export interface SpringController extends Cleanup {
  set(to: number): void;
  jump(value: number): void;
  readonly value: number;
}
export declare function animateSpring(
  onUpdate: (value: number, state: SpringState) => void,
  options?: { from?: number; to?: number; spring?: SpringInput; precision?: number; onRest?: (value: number) => void },
): SpringController;

export interface PointerEffect {
  read(pointer: { x: number; y: number }): void;
  /** true while it still needs frames */
  write(now: number): boolean;
}
export declare function addPointerEffect(effect: PointerEffect): Cleanup;

export interface EntranceOptions {
  /** default 'below'; start and end follow the text direction */
  from?: 'below' | 'above' | 'start' | 'end' | 'none';
  /** px, default 24 */
  distance?: number;
  scale?: number;
  duration?: DurationToken | number;
  easing?: EasingToken | string;
  delay?: number;
  /** under reduced motion: appear at once (default) or fade without moving */
  reduced?: 'instant' | 'fade';
}
export interface ViewOptions {
  /** default true; false hides again on leaving and replays on return */
  once?: boolean;
  threshold?: number;
  rootMargin?: string;
}
export type RevealOptions = EntranceOptions & ViewOptions;
export declare function reveal(el: HTMLElement, options?: RevealOptions): Cleanup;

export interface StaggerOptions extends RevealOptions {
  /** default: the container's children */
  selector?: string;
  /** ms between items, default the stagger token */
  step?: number;
  /** cap on the step count, default 12 */
  max?: number;
  order?: 'start' | 'end' | 'center';
}
export declare function stagger(container: HTMLElement, options?: StaggerOptions): Cleanup;

export interface CounterOptions {
  /** read from the element's text when absent */
  to?: number;
  from?: number;
  locale?: string | string[];
  format?: Intl.NumberFormatOptions;
  duration?: DurationToken | number;
  easing?: EasingToken | string;
  /** default true: counts when scrolled into view, a number already on screen at the start keeps its value; false counts at once */
  startOnView?: boolean;
}
export interface CounterController extends Cleanup {
  /** counts to a new value; the live region announces it once it lands */
  set(value: number): void;
  readonly value: number;
}
export declare function counter(el: HTMLElement, options?: CounterOptions): CounterController;

export interface MarqueeOptions {
  /** px per second, default 48 */
  speed?: number;
  /** default 'start' (leftward in LTR) */
  direction?: 'start' | 'end';
  pauseOnHover?: boolean;
  /** a visible pause button, wired with aria-pressed */
  control?: HTMLButtonElement | null;
}
export interface MarqueeController extends Cleanup {
  pause(): void;
  play(): void;
  readonly paused: boolean;
}
export declare function marquee(el: HTMLElement, options?: MarqueeOptions): MarqueeController;

export interface MagneticOptions {
  /** px around the element, default 72 */
  radius?: number;
  /** default 0.3 */
  strength?: number;
  spring?: SpringInput;
  /** an inner element that leads the pull */
  label?: string | HTMLElement;
}
export declare function magnetic(el: HTMLElement, options?: MagneticOptions): Cleanup;

export interface TiltOptions {
  /** degrees, default 8 */
  max?: number;
  /** px on the parent, default 900 */
  perspective?: number;
  scale?: number;
  glare?: boolean;
  glareOpacity?: number;
  spring?: SpringInput;
}
export declare function tilt(el: HTMLElement, options?: TiltOptions): Cleanup;

export interface SplitTextOptions extends RevealOptions {
  by?: 'word' | 'char';
  /** 'manual' splits and leaves the pieces ([data-mk-piece]) for your own animation */
  trigger?: 'view' | 'manual';
  step?: number;
  max?: number;
}
export declare function splitText(el: HTMLElement, options?: SplitTextOptions): Cleanup;

export interface SharedElement {
  name: string;
  from?: Element | null;
  to?: () => Element | null;
}
export interface TransitionOptions {
  shared?: SharedElement[];
  types?: string[];
}
export interface TransitionHandle {
  updateCallbackDone: Promise<void>;
  ready: Promise<void>;
  finished: Promise<void>;
  skipTransition(): void;
}
export declare function supportsViewTransitions(): boolean;
export declare function viewTransitionName(...parts: (string | number)[]): string;
export declare function nameElement(el: Element & ElementCSSInlineStyle, name: string): Cleanup;
export declare function startTransition(update: () => unknown, options?: TransitionOptions): TransitionHandle;
export declare function navigate(to: string | (() => unknown), options?: TransitionOptions): TransitionHandle | void;

export interface ScrollProgressOptions {
  keyframes?: Keyframe[];
  timeline?: 'scroll' | 'view';
  source?: Element | null;
  axis?: 'block' | 'inline';
  range?: [string, string];
  onProgress?: (progress: number) => void;
  /** 'final' (default) drops the effect under reduced motion; 'keep' keeps an indicator the user's scroll drives */
  reduced?: 'final' | 'keep';
}
export declare function scrollProgress(el: HTMLElement, options?: ScrollProgressOptions): Cleanup;
