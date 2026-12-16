---
name: integrate-components
description: "Choose, integrate or migrate UI components from MUI, PrimeReact, Astryx, ReUI, Aceternity or another React or Vue library."
---

Identify the library, major version, installed imports and whether components are project-owned
copies, headless primitives or vendor packages. Consult that release's documentation and type
declarations before proposing props. Keep the project's existing theme channel and accessibility
primitives.

- For MUI check the X package and license separately. For PrimeReact identify the v10 or v11 API
  before changing imports, styles or composition. Verify virtualization and selection behavior with
  real row counts.
- For Astryx inspect provider and package exports before installing anything. For ReUI and
  Aceternity review registry source, dependencies and file collisions first. Preserve local
  modifications and avoid duplicate primitive stacks.
- Map semantic tokens through the actual provider or variables consumed at runtime. Test portal
  theme inheritance, keyboard dismissal and focus return. Check reduced motion, RTL and loading
  states where relevant. On migration compare one representative screen before bulk edits.
