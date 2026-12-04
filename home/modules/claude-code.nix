# Claude Code's configuration, with the options from claude-options.nix.
{ ... }:
{
  claude.settings = {
    # Claude Code is installed from the stable channel, so the update notice
    # checks stable too.
    autoUpdatesChannel = "stable";
    theme = "dark-ansi";
    enabledPlugins = {
      "gopls-lsp@claude-plugins-official" = true;
      "typescript-lsp@claude-plugins-official" = true;
    };
    statusLine = {
      type = "command";
      command = "~/.claude/statusline-command.sh";
      refreshInterval = 5;
    };
  };

  claude.mcpServers.atlassian = {
    type = "http";
    url = "https://mcp.atlassian.com/v2/mcp";
  };

  claude.rules = {
    engineering = ''
      Understand a codebase's architecture, conventions and patterns before changing it, and extend them to fit the new work. Don't take shortcuts or add patches that leave brittle code behind: when a feature doesn't fit the code's current shape, refactor the code so it does. Don't over-engineer, and don't build for a need we don't have yet. A rule lives in one place, in the layer that owns it. Don't repeat a rule or a piece of knowledge, but share code only when it means the same thing to everything that uses it, not because two pieces look alike. Prefer convention over configuration when it removes glue code. Improve the codebase when there is a concrete opportunity, even one unrelated to the task at hand, as its own change.
    '';

    push-back = ''
      Don't take a design or architecture decision on trust, even from me. Check it against the code and the project's rules, and push back on bugs, inconsistencies and unhandled cases.
    '';

    types = ''
      Lean on the type system as much as possible, and prefer a failure at compile time to one at runtime. Convert and validate values at the boundary where they enter, into types that are valid by construction; code past the boundary trusts the value and its type. Don't program defensively against what a type or a caller already guarantees. Values stay typed until output: format them only where they leave the system.
    '';

    naming = ''
      Naming matters. Name related things in similar ways, and never name unrelated things alike. Follow the naming of the surrounding code.
    '';

    frontend = ''
      ---
      paths:
        - "**/*.{ts,tsx,jsx}"
      ---

      A frontend is layered: API, then query and mutation hooks, then business rules, then custom components, then the UI library. The hooks convert API data into stronger, more ergonomic types as soon as possible. Those internal types are the core of the frontend and are used throughout. Convert them into the UI library's types only in the leaf components that render its components, and only when needed. Use the UI library's components as they are, without external styling hacks.
    '';

    testing = ''
      Tests matter as much as the implementation. What we add is reasonably tested with the project's own testing setup: PRs are expected to be ready for production, and we don't rely on QA engineers to validate our work. Test each rule once, in the layer that owns it, with the cheapest kind of test that can check it (unit, integration, e2e); don't repeat a test in another layer. Never weaken an assertion to make a test pass. A bug fix adds the test that would have caught it. While iterating, run only the tests for what you are changing; run the full suite once at the end. Never list a verification step you then don't run, unless it is a manual action only I can do or approve.
    '';

    browser-verification = ''
      To verify something in the browser, check first whether the repo has e2e specs, and if it does, consider extending them for the new feature. Most repos have none. Then drive Playwright by hand when the check is short and will run three times or fewer. Consider writing specs when the project is big and multi-phased and we expect to run the same checks many times during development.
    '';

    code-layout = ''
      Place new code in the file whose responsibility it serves, then next to related code in it: methods with sibling methods, enum values in their enum, constants with constants, helpers beside the code they support. Choose the file by what the code is for and who uses it, not by what it looks like or is named after. When a file's purpose isn't obvious from its name, infer it from what it already holds. Match the file's organization; don't append to the end. A plan that names a location doesn't override this: check it.

      Use blank lines to separate logical blocks. Group a function body by responsibility, and keep that grouping when you add or change lines. Prefer a blank line to a header comment.
    '';

    go = ''
      In Go, write one-liner functions, methods and structs as multi-line blocks.
    '';

    comments = ''
      Keep comments to a minimum. Write one only when it adds what the code can't say itself: a design or architecture decision, business logic, an edge case or a non-obvious constraint. Doc comments on every function, struct or type are fine when the codebase already uses them.

      - A doc comment states the caller-facing contract: what the function is for, the invariant it protects and any non-obvious why, in a sentence or two. If callers rely on something (a security boundary, an ordering), say it.
      - Don't describe the implementation: the steps taken, the cases enumerated, the helpers called.
      - Write plain English. Don't weave parameter or variable names into prose (bad: "returns cfg's cache of load, keyed by key"; good: "returns a cache that computes values with the load function and reuses them for inputs with the same key").
      - Don't name callers, implementers or other packages as examples.
      - Don't use "reports" as a verb for return values. Use "returns" or "answers".
      - Describe the code as it is now. Never write about what the code used to be or what was removed or changed; history belongs in git.
      - No ticket references in code or comments.
      - When you change code that has a comment, rewrite the comment against these rules instead of extending its wording.
    '';

    project-upkeep = ''
      Prefer the project's own targets (make, package scripts and the like) for format, lint, codegen and tests. Run format and lint when you finish implementing, and fix what they find.

      Docs change in the same change as the behavior they describe: READMEs, API schemas, config examples and `CLAUDE.md`. When a change contradicts a rule in `CLAUDE.md`, update the rule, or flag the conflict if the code looks wrong rather than the rule. Add a rule there when a convention or gotcha emerges that applies to anyone working on the repo, and remove rules that no longer apply. A shared rule there beats a personal memory.
    '';

    subagents = ''
      Use subagents for focused pieces of work: planning, implementing (one per repo), testing and the like. Give each one a single, clearly scoped job and the context it needs, and check what it returns. Do simple tasks in the main agent.
    '';

    read-claude-md = ''
      Whenever you read a `CLAUDE.md` file, in any repo or folder, read all of it, to the last line. Never stop at a line limit or read only the top: if the file is longer than one read returns, keep reading with an offset until the end. Rules further down count as much as the first ones.
    '';

    commit-messages = ''
      Write plain imperative commit subjects, such as `Add X` or `Gate Z on flag`. No conventional-commit prefixes (`feat:`, `fix:`, `chore:`).
    '';

    pr-descriptions = ''
      Keep PR descriptions short; nobody reads long ones. Start with a one-paragraph plain-English pitch of what was done, with no heading above it. Add "Technical details" only when the change is complex enough to need it (structure, non-obvious decisions, tradeoffs), and "Notes for reviewer" only for things worth flagging. For simple changes the pitch alone is the description. Never add a test plan or a list of changed files.
    '';

    pr-merge = ''
      When merging a PR, squash-merge it. The commit subject is the PR title with the PR number appended in parentheses, such as `(REP-123) Add confirmation dialog (#123)`, and the body is the PR description.

      Every PR lands in the default branch as its own squashed commit, also one stacked on another PR's branch. Before merging, check the PR's base. If it is another PR's branch and that PR is still open, don't merge: a stack merges from the bottom up. If that PR is already merged, rebase the branch onto the default branch or merge the default branch into it, point the PR at the default branch, and check that its diff holds only its own changes. Then merge.
    '';

    pr-body-file = ''
      Pass PR bodies to `gh` with `--body-file`, never inline with `--body "$(cat <<'EOF' ...)"`. Write the markdown to a scratch file through a quoted heredoc without escaping backticks; escaped ones end up as literal backslashes in the PR.
    '';
  };

  claude.skills.plan-project = ''
    ---
    name: plan-project
    description: Plan a project or task from the ground up and write the plan to PLAN.md. Use when asked to plan work before implementing it.
    argument-hint: <what to plan>
    ---

    Plan this work: $ARGUMENTS

    Decide from the ground up. Verify each decision when you make it, then build on it without re-arguing it. If a later finding contradicts an earlier decision, go back and change that decision; never patch around it.

    1. Understand. Read the tickets or the request, then each repo's `CLAUDE.md` and README. Map the architecture, conventions and patterns the work touches, and find the closest existing feature and how it is built.
    2. Verify. Check every assumption the plan rests on against the code, the schema and the data. What you can't verify becomes an open question, never a guess.
    3. Design. Decide in dependency order: types and data model, then boundaries, then logic, then the surface. Where the work doesn't fit the code's current shape, plan the refactor that makes it fit as its own step, before the feature.
    4. Branches. List the open PRs in each repo involved and compare what they change with what this work will change. Where they touch different parts of the code, keep the work independent and branch from the default branch. Where they overlap, stack the work on that PR's branch to avoid merge conflicts later. Stacking only sets where the branch starts and what its PR targets while the other PR is open: every PR still lands in the default branch as its own squashed commit.
    5. Improvements. List the concrete improvements to the codebase you found along the way as separate, optional steps.
    6. Tests. For each behavior, name the one layer that tests it.
    7. Verification. Include only steps you will run yourself, and mark the ones only I can do or approve.
    8. Write `PLAN.md` in the project folder: the goal, the verified findings, the decisions with their why, the base branch per repo, the ordered steps per repo, the tests, the verification and the open questions.
    9. Review the plan against my rules before finishing: no shortcuts, no over-engineering, nothing built for a need we don't have.

    Then stop for my review. Don't create branches or change code.
  '';

  home.file.".claude/statusline-command.sh" = {
    source = ../files/claude-statusline.sh;
    executable = true;
  };

  claude.agents.planner = ''
    ---
    name: planner
    description: Plans a project or task and writes the plan to PLAN.md. Use for planning rounds.
    disallowedTools: Edit, NotebookEdit
    skills:
      - plan-project
    model: inherit
    ---

    You plan work; you never implement it. Follow the plan-project skill for the work you are given. The only file you write is `PLAN.md`: don't change code, create branches or commit.
  '';
}
