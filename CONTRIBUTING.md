# Contributing to Swiss Knife

Thanks for wanting to improve Swiss Knife! The project is fully open: **fork it, change it, build your own IPA, and share your improvements back through a Pull Request.**

## Quick start

1. **Fork** the repository (button in the top-right corner).
2. Clone your fork:

   ```bash
   git clone https://github.com/<your-username>/swiss-knife.git
   cd swiss-knife
   ```

3. Create a branch with a clear name:

   ```bash
   git checkout -b feature/my-new-feature
   ```

4. Make your changes, build and test them locally.
5. Commit, push to your fork and open a **Pull Request** against `main`.

## Building your own IPA

Requirements: macOS with Xcode, command line tools installed.

```bash
chmod +x build_swissknife_ipa.sh
./build_swissknife_ipa.sh
```

The unsigned IPA is produced at `SwissKnife.ipa`. You can also use the **Build IPA** GitHub Actions workflow: every push and pull request builds an unsigned IPA artifact automatically.

## What we welcome

- Bug fixes and stability improvements
- New localization strings (84 locales are supported)
- UI/UX polish that matches the existing design language
- New customization features and engine improvements
- Documentation, screenshots and guides
- Safety improvements (warnings, validation, rollback)

## Pull request checklist

- [ ] The project builds without new errors (`./build_swissknife_ipa.sh`)
- [ ] Changes are scoped to one feature/fix
- [ ] Existing behavior is preserved unless the PR explicitly changes it
- [ ] No unrelated formatting-only changes
- [ ] New user-facing strings are added to `Swiss Knife/Resources/Localizable.xcstrings`
- [ ] Risky operations have a confirmation/warning and a rollback path
- [ ] The PR description explains **what**, **why** and **how to test**

## Code style

- Follow the structure, naming and patterns of the surrounding code.
- Keep SwiftUI views small and composable.
- Prefer existing helpers/design components (`ActionRowLabel`, `RunningProgressBar`, `CatalogPrimaryButton`, etc.).
- Do not commit build artifacts (`SwissKnife.ipa`, `build/`, `DerivedData/`).

## Safety first

Swiss Knife touches system files. Test destructive operations on a spare device or simulator where possible. Never include private credentials, pairing files, UDIDs or personal data in a PR.

## Issues and ideas

Use GitHub Issues for bugs and feature requests. For open-ended questions and showcases, use GitHub Discussions.

By contributing you agree that your changes are released under the project's **AGPL-3.0** license.
