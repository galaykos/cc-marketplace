## The kinetic-type decision — does the motion earn its cost?

Animate type only on the ONE focal element of a surface: the hero headline, a
single accent word, or one rotating slot. Never body copy, never two competing
type animations on one screen.

Kinetic type has to serve reading, not fight it. It earns its cost when it:

- sequences the eye INTO the headline (a reveal that lands word by word), or
- adds emphasis a static weight cannot (an axis shift on the accent word), or
- carries real alternative meaning (a rotating slot cycling true synonyms).

It costs: split-text multiplies DOM nodes and can break screen readers; a
variable font adds font payload; `font-variation-settings` triggers layout, not
just the compositor. If the words read identically when frozen, do not animate
them — spend the budget on a motion tier (`motion-tiers`) that moves layout.
