# Homesick stash backup

`homesick-stashes.bundle` preserves the original three Git stash commits and their parent history. It is an incremental bundle: its prerequisites are ancestors of the `backup/seb-local-20261218` and `backup/seb-fix-flighting-20261218` branches in `simengangstad/homesick`.

Bundle SHA-256: AD295C21E98C441D7713B37425407390A074346B5460C73124F4B02670E16EFB

- `refs/backup/codex-homesick-stash-0`: e1a60c128e54d0b875a7cc413b1928feb95341f9, original stash@{0}, add-animated-crew-member auto-stash.
- `refs/backup/codex-homesick-stash-1`: d49f0092e3c880218b6b9d20cad2264514c7932c, original stash@{1}, tasks WIP.
- `refs/backup/codex-homesick-stash-2`: 2ccdae929703a93f2785e8f2daf8f5f19c309802, original stash@{2}, tasks WIP.

To restore, clone `simengangstad/homesick` into a separate repository and ensure its `backup/seb-local-20261218` branch is fetched. Download this branch and its bundle using Git LFS, then in the separate clone:

```
git bundle verify /path/to/homesick-stashes.bundle
git fetch /path/to/homesick-stashes.bundle 'refs/backup/*:refs/backup/*'
git switch -c recover-stash-1 d49f0092e3c880218b6b9d20cad2264514c7932c^1
git stash apply --index refs/backup/codex-homesick-stash-1
```

Use the corresponding commit and ref to restore stash 0 or 2. `--index` restores staged state as well as working-tree changes. The bundle stores Git objects, not Git LFS payloads; the repository's LFS objects are stored on GitHub.
