# turiya-fps/homebrew-tap

Homebrew formulae for [cryptosis](https://github.com/turiya-fps/cryptosis).

```sh
brew install turiya-fps/tap/cryptosis
```

Builds from the release's source archive. gpg and pinentry are not installed; see the cryptosis [requirements](https://github.com/turiya-fps/cryptosis#requirements).

## Updates

Every 6 hours, `bump.yml` looks for a newer cryptosis release. It opens a PR only after:

- the release is immutable;
- `checksums.txt` is signed (cosign, keyless) by cryptosis's `release.yml` for that tag;
- the source archive matches its line in `checksums.txt`;
- the formula builds, tests and audits cleanly.

No token from the cryptosis repo can write here.
