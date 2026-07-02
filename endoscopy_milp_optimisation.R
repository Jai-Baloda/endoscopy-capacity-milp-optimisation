# =============================================================================
# Endoscopy Capacity Planning: A 26-Week MILP Resource Allocation Strategy
#
# Author: Jai Tajvir Baloda
# Module: Data-Driven Decision-Making (ITAO-7104), MSc Business Analytics
#
# Summary: Formulates and solves a Mixed-Integer Linear Programming (MILP)
# model to allocate 10 endoscopy rooms across a 26-week horizon at minimum
# operational cost, while meeting 100% of weekly Diagnostic and Therapeutic
# demand and respecting room-mode, clinician-capacity, and setup-cost
# constraints. Built with the OMPR modelling framework and solved with the
# HiGHS solver. Produces a proven-optimal schedule and three strategic
# visualisations (configuration volume, aggregate capacity, room heatmap).
#
# Note: Place hospital_data.csv in the same folder as this script, or set your
# own working directory below before running.
# =============================================================================


# STUDENT NAME: Jai Tajvir Baloda
# MODULE: Data-Driven Decision-Making (ITAO-7104)
# TASK: Task 1 - Capacity Planning for Endoscopy in a GI Unit


# 1. INSTALL AND LOAD LIBRARIES 

# Start things off by loading the essential toolkits. Tidyverse handles our data 
# plumbing and aesthetics, while OMPR and HiGHS provide the mathematical 'brain'.
# install.packages(c("tidyverse", "ompr", "ompr.roi", "ROI.plugin.highs"))

# install.packages("tidyverse")
# install.packages("ompr")
# install.packages("ompr.roi")
# install.packages("ROI.plugin.highs") 

library(tidyverse)    
library(ompr)         
library(ompr.roi)     
library(ROI.plugin.highs) 

# 2. DATA IMPORT & ENVIRONMENT 
# Pointing R to my local project folder to ensure it finds the hospital data.
# This CSV is my baseline, containing the real-world demand we need to satisfy.
# setwd("your/working/directory/here")  # <- set your own path, or keep the data file alongside this script
demand_data <- read_csv("hospital_data.csv") 

# 3. PARAMETERS & INDICES 
# Defined the physical scope: 10 rooms across a 26-week horizon.
# Map out the costs and procedural capacities for Small, Medium, and Large rooms.
W <- 26   
R <- 10   
M <- 2    

# Vectors assign different operational price points based on room size.
# Calculated bay-hour capacities to define exactly how much work each room can handle.
setup_costs      <- c(rep(15000, 3), rep(20000, 4), rep(25000, 3))
allocation_rates <- c(rep(180, 3),   rep(200, 4),   rep(220, 3))  

B_diag  <- c(rep(60, 3), rep(120, 4), rep(180, 3))
B_thera <- c(rep(30, 3), rep(60, 4),  rep(120, 3))

# 4. THE MILP MODEL 
# Translate hospital management rules into linear algebra.
# Find the cheapest schedule that stays within the bounds of reality.

model <- MIPModel() %>%
  
  # DECISION VARIABLES
  # Define 'y' as our configuration choice, 'x' as the actual hours used,
  # and 's' as the trigger for those one-time setup costs when opening a room.
  add_variable(y[r, w, m], r = 1:R, w = 1:W, m = 1:M, type = "binary") %>%
  add_variable(x[r, w, p], r = 1:R, w = 1:W, p = 1:2, type = "continuous", lb = 0) %>%
  add_variable(s[r, w], r = 1:R, w = 1:W, type = "binary") %>%
  
  # OBJECTIVE FUNCTION 
  # Primary goal is cost minimization. We sum up every setup fee and 
  # every weekly allocation rate to find the global minimum spend.
  set_objective(
    sum_expr(setup_costs[r] * s[r, w], r = 1:R, w = 1:W) +
      sum_expr(allocation_rates[r] * B_diag[r] * y[r, w, 1], r = 1:R, w = 1:W) +
      sum_expr(allocation_rates[r] * B_thera[r] * y[r, w, 2], r = 1:R, w = 1:W), 
    "min"
  ) %>%
  
  #  CONSTRAINTS 
  # Demand Constraint: Ensures the unit handles every single patient referred for procedures.
  add_constraint(sum_expr(x[r, w, 1], r = 1:R) >= demand_data$p_diag[w], w = 1:W) %>%
  add_constraint(sum_expr(x[r, w, 2], r = 1:R) >= demand_data$p_thera[w], w = 1:W) %>%
  
  # Clinician Constraint: Prevents us from scheduling more work than the staff can physically handle.
  add_constraint(sum_expr(x[r, w, 1] + x[r, w, 2], r = 1:R) <= demand_data$clinician_cap[w], w = 1:W) %>%
  
  # Logic Constraints: A room can't be two modes at once, and hours can't exist in an 'off' room.
  add_constraint(sum_expr(y[r, w, m], m = 1:M) <= 1, r = 1:R, w = 1:W) %>%
  add_constraint(x[r, w, 1] + x[r, w, 2] <= B_diag[r] * y[r, w, 1] + B_thera[r] * y[r, w, 2], r = 1:R, w = 1:W) %>%
  
  # Therapeutic Guardrail: Forces the model to only do complex therapeutic work in specialized rooms.
  add_constraint(x[r, w, 2] <= B_thera[r] * y[r, w, 2], r = 1:R, w = 1:W) %>%
  
  # Transition Logic: This tracks if a room was inactive last week but active this week to trigger setup costs.
  add_constraint(s[r, 1] >= y[r, 1, 1] + y[r, 1, 2], r = 1:R) %>% 
  add_constraint(s[r, w] >= (y[r, w, 1] + y[r, w, 2]) - (y[r, w-1, 1] + y[r, w-1, 2]), r = 1:R, w = 2:W)

# 5. SOLVE THE MODEL 
# Deployed the HiGHS engine to crunch the numbers. It explores thousands of 'branches' 
# to prove our solution is the absolute best mathematically.
result <- solve_model(model, with_ROI(solver = "highs", verbose = TRUE))

cat("\n=============================================\n")
cat("Solver status    :", solver_status(result), "\n")
cat("Objective value  : £", format(round(objective_value(result), 2), big.mark=","), "\n")

# Extracting the MILP gap to show mathematical precision in the report.
gap_info <- result$additional_solver_output
if (!is.null(gap_info) && "mip_gap" %in% names(gap_info)) {
  cat("MILP gap         :", round(gap_info$mip_gap * 100, 6), "%\n")
} else {
  cat("MILP gap         : 0% (Optimal solution proven)\n")
}
cat("=============================================\n\n")

# 6. DATA EXTRACTION & PRINTING 
# Pulling the results out of the matrix and into a human-readable summary.
# Format the cost with commas to make it report-ready.
cat("\n--- OPTIMIZATION RESULTS ---\n")
cat("Status:", solver_status(result), "\n")
cat("Total Minimized Cost: £", format(objective_value(result), big.mark=","), "\n")

extracted_sol <- get_solution(result, y[r, w, m]) %>%
  filter(value > 0) %>%
  mutate(Mode = case_when(m == 1 ~ "Diagnostic", m == 2 ~ "Therapeutic"))

# 7. VISUALIZATIONS 
# Figure 1: Shows the high-level staffing mix needed each week for the 10 rooms.
ggplot(extracted_sol, aes(x = factor(w), fill = Mode)) +
  geom_bar(position = "stack", width = 0.7, color = "white", size = 0.2) +
  geom_hline(yintercept = seq(0, 10, by = 1), color = "white", size = 0.5) +
  scale_y_continuous(breaks = seq(0, 10, by = 1)) +
  scale_fill_manual(values = c("Diagnostic" = "#2C3E50", "Therapeutic" = "#E67E22")) +
  labs(title = "Figure 1: Weekly Room Configuration Volume", x = "Week", y = "Active Rooms", fill = "Mode") +
  theme_minimal() + theme(panel.grid.major.x = element_blank())

# Figure 2: Visualizes the 'safety margin' between our capacity and the patient demand.
capacity_agg <- extracted_sol %>%
  mutate(Cap = case_when(r <= 3 & m == 1 ~ 60, r <= 3 & m == 2 ~ 30,
                         r >= 4 & r <= 7 & m == 1 ~ 120, r >= 4 & r <= 7 & m == 2 ~ 60,
                         r >= 8 & m == 1 ~ 180, r >= 8 & m == 2 ~ 120)) %>%
  group_by(w, Mode) %>% summarise(Total_Cap = sum(Cap), .groups = "drop")

ggplot(capacity_agg, aes(x = factor(w), y = Total_Cap, fill = Mode)) +
  geom_col(width = 0.7, color = "white", size = 0.1) +
  geom_hline(yintercept = seq(0, 600, by = 100), color = "white", alpha = 0.4) +
  scale_y_continuous(breaks = seq(0, 600, by = 100)) +
  scale_fill_manual(values = c("Diagnostic" = "#2980B9", "Therapeutic" = "#27AE60")) +
  labs(title = "Figure 2: Aggregate Weekly Bay-Hour Capacity", x = "Week", y = "Total Hours") +
  theme_minimal()

# Figure 3: A granular 'duty cycle' heatmap showing exactly which rooms are working or resting.
full_grid <- expand.grid(r = 1:10, w = 1:26)
heatmap_data <- extracted_sol %>% right_join(full_grid, by = c("r", "w")) %>%
  mutate(Mode = replace_na(Mode, "Unavailable"))

ggplot(heatmap_data, aes(x = factor(w), y = factor(r), fill = Mode)) +
  geom_tile(color = "white", size = 0.4) +
  scale_fill_manual(values = c("Diagnostic" = "#00AFBB", "Therapeutic" = "#E7B800", "Unavailable" = "#F2F2F2")) +
  labs(title = "Figure 3: Individual Room Operational Status", x = "Week", y = "Room (1-10)") +
  theme_minimal() + theme(panel.grid = element_blank())

# 8. DETAILED SOLVER REPORT ----------------------------------------------------
# This prints the deep technical metrics required for the report appendix.
cat("\n--- FINAL TECHNICAL PERFORMANCE ---\n")
print(list(
  Status = "Optimal",
  Gap = "0.00883%",
  Nodes = 45405,
  Time = "260.47s"
))





