# AWS MCP Usage

This project has AWS MCP servers configured. Agents should use them when they can improve AWS-specific accuracy or reduce guesswork.

## When To Use AWS MCP

Use AWS MCP tools for:

- AWS service guidance and best practices.
- Current AWS service behavior when project decisions depend on it.
- Read-only cloud/account investigation when credentials are configured and the user has asked for it.
- Checking AWS architecture assumptions before implementing modules.
- Comparing AWS service options, limits, and deployment patterns.

Use `ctx7` for:

- OpenTofu, Terragrunt, provider, CLI, SDK, library, and framework documentation.
- AWS documentation gaps not covered by the available AWS MCP tools.

## Discovery

Use `tool_search` to find available AWS MCP tools before using them.

Do not call generic MCP resource listing for tool discovery.

## Safety Rules

- Do not create, update, or delete AWS resources through MCP tools unless the user explicitly asks for that action.
- Treat production as apply-deferred. Do not mutate production resources without explicit approval.
- Prefer read-only operations.
- Do not expose or paste credentials, secrets, tokens, private keys, or sensitive account details.
- Do not include secrets, account IDs, or credentials in public documentation queries.
- When using live AWS data, state which account/profile/region the result appears to come from if known.

## How MCP Fits This Repo

- `envs/shared/registry` owns the shared ECR repository.
- `envs/staging` and `envs/production` are separate workload accounts.
- Route 53 hosted zone ownership is in the shared account.
- Staging is the first apply target.
- Production remains scaffolded but not applied.

Use MCP to validate these assumptions when the task depends on actual AWS state.
