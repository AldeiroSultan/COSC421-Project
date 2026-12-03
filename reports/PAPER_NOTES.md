# Paper notes (not part of the paper, do not upload to Overleaf)

The paper is in `reports/overleaf/`. Upload that folder to Overleaf (zip it, then New Project, Upload Project). Search for `TODO` in `main.tex` to find everything that still needs a person.

## How strong is the "new" claim?

What we can say is that we did not find a study doing this. We cannot say it has never been done. We ran four quick web searches and read two papers. Before submitting, search Google Scholar and IEEE Xplore for "submarine cable" with "correlated failure", "shared risk", "corridor", "regional disaster", "network robustness", "country-level" and "Red Sea". If something close appears, change the wording to say how ours differs.

## What is and is not new

1. Not new: building the cable network from public data, using countries as nodes, and removing high-betweenness nodes. Zhang et al. (2022) did the country-level, betweenness-based version. Do not claim this.
2. Not new: modeling several cables lost together. **Franken et al. (2022, IJCIP) already do this for each country**, using a multigraph of countries and territories, and removing each country's top 1, 2 or 3 cables by bandwidth. They cite the 2006 Taiwan and 2008 Egypt incidents as the reason. An earlier version of this file and of the paper said no study models several cables lost at once. That was wrong, and the paper no longer says it. Franken et al. also weight cables by bandwidth and include land cables, which we do not.
3. Not new in general: geographically correlated failures in fiber networks (Neumayer, Zussman, Cohen and Modiano, 2011) and adding links to improve robustness (Schneider et al., 2011). Do not claim the ideas.
4. What we can argue is new, and what separates us from Franken et al.: (a) failures chosen by place, meaning every cable through a real corridor, not each country's biggest cables; (b) measuring the whole network (giant component, components), not each country's remaining bandwidth; (c) comparing corridor failure with targeted node removal in the same units; (d) counting which countries are exposed in several scenarios; (e) testing new cables against the same corridors; (f) checking the Red Sea scenario against a documented event. Each piece exists somewhere. We found no study that combines them.
5. Say Franken et al. are the closest study, in the first paragraph of the introduction or in Related Work, before a reviewer does.

## Things a reviewer will ask about

- Only one country (Tonga) is cut off in more than one scenario, so the "multiple scenarios" claim is thin. Report it honestly and discuss why. Do not oversell it.
- The corridors are worst cases (every cable touching the box), so the Red Sea scenario will probably over-predict the 2024 event, where a few cables were cut. Say this in the validation section.
- Sources disagree on the cause of the 2024 cuts (a ship anchor after the Rubymar was hit, or unclear). The paper only needs "several cables were cut at once". Avoid stating a cause.
- The 2006 Taiwan and 2022 Tonga details, and the "most traffic travels by cable" statistic, still need citations.
- The 2024 validation list is manual. Cloudflare Radar saw impacts in some countries, and early reports on the February event noted limited visible impact in some data. Read the primary posts before writing the reference list.

## References still to verify

Read in full or against the source page: Zhang et al. (2022), Franken et al. (2022), Yeo et al. (2026). Confirmed against search results that agreed on authors, venue and pages: Neumayer et al. (2011), Bischof et al. (2018), Albert et al. (2000), Cohen et al. (2000), Schneider et al. (2011), Xie and Wang (2023), and the Kentik, Cloudflare and Al Jazeera pages. Entries with a `VERIFY` note in `references.bib` were not confirmed: Neumayer, Efrat and Modiano (2010), Nautilus, Omer et al. (2009), Holme et al. (2002) co-authors, Beygelzimer et al. (2005, written from memory), and the Chinese-language vulnerability study (authors and journal unknown). Only the abstracts of Zhang et al., Xie and Wang, and Neumayer et al. were read, so claims about what those papers do not do are limited to what their abstracts say. Read them before submitting.

## Facts in Related Work worth re-checking

- Red Sea, 24 February 2024: Kentik says Seacom and AAE-1 failed about five minutes apart and EIG was already down from a December cut. Cloudflare says Radar saw no loss of traffic in the East African countries reported affected. Kentik says IODA showed drops in Tanzania, Kenya, Uganda and Mozambique. Use all three in the validation section (MF-0013). Kentik also saw Vietnam's VNPT lose routes, and Vietnam is the one country our combined corridor run cuts off.
- Taiwan 2006: the paper only says several cables were lost and Asia was disrupted. The cable and cut counts found online (eight cables, 18 cuts) were not checked against a primary source, so they are not in the paper.

## Numbers in the paper

All numbers were copied by hand from `results/` and `data/processed/` on 2026-11-17. If a script is rerun with different data, check the tables again. MF-0017 can later replace this with an Rmd that reads the numbers directly.

## Update 2026-12-02

- main.tex and related-work.tex were rewritten in plainer wording. The validation, protection and fair comparison sections now have numbers.
- New script R/13_fair_comparison.R writes results/fair_comparison.csv and results/random_edge_null.csv. The numbers in Tables tab:compare and tab:null come from them.
- Finding to say out loud in the talk: by giant component size alone, the Red Sea corridor looks like losing 1,290 random links (94.6 percent against a random mean of 95.4). The difference is who is cut off. The corridor isolates four countries with 4 or more cables, and the random runs average 0.34.
- Validation is weak: 3 matches, 5 misses and 4 false alarms against 8 reported countries. The paper says so.
- Still open: Springer LNCS format (14 pages), the title (main.tex still has the old one), the VERIFY entries in references.bib, and a LaTeX compile check (no compiler on this machine, so compile in Overleaf).
