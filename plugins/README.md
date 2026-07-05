# Plugin packaging

`claude-gsd-productivity-plugin/` is a thin plugin shell. To avoid duplicate
maintenance, its content is ASSEMBLED from the canonical kit dirs rather than stored
twice:

```bash
cd plugins/claude-gsd-productivity-plugin
cp -r ../../skills ./skills
cp -r ../../agents ./agents          # remove README.md from the copy
rm -f agents/README.md
# hooks are intentionally NOT bundled — they stay opt-in via settings
claude --plugin-dir "$(pwd)"         # test locally
```

Use the plugin form when you want one-command distribution to teammates; use
`bootstrap/install.sh` (standalone ~/.claude files) while iterating — that's the
default on the author's machine. Skills gain a namespace as a plugin
(`/claude-gsd-productivity:gsd-lite`), so pick ONE install method — never both, or
you'll get duplicate skills.
