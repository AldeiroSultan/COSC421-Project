# 14_extra_analysis.R
# Extra analysis for the report and the talk. It does not change any earlier result.
#
#   A. Five centrality measures on the country network, and how much they agree.
#   B. Attack curves: random failure, highest degree first, highest betweenness
#      first (both recalculated after every removal).
#   C. Two random baselines for each corridor: the same number of random CABLES,
#      and the same number of random EDGES. Both count "4+ cables" the same way
#      as vulnerable_countries.csv (international cables only).
#   D. A drawing of the network itself.
#
# Input:  data/processed/network.rds, data/processed/corridor_cables.csv,
#         results/corridor_failure.csv, results/corridor_cutoff.csv
# Output: results/centrality_top10.csv, results/centrality_correlation.csv,
#         results/attack_curves.csv, results/attack_removed.csv,
#         results/random_null_cables_vs_edges.csv,
#         figures/attack_curves.png, figures/network_layout.png

source("R/00_setup.R")
source("R/helpers.R")

g_multi <- readRDS(file.path(dir_processed, "network.rds"))
g <- simplify(g_multi)
n_start <- vcount(g)
baseline_outside <- cut_off_countries(g)

# ---- A. Centrality measures --------------------------------------------------
comp <- components(g)
g_giant <- induced_subgraph(g, which(comp$membership == which.max(comp$csize)))
closeness_giant <- closeness(g_giant, normalized = TRUE)

cent <- tibble(
  country = V(g)$name,
  degree = as.numeric(degree(g)),
  betweenness = betweenness(g, normalized = TRUE),
  closeness = unname(closeness_giant[V(g)$name]),   # NA outside the giant component
  eigenvector = eigen_centrality(g)$vector,
  pagerank = page_rank(g)$vector
)
measures <- c("degree", "betweenness", "closeness", "eigenvector", "pagerank")

top10 <- bind_rows(lapply(measures, function(m) {
  cent |>
    filter(!is.na(.data[[m]])) |>
    arrange(desc(.data[[m]]), country) |>
    slice_head(n = 10) |>
    transmute(measure = m, rank = row_number(), country, value = .data[[m]])
}))
write_csv(top10, file.path(dir_results, "centrality_top10.csv"))

cor_tbl <- as_tibble(cor(cent[measures], method = "spearman",
                         use = "pairwise.complete.obs"), rownames = "measure")
overlap <- vapply(measures, function(m) {
  length(intersect(top10$country[top10$measure == m],
                   top10$country[top10$measure == "betweenness"]))
}, numeric(1))
cor_tbl$top10_overlap_with_betweenness <- unname(overlap)
write_csv(cor_tbl, file.path(dir_results, "centrality_correlation.csv"))

message("A. Spearman rank correlation between measures:")
print(as.data.frame(cor_tbl), digits = 3)

# ---- B. Attack curves --------------------------------------------------------
n_steps <- 40
n_random_runs <- 100

top_degree_country <- function(graph) {
  scores <- tibble(country = V(graph)$name, degree = degree(graph)) |>
    arrange(desc(degree), country)
  scores$country[1]
}

run_attack <- function(pick_fun, label) {
  gw <- g
  share <- numeric(n_steps + 1)
  share[1] <- giant_size(gw) / n_start
  removed <- character(n_steps)
  for (i in seq_len(n_steps)) {
    target <- pick_fun(gw)
    gw <- delete_vertices(gw, target)
    removed[i] <- target
    share[i + 1] <- giant_size(gw) / n_start
  }
  list(curve = tibble(method = label, step = 0:n_steps, giant_share = share, giant_share_sd = NA_real_),
       removed = tibble(method = label, step = seq_len(n_steps), country = removed))
}

set.seed(421)
att_btw <- run_attack(top_betweenness_country, "Highest betweenness")
att_deg <- run_attack(top_degree_country, "Highest degree")

random_runs <- replicate(n_random_runs, {
  order <- sample(V(g)$name)
  gw <- g
  out <- numeric(n_steps + 1)
  out[1] <- giant_size(gw) / n_start
  for (i in seq_len(n_steps)) {
    gw <- delete_vertices(gw, order[i])
    out[i + 1] <- giant_size(gw) / n_start
  }
  out
})
att_rand <- tibble(method = "Random", step = 0:n_steps,
                   giant_share = rowMeans(random_runs),
                   giant_share_sd = apply(random_runs, 1, sd))

curves <- bind_rows(att_btw$curve, att_deg$curve, att_rand)
write_csv(curves, file.path(dir_results, "attack_curves.csv"))
write_csv(bind_rows(att_btw$removed, att_deg$removed),
          file.path(dir_results, "attack_removed.csv"))

message("B. Giant component share after 10, 20, 40 removals:")
print(curves |> filter(step %in% c(10, 20, 40)) |>
        mutate(giant_share = round(giant_share, 3)) |>
        select(method, step, giant_share) |>
        pivot_wider(names_from = step, values_from = giant_share), n = Inf)

method_cols <- c("Highest betweenness" = "#1B6CA8", "Highest degree" = "#C4572B", "Random" = "#6B7B86")
p_att <- ggplot(curves, aes(step, giant_share, colour = method, fill = method)) +
  geom_ribbon(data = filter(curves, method == "Random"),
              aes(ymin = pmax(giant_share - giant_share_sd, 0),
                  ymax = pmin(giant_share + giant_share_sd, 1)),
              alpha = 0.2, colour = NA) +
  geom_line(linewidth = 0.9) +
  scale_colour_manual(values = method_cols, name = NULL) +
  scale_fill_manual(values = method_cols, guide = "none") +
  scale_y_continuous(limits = c(0, 1), labels = scales::percent) +
  labs(x = "Countries removed", y = "Giant component, share of all countries",
       title = "Random failure barely hurts, targeted failure does",
       subtitle = paste0("Degree and betweenness are recalculated after every removal.\n",
                         "Random shows the mean and one standard deviation of ", n_random_runs, " runs."),
       caption = "Source: TeleGeography Submarine Cable Map (snapshot 4 Nov 2026); project simulations.") +
  report_theme()
ggsave(file.path(dir_figures, "attack_curves.png"), p_att, width = 9, height = 5.2, dpi = 300)

# ---- C. Random baselines, cables versus edges --------------------------------
edge_tbl <- as_data_frame(g_multi, what = "edges")
cable_pool <- unique(edge_tbl$cable_id)
n_edges_all <- nrow(edge_tbl)

# International cables per country, the same definition as vulnerable_countries.csv.
intl <- bind_rows(transmute(edge_tbl, country = from, cable_id),
                  transmute(edge_tbl, country = to, cable_id)) |>
  distinct() |> count(country, name = "n_intl")
many4 <- intl$country[intl$n_intl >= 4]

corr_cables <- read_csv(file.path(dir_processed, "corridor_cables.csv"), show_col_types = FALSE)
corridor_sets <- c(split(corr_cables$cable_id, corr_cables$corridor),
                   list(all_corridors = unique(corr_cables$cable_id)))
corridor_sets <- corridor_sets[c("red_sea", "taiwan", "tonga", "all_corridors")]

corr_fail <- read_csv(file.path(dir_results, "corridor_failure.csv"), show_col_types = FALSE)
corr_cut  <- read_csv(file.path(dir_results, "corridor_cutoff.csv"), show_col_types = FALSE)

simulate_removal <- function(edge_idx) {
  gw <- delete_edges(g_multi, edge_idx)
  cut <- cut_off_countries(gw, ignore = baseline_outside)
  c(giant_share = giant_size(gw) / n_start, cut_off = length(cut),
    cut4 = sum(cut %in% many4), edges = length(edge_idx))
}

n_null <- 200
set.seed(421)
null_rows <- list()
for (nm in names(corridor_sets)) {
  sel <- intersect(corridor_sets[[nm]], cable_pool)   # corridor cables that carry edges
  k <- length(sel)
  e_idx <- which(edge_tbl$cable_id %in% sel)
  real <- simulate_removal(e_idx)
  cut_real <- corr_cut$country[corr_cut$corridor == nm]
  stopifnot(abs(real["giant_share"] - corr_fail$giant_share[corr_fail$corridor == nm]) < 1e-9)

  runs_cab <- replicate(n_null, simulate_removal(
    which(edge_tbl$cable_id %in% sample(cable_pool, k))))
  runs_edg <- replicate(n_null, simulate_removal(sample.int(n_edges_all, length(e_idx))))

  summarise_runs <- function(type, runs, size) tibble(
    corridor = nm, type = type, size = size,
    giant_share_mean = mean(runs["giant_share", ]),
    giant_share_min = min(runs["giant_share", ]),
    giant_share_max = max(runs["giant_share", ]),
    cut_off_mean = mean(runs["cut_off", ]), cut_off_max = max(runs["cut_off", ]),
    cut4_mean = mean(runs["cut4", ]), cut4_max = max(runs["cut4", ]),
    edges_mean = mean(runs["edges", ]))
  null_rows[[nm]] <- bind_rows(
    tibble(corridor = nm, type = "corridor", size = k,
           giant_share_mean = real["giant_share"], giant_share_min = real["giant_share"],
           giant_share_max = real["giant_share"], cut_off_mean = real["cut_off"],
           cut_off_max = real["cut_off"], cut4_mean = real["cut4"], cut4_max = real["cut4"],
           edges_mean = real["edges"]),
    summarise_runs("random_cables", runs_cab, k),
    summarise_runs("random_edges", runs_edg, length(e_idx)))
}
null_tbl <- bind_rows(null_rows)
write_csv(null_tbl, file.path(dir_results, "random_null_cables_vs_edges.csv"))

message("C. Corridor against random baselines (", n_null, " runs each):")
print(as.data.frame(null_tbl |> mutate(across(where(is.numeric), ~ round(.x, 3)))), row.names = FALSE)
message("Cables in the pool: ", length(cable_pool), " of which corridor cables with edges: ",
        paste(names(corridor_sets), vapply(corridor_sets, function(s) length(intersect(s, cable_pool)), 1L), collapse = ", "))

# ---- D. Drawing of the network -----------------------------------------------
set.seed(421)
lay <- layout_with_fr(g_giant, niter = 1000)
nodes_xy <- tibble(country = V(g_giant)$name, x = lay[, 1], y = lay[, 2]) |>
  left_join(cent, by = "country")
ends_m <- ends(g_giant, E(g_giant), names = TRUE)
seg <- tibble(from = ends_m[, 1], to = ends_m[, 2]) |>
  left_join(select(nodes_xy, country, x, y), by = c("from" = "country")) |>
  left_join(select(nodes_xy, country, xend = x, yend = y), by = c("to" = "country"))

top_btw <- top10$country[top10$measure == "betweenness"]
corridor_cut <- unique(corr_cut$country)
nodes_xy <- nodes_xy |>
  mutate(group = case_when(
    country %in% corridor_cut ~ "Cut off by a corridor",
    country %in% top_btw ~ "Top 10 betweenness",
    TRUE ~ "Other"),
    group = factor(group, levels = c("Top 10 betweenness", "Cut off by a corridor", "Other")))

# Small label spreader (no extra package): start each label just above its node,
# then push overlapping label boxes apart until they stop colliding.
lab <- nodes_xy |> filter(group != "Other") |> arrange(desc(degree)) |>
  mutate(lx = x, ly = y + 0.035 * diff(range(nodes_xy$y)))
bw <- 0.0135 * diff(range(nodes_xy$x))   # width of one character, with some margin
bh <- 0.045 * diff(range(nodes_xy$y))    # height of one line, with some margin
for (iter in 1:400) {
  moved <- FALSE
  for (i in seq_len(nrow(lab) - 1)) for (j in (i + 1):nrow(lab)) {
    dx <- lab$lx[j] - lab$lx[i]; dy <- lab$ly[j] - lab$ly[i]
    wx <- bw * (nchar(lab$country[i]) + nchar(lab$country[j])) / 2
    if (abs(dx) < wx && abs(dy) < bh) {
      push <- (bh - abs(dy)) / 2 + 0.1 * bh
      s <- if (dy >= 0) 1 else -1
      lab$ly[j] <- lab$ly[j] + s * push; lab$ly[i] <- lab$ly[i] - s * push
      moved <- TRUE
    }
  }
  if (!moved) break
}

p_net <- ggplot() +
  geom_segment(data = seg, aes(x, y, xend = xend, yend = yend),
               colour = "#5F7280", alpha = 0.22, linewidth = 0.25) +
  geom_point(data = filter(nodes_xy, group == "Other"),
             aes(x, y, size = degree), colour = "#B7C2CA", alpha = 0.9) +
  geom_point(data = filter(nodes_xy, group != "Other"),
             aes(x, y, size = degree, colour = group)) +
  geom_segment(data = lab, aes(x = x, y = y, xend = lx, yend = ly, colour = group),
               linewidth = 0.3, show.legend = FALSE) +
  geom_text(data = lab, aes(lx, ly, label = country, colour = group),
            size = 3.2, fontface = "bold", show.legend = FALSE) +
  scale_colour_manual(values = c("Top 10 betweenness" = "#1B6CA8", "Cut off by a corridor" = "#C4572B"),
                      name = NULL) +
  scale_size_continuous(range = c(1, 6), name = "Degree") +
  labs(title = "The country network: a dense core and a thin rim",
       subtitle = "Each node is a country and each line joins two countries that share a cable.\nThe layout is force-directed, so position does not show geography.",
       caption = paste0("Giant component only (", vcount(g_giant), " of ", n_start,
                        " countries). Source: TeleGeography Submarine Cable Map (snapshot 4 Nov 2026).")) +
  report_theme() +
  theme(axis.text = element_blank(), axis.title = element_blank(), panel.grid = element_blank())
ggsave(file.path(dir_figures, "network_layout.png"), p_net, width = 11, height = 8, dpi = 300)

message("Done. Wrote results/centrality_*.csv, attack_*.csv, random_null_cables_vs_edges.csv and two figures.")
