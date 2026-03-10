# Biostat LLM Project Template

Template for biostatistical consulting and research projects with an LLM-assisted workflow.

## What this template provides

- a lightweight repo structure for project context, design, analysis, and reporting
- markdown files for stable project context and evolving design decisions
- a `CLAUDE.md` / agent-instructions pattern for repo-aware LLMs
- a script to build a single context bundle for chat-based LLMs like ChatGPT

## Core idea

Keep project knowledge in version-controlled files rather than scattered across chat history.

Use:

- `context/` for stable project facts, decisions, and open questions
- `design/` for cohort definition, estimand, and analysis plan
- `data/dictionaries/` for variable-level metadata
- `prompts/` for reusable LLM prompts

## Recommended workflow

1. Create a new repo from this template.
2. Fill in the files under `context/` and `design/`.
3. Use a repo-aware LLM to work directly in the project.
4. Build a context bundle for 'converstations' with LLMs like ChatGPT with:

```bash
bash scripts/build_context_bundle.sh
