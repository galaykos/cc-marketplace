# Changelog: ccm-updater

## [1.0.0] - 2026-12-29

- Updates the local-scope plugins of the project you open: the first release edited directly in this folder. Until 0.1.2185 it was built from the older, smaller plugins;
  those are listed in ARCHIVE.md at the root of the repository, with the commit that restores them.
- An old plugin that is still listed but was renamed or removed by its marketplace is skipped, with its new name. It used to be
  reported as failed at every run. A plugin that is really missing is still reported as failed.
