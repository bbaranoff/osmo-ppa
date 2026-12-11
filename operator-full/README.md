# operator-full (pinned)

Since 2026-12-11 the metapackages operator-dsp, operator-grgsm, operator-full and the
`operator-full` command live in their own repository:
[github.com/bbaranoff/operator-full](https://github.com/bbaranoff/operator-full)
(the migration table: its `MIGRATION.md`). This folder pins the commit the PPA builds (`SOURCES`);
`assemble.sh` takes it there and runs its own `assemble.sh`.
