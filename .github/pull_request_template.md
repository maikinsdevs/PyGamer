## Release PR checklist (only if this changes `release/manifest.json`)

- [ ] Version bumped; tag `vX.Y.Z` does not exist yet
- [ ] Draft release `vX.Y.Z` exists with exactly the setup `.exe` + portable `.exe`/`.zip`
- [ ] Both files were built from the commit/branch being released
- [ ] SHA-256 values in the manifest are lowercase and match the files
- [ ] Release notes in the draft include the "if flagged" section
- [ ] (After signing is set up) both exes are signed *before* hashing
