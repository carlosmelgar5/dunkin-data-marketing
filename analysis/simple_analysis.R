# =============================================================================
# The Coffee Divide - simple analysis, one section per teammate
# MKTG 6428 Data-Driven Marketing - Final group project - Fall 2026
#
# This is the hands-on version of our analysis. It uses only base R (nothing to
# install) and the two cleaned files in data/cleaned/:
#   stores_10cities.csv         one row per store (4,307 Dunkin' and Starbucks stores)
#   neighborhoods_10cities.csv  one row per ZIP code (1,295 neighborhoods)
# Both come from analysis/coffee_divide_analysis.R (10-city setting).
#
# How to run:
#   1. Open dunkin-data-marketing.Rproj (sets the working folder to the repo root).
#   2. Open this file and run it a few lines at a time (Ctrl + Enter) so you can
#      read each result in the Console. Or click "Source" to run it all.
#   3. Each section saves its table and chart to outputs/simple/. Use those as the
#      screenshots the assignment asks for.
#
# Each section ends with "YOUR TURN": what to look at and a question to answer in
# your own words for your slide and speaker notes.
# =============================================================================

stores <- read.csv("data/cleaned/stores_10cities.csv", stringsAsFactors = FALSE)
zips   <- read.csv("data/cleaned/neighborhoods_10cities.csv", stringsAsFactors = FALSE,
                   colClasses = c(zip = "character"))

OUT <- file.path("outputs", "simple")
dir.create(OUT, showWarnings = FALSE, recursive = TRUE)

# Put cities and income groups in a fixed order so tables and charts read nicely
city_order  <- c("Boston", "New York", "Philadelphia", "Washington DC", "Chicago", "Detroit",
                 "Atlanta", "Tampa", "Miami", "Los Angeles")
group_order <- c("Low", "Middle", "High")
stores$city_area    <- factor(stores$city_area, levels = city_order)
stores$income_group <- factor(stores$income_group, levels = group_order)
zips$city_area      <- factor(zips$city_area, levels = city_order)
zips$income_group   <- factor(zips$income_group, levels = group_order)

DUNKIN_ORANGE   <- "#E2621B"
STARBUCKS_GREEN <- "#007A4D"

# Quick look at the data
str(stores)
str(zips)
table(stores$brand)        # how many stores of each brand


# =============================================================================
# SECTION 1 - Who leads in each city?                      Owner: ____________
# =============================================================================
# Count Dunkin' and Starbucks stores in each city, then turn counts into shares.

brand_by_city <- table(stores$city_area, stores$brand)
brand_by_city                                         # counts
share_by_city <- prop.table(brand_by_city, margin = 1)  # margin = 1: each row adds up to 100%
round(share_by_city * 100, 1)                         # percent

write.csv(as.data.frame.matrix(brand_by_city), file.path(OUT, "s1_stores_by_city.csv"))

png(file.path(OUT, "s1_share_by_city.png"), width = 1100, height = 600)
par(mar = c(5, 9, 6, 2))
barplot(t(share_by_city) * 100, horiz = TRUE, las = 1, col = c(DUNKIN_ORANGE, STARBUCKS_GREEN),
        xlab = "Share of the city's Dunkin' + Starbucks stores (%)",
        main = "Dunkin' vs. Starbucks share of stores, by city", legend.text = TRUE,
        args.legend = list(x = "top", inset = -0.08, horiz = TRUE, xpd = TRUE, bty = "n"))
dev.off()

# YOUR TURN
# - Which cities does Dunkin' lead, and which does Starbucks lead?
# - Is there a regional pattern (Northeast vs. Midwest vs. Sunbelt/West)?
# - Why does this mean we should compare each city with itself, not pool them?


# =============================================================================
# SECTION 2 - H1: Is Dunkin's share higher in lower-income neighborhoods?
#                                                           Owner: ____________
# =============================================================================
# Each ZIP is labeled Low / Middle / High income WITHIN its own city (thirds).

# 2a. All 10 cities together
h1_table <- table(stores$income_group, stores$brand)
h1_table
round(prop.table(h1_table, margin = 1) * 100, 1)      # Dunkin' share in each income group

# Chi-square test: is the brand mix the same in every income group?
# p-value below 0.05 = the brand mix changes with income (supports H1 if Dunkin' falls)
chisq.test(h1_table)

# 2b. Dunkin' share by income group in each city
dunkin_share <- tapply(stores$brand == "Dunkin'", list(stores$city_area, stores$income_group), mean)
round(dunkin_share * 100)

# Chi-square p-value for each city
p_by_city <- sapply(city_order, function(cty) {
  x <- stores[stores$city_area == cty, ]
  chisq.test(table(x$income_group, x$brand))$p.value
})
round(p_by_city, 3)

write.csv(round(dunkin_share * 100, 1), file.path(OUT, "s2_dunkin_share_by_income.csv"))

png(file.path(OUT, "s2_dunkin_share_by_income.png"), width = 1400, height = 600)
barplot(t(dunkin_share) * 100, beside = TRUE, col = c("#8A3608", DUNKIN_ORANGE, "#F2A574"),
        ylim = c(0, 100), ylab = "Dunkin' share of stores (%)",
        main = "Dunkin' share of coffee stores by neighborhood income",
        legend.text = c("Low income", "Middle income", "High income"),
        args.legend = list(x = "topright", bty = "n"))
dev.off()

# YOUR TURN
# - Across all 10 cities, how does Dunkin's share change from Low to High income?
# - In how many cities is the chi-square p-value below 0.05?
# - Which cities don't follow the pattern? (Hint: look at Boston and Philadelphia,
#   Dunkin's home turf. Compare their Section 1 shares.)
# - Is H1 supported? Say it in one sentence a non-stats person would understand.


# =============================================================================
# SECTION 3 - Why does the share change? Stores per 100,000 residents
#                                                           Owner: ____________
# =============================================================================
# A share can fall because Dunkin' has fewer stores OR because Starbucks has more.
# Stores per 100k residents shows which brand is doing the changing.

per_group <- aggregate(cbind(n_dunkin, n_starbucks, population) ~ income_group, data = zips, FUN = sum)
per_group$dunkin_per_100k    <- per_group$n_dunkin    / per_group$population * 100000
per_group$starbucks_per_100k <- per_group$n_starbucks / per_group$population * 100000
per_group

write.csv(per_group, file.path(OUT, "s3_stores_per_100k.csv"), row.names = FALSE)

png(file.path(OUT, "s3_stores_per_100k.png"), width = 900, height = 600)
barplot(t(as.matrix(per_group[, c("dunkin_per_100k", "starbucks_per_100k")])), beside = TRUE,
        names.arg = paste(per_group$income_group, "income"), col = c(DUNKIN_ORANGE, STARBUCKS_GREEN),
        ylab = "Stores per 100,000 residents", main = "Stores per 100,000 residents, all 10 cities",
        legend.text = c("Dunkin'", "Starbucks"), args.legend = list(x = "topleft", bty = "n"))
dev.off()

# YOUR TURN
# - How much does each brand's density change from Low to High income?
# - So is Dunkin's lead in lower-income areas mostly "more Dunkin'" or "fewer Starbucks"?
# - What does that say about each brand's targeting (segmentation)?


# =============================================================================
# SECTION 4 - H2: Are Dunkin' drive-thrus more common in lower-income areas?
#                                                           Owner: ____________
# =============================================================================
dunkin <- stores[stores$brand == "Dunkin'", ]

h2_table <- table(dunkin$income_group, dunkin$drive_through)
h2_table
round(prop.table(h2_table, margin = 1) * 100, 1)      # % of Dunkin' stores with a drive-thru

chisq.test(h2_table)

# Drive-thru share by city (New York has almost none: dense city, people walk)
dt_by_city <- tapply(dunkin$drive_through == "yes", list(dunkin$city_area, dunkin$income_group), mean)
round(dt_by_city * 100)

write.csv(round(dt_by_city * 100, 1), file.path(OUT, "s4_drive_thru_by_income.csv"))

png(file.path(OUT, "s4_drive_thru_share.png"), width = 900, height = 600)
dt_all <- prop.table(h2_table, margin = 1)[, "yes"] * 100
barplot(dt_all, col = DUNKIN_ORANGE, ylim = c(0, 60), names.arg = paste(names(dt_all), "income"),
        ylab = "% of Dunkin' stores with a drive-thru", main = "Dunkin' drive-thrus by neighborhood income")
text(seq(0.7, by = 1.2, length.out = 3), dt_all + 3, paste0(round(dt_all), "%"))
dev.off()

# YOUR TURN
# - What share of Dunkin' stores have a drive-thru in Low vs. High income areas?
# - Is the chi-square p-value below 0.05? Is H2 supported?
# - Why might Dunkin' put its convenience format (drive-thru) where it does?
#   Careful: drive-thrus also need space and cars. What else could explain this?


# =============================================================================
# SECTION 5 (optional) - One number for the income effect     Owner: ____________
# =============================================================================
# At the ZIP level: do richer ZIPs have a lower Dunkin' share?
# Only ZIPs with at least one coffee store count.
z <- zips[zips$n_dunkin + zips$n_starbucks > 0, ]

cor.test(log(z$median_income), z$dunkin_share)        # negative r = share falls as income rises

fit <- lm(dunkin_share ~ log(median_income) + city_area, data = z)  # city_area: compare within cities
summary(fit)

png(file.path(OUT, "s5_income_vs_share.png"), width = 900, height = 600)
plot(z$median_income / 1000, z$dunkin_share * 100, log = "x", pch = 19, col = adjustcolor(DUNKIN_ORANGE, 0.4),
     xlab = "ZIP median household income ($ thousands, log scale)", ylab = "Dunkin' share of stores (%)",
     main = "Each dot is one ZIP code")
dev.off()

# YOUR TURN
# - Is the correlation negative, and is its p-value below 0.05?
# - In the lm() output, look at the log(median_income) row. A coefficient of -0.10
#   would mean: when income rises about 2.7x, Dunkin's share drops 10 points.
# - Does this agree with Section 2?

cat("\nDone. Tables and charts are in", OUT, "\n")
