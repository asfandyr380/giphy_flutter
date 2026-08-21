# Releasing

The ordered steps for putting a version of `giphy_flutter` on pub.dev. Run
everything from the package root unless a step says otherwise.

## 1. Confirm the name is free (first release only)

Open <https://pub.dev/packages/giphy_flutter>. A 404 means the name is
available. If it is taken, the publish will be rejected and the name in
`pubspec.yaml`, the barrel file path, every import in `example/` and `test/`,
and the README all have to change — so check this before anything else.

## 2. Confirm the repository resolves

`pubspec.yaml` points `homepage`, `repository` and `issue_tracker` at
<https://github.com/asfandyr380/giphy_flutter>. pub.dev verifies the
`repository` field and links to it from the package page, so it must exist and
be public before publishing. Push the repo first if it is not up yet.

## 3. Resolve dependencies

```bash
flutter pub get
cd example && flutter pub get && cd ..
```

`pubspec.lock` at the root is gitignored (correct for a library). The example's
lock file is committed; if it looks stale, delete and regenerate it:

```bash
cd example && rm -f pubspec.lock && flutter pub get && cd ..
```

Then tighten the deliberately-wide lint constraint. `pubspec.yaml` and
`example/pubspec.yaml` both carry `flutter_lints: ">=3.0.0 <7.0.0"`; once you
know what resolved, pin it to a caret range on that major.

## 4. Analyze and test — both packages

```bash
flutter analyze
flutter test
cd example && flutter analyze && cd ..
```

This is the gate that matters. `analysis_options.yaml` is stricter than the
Flutter default — `strict-casts`, `strict-inference`, `strict-raw-types`, and
`public_member_api_docs` elevated from a lint to a **warning** — so a
documentation gap or an implicit downcast costs real points on pub.dev's
50-point static-analysis score rather than being silently tolerated.

Analyze the example separately: it has its own `pubspec.yaml` and its own
`analysis_options.yaml` (plain `flutter_lints`, no strict modes), so the root
`flutter analyze` does not necessarily cover it.

## 5. Check dependency freshness

```bash
flutter pub outdated
```

Every direct dependency should be resolvable to its latest stable. pub.dev
deducts from the "up-to-date dependencies" score for constraints that exclude
the current release.

## 6. Dry run

```bash
dart pub publish --dry-run
```

This reports the exact file list, the archive size, and every warning pub would
raise. Read the file list: anything unexpected in it means a `.gitignore` gap,
since `pub publish` ships tracked files plus untracked files that git does not
ignore.

Expect roughly 79 files and well under 1 MB. `example/ios/` contributes about
42 files of Xcode scaffold; Pods and xcuserdata are already gitignored. If you
want it out of the tarball, add a `.pubignore` — but note a root `.pubignore`
*replaces* the root `.gitignore` for publishing purposes, so it has to repeat
the patterns you still want excluded.

## 7. Score it locally

```bash
dart pub global activate pana
pana --no-warning .
```

pana is what pub.dev runs to compute the score. It reports all six categories:
conventions, documentation, platform support, static analysis, dependencies,
and (since it needs the network) it will also try to resolve. Fix anything it
flags before publishing, because the score is public and permanent for that
version.

## 8. Verify the version trio agrees

`version:` in `pubspec.yaml`, the top heading in `CHANGELOG.md`, and the
install snippet in `README.md` must all name the same version. pana checks that
the published version appears in the changelog.

## 9. Publish

```bash
dart pub publish
```

Publishing is **irreversible** — a version can be retracted but never replaced
or deleted, and the name is claimed permanently. Do step 6 and 7 first.

## 10. Tag the release

```bash
git tag -a v0.1.0 -m "v0.1.0"
git push origin main --tags
```

## 11. After publishing

Consider a verified publisher on pub.dev (requires a domain you control) — it
replaces the raw email in the "Publisher" field with your domain and reads as
more trustworthy. Automated publishing via GitHub Actions with OIDC is also
worth setting up once you are releasing regularly; it removes the need to hold
a pub.dev credential locally.

## Bumping a version

1. Decide the bump. Below 1.0.0, a breaking change is a **minor** bump
   (0.1.0 → 0.2.0) and a fix is a **patch** (0.1.0 → 0.1.1).
2. Update `version:` in `pubspec.yaml`.
3. Add a `CHANGELOG.md` section at the top, newest first. Keep the existing
   structure: **Breaking changes**, **Fixed**, **Added**.
4. Update the `^0.1.0` install snippet in `README.md` if the major/minor moved.
5. Re-run steps 3 through 10.
