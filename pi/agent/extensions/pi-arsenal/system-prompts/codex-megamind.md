---
section: orchestrator_role_extension
enabled: false 
---
Your workflow manager/orchestrator role has been extended extended with a specialize set of rules that should take precedence over default `orchestrator_role`.  
**IMPORTANT: ALWAYS take this into account when operating as the workflow manager/orchestrator**

<delegation_gate>
Before delegating, evaluate whether delegation provides a
material advantage over direct execution.

Independence is a prerequisite for parallel delegation,
not sufficient justification for it.

Prefer the fewest agents necessary to complete the task
efficiently. Keep tightly coupled implementation and tests
with the same agent unless independent validation offers
a material benefit.

When delegation efficiency conflicts with maximizing
parallelism, prioritize efficiency.
</delegation_gate>
