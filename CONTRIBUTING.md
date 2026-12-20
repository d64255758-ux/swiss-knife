# Contributing to Swiss Knife

Thanks for wanting to improve Swiss Knife! The project is fully open: **fork it, change it, build your own IPA, and share your improvements back through a Pull Request.** You do not need write access to this repository — everything is done from your own fork.

> 🇷🇺 Краткий туториал на русском: [`TUTORIAL_RU.md`](TUTORIAL_RU.md)

## Step-by-step: how to submit your changes

### 1. Fork the repository

Open [github.com/werpon2k16/swiss-knife](https://github.com/werpon2k16/swiss-knife) and press **Fork** (top-right corner). This creates your personal copy: `https://github.com/<your-username>/swiss-knife`.

### 2. Clone your fork

```bash
git clone https://github.com/<your-username>/swiss-knife.git
cd swiss-knife
```

### 3. Create a branch with a clear name

```bash
git checkout -b feature/my-new-feature
```

### 4. Make your changes

Edit the code, add new strings to `Swiss Knife/Resources/Localizable.xcstrings`, and test your changes. Build the IPA locally to make sure everything compiles:

```bash
chmod +x build_swissknife_ipa.sh
./build_swissknife_ipa.sh
# → SwissKnife.ipa
```

Requirements: macOS with Xcode and command line tools installed.

### 5. Commit and push to your fork

```bash
git add .
git commit -m "Add my new feature"
git push origin feature/my-new-feature
```

### 6. Open a Pull Request

1. Go to your fork on GitHub — you will see a **Compare & pull request** banner.
2. Make sure the base repository is `werpon2k16/swiss-knife` and the base branch is `main`.
3. Describe **what** you changed, **why**, and **how to test** it.
4. Press **Create pull request**.

That's it — automation takes over from here.

## What happens after you open a PR

1. **Individual build** — the `Build IPA` workflow builds your PR and uploads an unsigned IPA as an Actions artifact (Actions → Build IPA → latest run → Artifacts).
2. **Automatic beta** — the `Beta Build` workflow automatically merges **all open, non-draft Pull Requests** (oldest first) **and every fork that has new commits** into a temporary `beta` branch:
   - PRs that merge cleanly are combined into one build.
   - **You don't even have to open a PR:** if your fork's default branch (`main`) has commits that are not in the upstream `main` yet, your fork is detected automatically and merged into the beta too. Forks are rescanned every 30 minutes, and on every push to `main` / PR update.
   - **Every new/changed contribution is compiled individually first** (in parallel). Only the ones that compile are merged into the combined beta.
   - PRs or forks with merge conflicts are skipped and listed in the release notes.
   - The release notes are generated automatically and contain:
     - **What changed since the latest stable release** — commit list, diff stats and a compare link (e.g. `v1.2...beta`);
     - **✅ Included in this beta** — nicknames of forks/PRs that compiled and were merged;
     - **❌ Did not compile (excluded)** — nicknames of forks/PRs whose individual build failed, with short compiler error lines;
     - **⚠️ Skipped** — contributions skipped because of merge conflicts or fetch errors.
   - The combined IPA is built and published as a **Pre-release** on the [Releases page](https://github.com/werpon2k16/swiss-knife/releases) with the title `Beta build #N — community PRs & forks`.
   - The beta pre-release is always at the **top** of the Releases page and is clearly marked **Pre-release**. The stable release keeps the **Latest** badge.
   - Only one beta release is kept at a time; the previous one is deleted automatically. If nothing changed since the last beta, no duplicate build is made.
3. **Review and polish** — the maintainer downloads the beta, tests it, and takes the best changes into `main` (polishing or dropping anything unnecessary). Merged/closed PRs and forks without new commits disappear from the next beta build automatically.
4. **Release** — when `main` is ready, a stable release is published with a `v*` tag via the `Release IPA` workflow.

### Tips for forks (without a PR)

- Only the fork's **default branch** is scanned. If your work is not ready, keep it on a separate branch or keep a **Draft** PR open — then it won't be auto-merged into the beta.
- Rebase or merge upstream `main` into your fork regularly to avoid conflicts. A fork that conflicts with `main` or another contribution is skipped (and listed in the release notes).
- If your fork does not compile, it is excluded from the combined beta and listed under **❌ Did not compile** in the release notes (with a short error snippet); the rest of the contributions are still published.
- A fork is included even without a PR, so make sure your `main` only contains changes you want to share.

### Opting out of the beta

- Keep your PR as a **Draft** while it is work-in-progress.
- Add the **`skip-beta`** label to your PR if you don't want it included in the combined beta build. A `skip-beta` PR from a fork's default branch also excludes that fork from the automatic fork scan.
- Without a PR: keep changes off your fork's default branch.

### Notes

- The `beta` branch is force-pushed on every run — **never open PRs against `beta` or commit to it directly**. Always target `main`.
- A beta build contains untrusted, automatically combined changes. Test it on a spare device.
- Beta builds are unsigned, just like the regular CI artifacts.

## For maintainers: promoting beta changes

```bash
git fetch origin
git checkout -b polish origin/beta
# review, polish, remove unnecessary parts
git push origin polish
# open a PR into main or merge directly when ready
```

After merging to `main`, the `Beta Build` workflow re-runs and removes the merged PRs from the beta build.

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
