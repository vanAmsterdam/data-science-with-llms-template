# Project title

Biostatistical consultancy project analyzing [topic].

## Objective

Provide statistical analysis to answer the following question:

> [Primary research question]

The work is intended to inform:  
[clinical / policy / business decision]

---

# Project structure

## Context
Canonical description of the study:

- `context/project_context.md`
- `context/decisions_log.md`
- `context/open_questions.md`

These files contain the authoritative description of the project.

## Design
Statistical design decisions:

- `design/cohort_definition.md`
- `design/estimand_definition.md`
- `design/analysis_plan.md`

## Data

- `data/raw/` – immutable source data  
- `data/derived/` – cleaned and analysis-ready datasets  
- `data/dictionaries/` – variable definitions

## Analysis

Reproducible analysis scripts.

## Reports

Client-facing outputs.

---

# LLM-assisted workflow

This repository uses an LLM assistant to support:

- statistical design discussions
- code generation
- diagnostics
- reporting drafts

LLM behaviour is defined in:

`CLAUDE.md`

The primary project context is defined in:

`context/project_context.md`
