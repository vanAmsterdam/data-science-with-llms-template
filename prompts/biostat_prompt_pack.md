# Biostat LLM Prompt Pack

These prompts help structure discussions with an LLM during the design and analysis of statistical consulting projects.

Before answering, the model should read:

- context/project_context.md
- context/decisions_log.md
- design/*.md (if present)

Responses should be concise and technically precise.

---

# Prompt 1 — Clarify the research question

Using the project context, restate the research question in a structured way.

Provide:

1. Plain language research question
2. Statistical formulation
3. Decision the analysis should inform
4. Whether the question is:
   - descriptive
   - predictive
   - causal
   - exploratory

Highlight any ambiguity in the question.

---

# Prompt 2 — Identify the target population

Based on the project context, define the target population.

Provide:

- target population
- sampling frame
- observed study population
- potential differences between them

Discuss risks of:

- selection bias
- non-representativeness
- transportability issues.

---

# Prompt 3 — Cohort definition sanity check

Given the proposed cohort definition:

Evaluate whether the cohort definition introduces risks of:

- immortal time bias
- conditioning on post-baseline variables
- selection bias
- measurement bias

Provide concrete examples of how these biases could arise.

Suggest alternative cohort definitions if appropriate.

---

# Prompt 4 — Estimand formulation

Using the ICH E9 framework, propose candidate estimands.

For each estimand specify:

- population
- treatment or exposure
- outcome
- summary measure
- time horizon
- intercurrent event handling

Also discuss:

- required assumptions
- feasibility given available data.

---

# Prompt 5 — Bias identification

Review the study design and identify potential biases.

Consider:

- confounding
- selection bias
- measurement error
- missing data
- informative censoring
- clustering

For each bias:

- describe mechanism
- describe possible direction of bias
- suggest mitigation strategies.

---

# Prompt 6 — Data audit plan

Based on the project context and variable dictionary, propose a data audit plan.

Include checks for:

- missingness
- impossible values
- time ordering
- cohort eligibility logic
- duplicate records

Return a list of concrete checks suitable for implementation in R.

---

# Prompt 7 — Analysis strategy proposal

Given the estimand and study design, propose candidate analysis strategies.

For each strategy include:

- model specification
- assumptions
- strengths
- limitations

Avoid proposing models inconsistent with the estimand.

---

# Prompt 8 — Model diagnostics plan

Given a proposed model, propose diagnostics to evaluate:

- model fit
- violations of assumptions
- influential observations
- calibration or discrimination

Explain what patterns would indicate problems.

---

# Prompt 9 — Sensitivity analysis design

Propose sensitivity analyses addressing:

- unmeasured confounding
- missing data assumptions
- alternative outcome definitions
- alternative cohort definitions.

Explain how each sensitivity analysis informs robustness.

---

# Prompt 10 — Interpretation guardrails

Given analysis results, help interpret them responsibly.

Provide:

- statistical interpretation
- causal interpretation (if appropriate)
- limitations
- potential misinterpretations
- implications for decision making.
