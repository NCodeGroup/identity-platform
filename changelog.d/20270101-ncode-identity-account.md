### Changed

- `bootstrap`, `global`: **Breaking:** the platform's resources live in the AWS account `ncode-identity`, under the prefix
  `ncodeid-platform`, and its zone and CI tokens in NCode Group's own Cloudflare account. Both roots start on a new
  state there.
- `bootstrap`: consumes the v0.4.0 components. Its code holds every rule of `main`: one approval, of the last push, the
  merge queue, CodeQL's results, and six required checks that only GitHub Actions can report. A new state imports the
  repository's rulesets, environments and variables along with the repository.
