# 13_fair_comparison.R
# Owner: Sultan
# Two checks for the comparison of targeted and corridor failure.
#  1. Run targeted removal for 40 steps (not 20) and match each corridor to the
#     step that removes the same number of cable-level links.
#  2. Remove the same number of random links as each corridor, 200 times, to see
#     how much of the giant component a corridor takes out compared with chance.
# Writes results/fair_comparison.csv and results/random_edge_null.csv.
source("R/00_setup.R")
source("R/helpers.R")

g <- readRDS(file.path(dir_processed, "network.rds"))
corridor_failure <- read_csv(file.path(dir_results, "corridor_failure.csv"), show_col_types = FALSE)
node_metrics <- read_csv(file.path(dir_results, "baseline_node_metrics.csv"), show_col_types = FALSE)
n_start <- vcount(g)
m_start <- ecount(g)
n_steps <- 40

# Targeted removal, same rule as script 05 (betweenness on the simplified graph).
work <- g
targeted <- vector("list", n_steps)
for (i in seq_len(n_steps)) {
  country <- top_betweenness_country(simplify(work))
  work <- delete_vertices(work, country)
  targeted[[i]] <- tibble(step = i, removed = country,
                          edges_removed = m_start - ecount(work),
                          giant_share = giant_size(work) / n_start)
}
targeted <- bind_rows(targeted) |>
  add_row(step = 0, removed = NA_character_, edges_removed = 0,
          giant_share = giant_size(g) / n_start, .before = 1)

# Match each corridor to the targeted step with the closest number of links.
fair <- corridor_failure |>
  rowwise() |>
  mutate(share_of_links = edges_removed / m_start,
         targeted_step = targeted$step[which.min(abs(targeted$edges_removed - edges_removed))],
         targeted_edges_removed = targeted$edges_removed[targeted$step == targeted_step],
         targeted_giant_share = targeted$giant_share[targeted$step == targeted_step]) |>
  ungroup() |>
  select(corridor, edges_removed, share_of_links, corridor_giant_share = giant_share,
         targeted_step, targeted_edges_removed, targeted_giant_share)
write_csv(fair, file.path(dir_results, "fair_comparison.csv"))

# Null model: delete the same number of random cable-level links.
set.seed(421)
null <- lapply(seq_len(nrow(corridor_failure)), function(i) {
  k <- corridor_failure$edges_removed[i]
  baseline_outside <- cut_off_countries(g)
  # Also count cut off countries that have 4 or more cables, which are the
  # ones a random loss of links rarely isolates.
  many_cables <- node_metrics$country[node_metrics$n_cables >= 4]
  runs <- replicate(200, {
    h <- delete_edges(g, sample(m_start, k))
    cut <- cut_off_countries(h, ignore = baseline_outside)
    c(giant_size(h) / n_start, length(cut), sum(cut %in% many_cables))
  })
  shares <- runs[1, ]
  tibble(corridor = corridor_failure$corridor[i], edges_removed = k,
         corridor_giant_share = corridor_failure$giant_share[i],
         random_mean = mean(shares), random_min = min(shares), random_max = max(shares),
         random_cut_off_mean = mean(runs[2, ]), random_cut_off_max = max(runs[2, ]),
         random_cut_off_4plus_mean = mean(runs[3, ]), random_cut_off_4plus_max = max(runs[3, ]))
}) |> bind_rows()
write_csv(null, file.path(dir_results, "random_edge_null.csv"))

print(fair)
print(null)
