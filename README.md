# Endoscopy Capacity Planning: A 26-Week MILP Optimisation

**A Mixed-Integer Linear Programming model in R that schedules 10 hospital endoscopy rooms across 26 weeks at minimum cost, while meeting 100% of patient demand. Solved to proven optimality with a cost of £2.27m.**

Hospitals face a hard operations problem: meet fluctuating patient demand every week without overspending on rooms and staff. This project builds a prescriptive optimisation model that decides exactly which rooms to open, in which mode, in which week, delivering a mathematically optimal, audit-grade 26-week plan.

---

## Business problem

A Gastrointestinal Endoscopy unit must satisfy variable weekly demand for both Diagnostic and Therapeutic procedures across a 26-week horizon. It has ten rooms in three sizes, each with different capacities, setup costs, and weekly allocation rates, plus a shared clinician-hour limit and a rule that only specially configured rooms can perform Therapeutic procedures. The goal: meet every patient's need at the lowest possible total cost, and decide it in advance rather than reactively.

## Approach

This is a prescriptive analytics project, moving beyond describing or predicting to recommending the optimal decision:

- **Formulate:** translated the operational rules into a MILP model with binary decision variables (room configurations, setup triggers) and continuous variables (procedure hours), minimising total cost across 520 binary configuration decisions over the full horizon.
- **Constrain:** encoded demand satisfaction (100% of patient hours met), room mode exclusivity, the Therapeutic-only restriction, the shared clinician-capacity ceiling, and a state-transition rule so setup costs trigger only when a room switches on.
- **Solve:** implemented in R with the OMPR framework and the HiGHS solver, exploring tens of thousands of branches to a proven optimum.
- **Interpret:** three strategic visualisations (weekly configuration volume, aggregate bay-hour capacity, and a room-level operational heatmap) turn the solver output into a decision map for the unit manager.
- **Tools:** R (`ompr`, `ompr.roi`, `ROI.plugin.highs`, `tidyverse`).

## Key findings

- **The model reached a proven-optimal 26-week plan at a total cost of £2,265,600**, with an optimality gap below 0.01%, meaning it is mathematically certain no meaningfully cheaper schedule exists.
- **Priority loading strategy:** the solver consistently favours the cheaper Small and Medium rooms for baseline demand and keeps Large rooms as "swing capacity", off unless demand exceeds roughly 450 hours, avoiding unnecessary fixed costs.
- **Minimise reconfiguration churn:** because a single setup can cost up to £25,000, the model groups procedures into multi-week blocks rather than switching room modes frequently.
- **Staffing headroom:** even in the most constrained week, the plan leaves a 52-hour clinician safety margin, evidence the unit could safely flex staffing down in quiet periods.
- **The solver verified 0 demand, capacity, and exclusivity violations**, so cost was minimised without ever compromising patient care.

## Why this is central to operations and supply chain

This is prescriptive optimisation, the highest-value tier of analytics for operations and supply chain roles. Resource allocation under hard constraints, minimising setup and holding costs, and demand satisfaction across a planning horizon are exactly the problems behind production scheduling, capacity planning, and network design. The MILP-with-solver approach used here transfers directly to supply chain optimisation, and is the kind of work operations consulting is built on.

## Visuals

![Weekly room configuration volume](configuration_volume.png)
*The optimal weekly mix of Diagnostic and Therapeutic rooms, showing how the plan flexes around the demand peak.*

![Individual room operational status](room_heatmap.png)
*Room-level heatmap of the 26-week schedule, revealing the priority-loading strategy: smaller rooms stay active, larger rooms held as swing capacity.*

## Repository contents

| File | Description |
|------|-------------|
| `endoscopy_milp_optimisation.R` | Full R model: MILP formulation, constraints, HiGHS solve, and three visualisations |
| `Endoscopy_MILP_Optimisation_Report.pdf` | Full report: mathematical formulation, solver performance analysis, insights, managerial recommendations, and a critical analysis of MILP in healthcare |
| `configuration_volume.png` / `room_heatmap.png` | Key visuals |

## Reproducing this

Place `hospital_data.csv` (26 weeks of Diagnostic demand, Therapeutic demand, and clinician capacity) in the same folder as the script, or set your working directory at the top, then run `endoscopy_milp_optimisation.R`. Required packages are listed at the top; install any that are missing. The HiGHS solve completes in roughly four minutes.

> *Note: the demand data used here was provided for coursework. The model is fully general and reproducible with any comparable weekly demand and capacity dataset.*
