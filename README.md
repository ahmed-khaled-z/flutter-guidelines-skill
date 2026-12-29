# Flutter Guidelines

An [agent skill](https://code.claude.com/docs/en/skills) that gives Claude a fixed set of rules for writing Flutter apps, plus a small tested app to copy patterns from.

Without it, Claude picks a structure and error-handling style each time. With it, new code follows the same architecture and avoids common mistakes in sessions, paging and account switching.

## What it covers

- **Structure:** clean architecture by feature, `presentation → domain ← data`
- **State:** Cubit with one immutable state; loading, empty, failure and data on every screen
- **Network:** one Dio entry point and typed failures, with safe retries and token refresh
- **Security:** token storage, sign-out, account switching, logs, Android release
- **Performance:** lists, rebuilds, images, and measuring before optimizing
- **UI:** `easy_localization`, RTL, money and date formatting, accessibility
- **Tests:** what to test in each layer, and a checklist before finishing

It is built around `flutter_bloc`, `get_it`, `dio` and `easy_localization`. If your project already made other choices, the skill tells Claude to follow the project.

## Install

You need [Claude Code](https://code.claude.com/docs/en/overview) for the first two options.

### For all your projects

```bash
git clone https://github.com/ahmed-khaled-z/flutter-guidelines-skill.git ~/.claude/skills/flutter-guidelines
```

### For one project

Run this in the project folder. Commit `.claude/skills/` to share the skill with your team.

```bash
npx skills add ahmed-khaled-z/flutter-guidelines-skill --agent claude-code --copy
```

### On claude.ai

1. Build a ZIP of the skill:

   ```bash
   git clone https://github.com/ahmed-khaled-z/flutter-guidelines-skill.git
   ```

   ```bash
   git -C flutter-guidelines-skill archive --prefix=flutter-guidelines/ -o ../flutter-guidelines.zip HEAD
   ```

2. Open **Customize > Skills**, click **+**, then **Create skill > Upload a skill**, and choose `flutter-guidelines.zip`. Code execution must be enabled ([official steps](https://support.claude.com/en/articles/12512180-using-skills-in-claude)).

## Use

Ask for Flutter work as usual. Claude loads the skill when the request matches:

- "Add an orders feature with a paged list and search"
- "Add sign-in and token refresh"
- "Review this Cubit"
- "This screen is slow, find out why"

To load it yourself in Claude Code, start the message with its name:

```text
/flutter-guidelines add an orders feature with a paged list and search
```

The API paths, field names and error format in the example are samples. Tell Claude what your API looks like, or point it to your OpenAPI spec.

## Update or remove

If you installed with `git clone`:

```bash
git -C ~/.claude/skills/flutter-guidelines pull
```

To remove the skill, delete its `flutter-guidelines` folder from `.claude/skills/`. If you installed with `npx`, run the install command again to update.

## What's inside

| Path | Content |
|---|---|
| [`SKILL.md`](SKILL.md) | Core rules and the final checklist, read on every use |
| [`references/auth-and-security.md`](references/auth-and-security.md) | Tokens, refresh, sign-out, web cookies, logs, Android release |
| [`references/navigation.md`](references/navigation.md) | Session expiry, deep links, notifications |
| [`references/performance.md`](references/performance.md) | Measuring, rebuilds, lists, images |
| [`references/optional.md`](references/optional.md) | Cache, offline, web, large apps |
| [`example/`](example) | Products feature, network layer and session code, with 43 tests |

Claude opens the references only when the task needs them.

To run the example's tests:

```bash
cd example && flutter pub get && flutter test
```

## Limits

- The example has no router, sign-in screen or notifications. The references give rules for them, without sample code.
- The example passes its tests and `flutter analyze`. It has not been tested on a physical phone, and its performance has not been measured.
