# Repository Agent Notes

## Issue-driven development

- Start every development task with an approved GitHub issue. Read the issue and discussion, confirm the approved scope and acceptance criteria, and ask the owner if approval or scope is unclear.
- Create a dedicated branch from the current target branch for each issue. Push only to the issue branch. Never push directly to `main`.
- Open a pull request for all repository changes. Include `Closes #N` on its own line in the PR body, replacing `N` with the issue number.
- Run relevant local checks, including `flutter analyze --fatal-infos --fatal-warnings` and `flutter test`. Monitor strict CI on the latest PR commit. Resolve failures without weakening checks or suppressing diagnostics.
- Reviewers should reuse valid evidence and avoid repeating completed reviews. Fix confirmed, safe, in-scope findings directly on the issue branch, rerun affected checks and verify CI on the updated PR.
- Keep the issue updated with the PR link, verification results, blockers and owner decisions. Never publish credentials or sensitive operational details in commits, logs, attachments or GitHub discussions.
- Obtain explicit owner approval before expanding scope, merging or deploying. Approval for one action does not authorize the others. Passing CI alone does not authorize a merge or deployment.

## Review Policy

- Do not use Kluster review tools in this repository.
- Do not run `kluster_code_review_auto`, `kluster_code_review_manual`, or `kluster_dependency_check`.
- Use local verification such as targeted tests, static analysis, and code review instead.

## GitHub Access

- GitHub CLI credentials are available in `C:\Users\avrca\Documents\Projects\hosts.yml`.
- Do not copy the token into this repository or print it in responses.
- For `gh` commands, use the config file by setting:

```powershell
$env:GH_CONFIG_DIR = 'C:\Users\avrca\Documents\Projects'
```

- For direct GitHub API calls, read the token from that `hosts.yml` file and pass it through an authorization header at runtime only.
- Prefer existing `gh` authentication over creating new credentials.

## GitHub Writing Style

- Apply these rules to all GitHub issue comments, issue bodies, PR comments, PR bodies, and milestone/project notes written for this repository.
- Always write GitHub text as clean Markdown, not as escaped plain text.
- Never post literal escape sequences such as `\n`, `\t`, or malformed control characters.
- Use short sections when helpful, for example `**Delivered**`, `**Changed**`, `**Verification**`, `**Follow-up**`.
- Keep lists flat. Use `-` bullets only. Do not use nested bullets.
- Wrap code, commands, identifiers, routes, and labels in backticks.
- When listing verification, prefer a short bullet list of actual commands that were run.
- Keep tone direct and professional. Do not add filler, hype, or vague status text.
- State the concrete outcome first, then the important details.
- If an issue was implemented, the default comment structure should be:

```md
Implemented <short description>.

**Delivered**
- <change 1>
- <change 2>

**Verification**
- <command 1>
- <command 2>
```

- If an issue was reviewed but not fully implemented, clearly separate:
  - what was confirmed
  - what remains open
  - what the next step is
- Before posting any GitHub comment, quickly verify that the rendered text will be readable:
  - no escaped newlines
  - no broken Unicode/control characters
  - no accidental one-line paragraph dumps

## App Store Connect (TestFlight Upload)

- The App Store Connect API key (`AuthKey_<KEY_ID>.p8`) is kept only on the build machine in `~/.private_keys/`. Never commit it; `secrets/`, `*.p8` and `hosts.yml` are git-ignored.
- Key ID and Issuer ID are kept with the key on the build machine, not in this repository. Export them in the shell before uploading.
- Upload IPA with API key:

```bash
export ASC_KEY_ID=<key id>
export ASC_ISSUER_ID=<issuer id>
xcrun altool --upload-app --type ios \
  -f "build/ios/ipa/<App>.ipa" \
  --apiKey "$ASC_KEY_ID" \
  --apiIssuer "$ASC_ISSUER_ID"
```
