# Flutter Guidelines

An [agent skill](https://agentskills.io) that gives your coding agent a fixed set of rules for writing Flutter apps, plus a small tested app to copy patterns from. It is plain Markdown and Dart, so it works with Claude Code, Codex, Cursor, Gemini CLI, GitHub Copilot, OpenCode and other agents that support skills.

Without it, an agent picks a structure and error-handling style each time. With it, new code follows the same architecture and avoids common mistakes in sessions, paging and account switching.

## What it covers

- **Structure:** clean architecture by feature, `presentation → domain ← data`
- **State:** Cubit with one immutable state; loading, empty, failure and data on every screen
- **Network:** one Dio entry point and typed failures, with safe retries and token refresh
- **Security:** token storage, sign-out, account switching, logs, Android release
- **Performance:** lists, rebuilds, images, and measuring before optimizing
- **UI:** `easy_localization`, RTL, money and date formatting, accessibility
- **Tests:** what to test in each layer, and a checklist before finishing

It is built around `flutter_bloc`, `get_it`, `dio` and `easy_localization`. If your project already made other choices, the skill tells the agent to follow the project.

## Install

### Any agent

Run this in your project folder and choose your agents from the list (needs Node.js):

```bash
npx skills add ahmed-khaled-z/flutter-guidelines-skill
```

Add `-g` to install it for all your projects instead. To skip the questions, name the agents:

```bash
npx skills add ahmed-khaled-z/flutter-guidelines-skill --agent codex cursor gemini-cli claude-code --copy --yes
```

### With git only

Clone it into the skills folder your agent reads. Many agents share `~/.agents/skills/`:

```bash
git clone https://github.com/ahmed-khaled-z/flutter-guidelines-skill.git ~/.agents/skills/flutter-guidelines
```

Claude Code uses its own folder:

```bash
git clone https://github.com/ahmed-khaled-z/flutter-guidelines-skill.git ~/.claude/skills/flutter-guidelines
```

For one project, use `.agents/skills/` or `.claude/skills/` inside it, and commit the folder to share it with your team.

### Agents without skill support

Copy this repository into your project, for example to `docs/flutter-guidelines/`, and add this line to the agent's instructions file (`AGENTS.md` or its equivalent):

```text
Before any Flutter or Dart work, read docs/flutter-guidelines/SKILL.md and follow it.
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

Ask for Flutter work as usual. The agent loads the skill when the request matches:

- "Add an orders feature with a paged list and search"
- "Add sign-in and token refresh"
- "Review this Cubit"
- "This screen is slow, find out why"

To make sure it is used, name it in your request:

```text
Use the flutter-guidelines skill to add an orders feature with a paged list and search
```

In Claude Code you can also type `/flutter-guidelines` followed by the request.

The API paths, field names and error format in the example are samples. Tell the agent what your API looks like, or point it to your OpenAPI spec.

## Update or remove

- **Installed with `npx`:** run the install command again to update.
- **Installed with `git clone`:** run `git pull` inside the `flutter-guidelines` folder.
- **To remove it:** delete the `flutter-guidelines` folder from your agent's skills folder.

## What's inside

| Path | Content |
|---|---|
| [`SKILL.md`](SKILL.md) | Core rules and the final checklist, read on every use |
| [`references/auth-and-security.md`](references/auth-and-security.md) | Tokens, refresh, sign-out, web cookies, logs, Android release |
| [`references/navigation.md`](references/navigation.md) | Session expiry, deep links, notifications |
| [`references/performance.md`](references/performance.md) | Measuring, rebuilds, lists, images |
| [`references/optional.md`](references/optional.md) | Cache, offline, web, large apps |
| [`example/`](example) | Products feature, network layer and session code, with 43 tests |

The agent opens the references only when the task needs them.

To run the example's tests:

```bash
cd example && flutter pub get && flutter test
```

## Limits

- Checked in Claude Code, Codex and OpenCode by asking about the rules. Other agents have not been tried.
- The example has no router, sign-in screen or notifications. The references give rules for them, without sample code.
- The example passes its tests and `flutter analyze`. It has not been tested on a physical phone, and its performance has not been measured.

## License

[MIT](LICENSE)
