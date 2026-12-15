# =============================================================================
# The Coffee Divide - simple analysis, one section per teammate
# MKTG 6428 Data-Driven Marketing - Final group project - Fall 2026
#
# This is the hands-on version of our analysis. It uses only base R (nothing to
# install) and the two cleaned files in data/cleaned/:
#   stores_10cities.csv         one row per store (4,307 Dunkin' and Starbucks stores)
#   neighborhoods_10cities.csv  one row per ZIP code (1,295 neighborhoods)
# Both are built from the raw files in data/raw/ by analysis/supplemental/coffee_divide_analysis.R.
# Section 6 also reads ZIP land area from the Census Gazetteer file in data/raw/census_gazetteer/.
#
# Class methods only (MKTG 6428):
#   - OLS regression for every test ("regression-first", Stats Foundation). A 0/1
#     outcome's mean is a share, so a regression coefficient = a difference in share.
#   - Post-hoc pairwise tests with the Bonferroni adjustment (multiple testing)
#   - Log-log regression = income elasticity (Elasticities lecture)
#   - k-means segmentation for targeting (STP lecture)
#
# How to run:
#   1. Open dunkin-data-marketing.Rproj (sets the working folder to the repo root).
#   2. Open this file and run it a few lines at a time (Ctrl + Enter) so you can
#      read each result in the Console. Or click "Source" to run it all.
#   3. Each section saves its table and chart to outputs/simple/. Use those as the
#      screenshots the assignment asks for.
#   4. Section 7 checks the results against the numbers on our slides. The last
#      line should say "N of N checks match".
#
# Each section ends with "YOUR TURN": what to look at and a question to answer in
# your own words for your slide and speaker notes.
# =============================================================================

stores <- read.csv("data/cleaned/stores_10cities.csv", stringsAsFactors = FALSE,
                   colClasses = c(zip_assigned = "character", postcode_raw = "character",
                                  store_ref = "character"))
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

# 0/1 outcome: 1 = Dunkin', 0 = Starbucks. Its average is Dunkin's share of stores.
stores$is_dunkin <- as.integer(stores$brand == "Dunkin'")
# Same income groups with Middle as the reference, for the post-hoc comparisons
stores$income_group_mid <- relevel(stores$income_group, ref = "Middle")
# Transit use of each store's neighborhood (share of workers who commute by transit)
stores$transit_share <- zips$transit_share[match(stores$zip_assigned, zips$zip)]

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

# 2a. Dunkin' share in each income group (the mean of the 0/1 outcome)
round(tapply(stores$is_dunkin, stores$income_group, mean) * 100, 1)

# 2b. Regression with a categorical predictor (Stats Foundation: "regression with 3 means").
# Low income is the reference group. city_area dummies compare each city with itself.
# income_groupMiddle / income_groupHigh = difference in Dunkin' share vs. Low income
# (0.10 = 10 percentage points), holding the city fixed.
h1 <- lm(is_dunkin ~ income_group + city_area, data = stores)
summary(h1)

# 2c. Post-hoc: test all 3 pairs, Bonferroni-adjusted (multiple testing problem).
# The High - Middle pair comes from the same model with Middle as the reference.
h1_mid <- lm(is_dunkin ~ income_group_mid + city_area, data = stores)
h1_pairs <- data.frame(
  comparison = c("Middle - Low", "High - Low", "High - Middle"),
  difference = c(coef(h1)["income_groupMiddle"], coef(h1)["income_groupHigh"],
                 coef(h1_mid)["income_group_midHigh"]),
  p_raw      = c(summary(h1)$coefficients["income_groupMiddle", 4],
                 summary(h1)$coefficients["income_groupHigh", 4],
                 summary(h1_mid)$coefficients["income_group_midHigh", 4]),
  row.names = NULL)
h1_pairs$p_bonferroni <- p.adjust(h1_pairs$p_raw, method = "bonferroni")
h1_pairs

# 2d. The same test in each city: High vs. Low income, Bonferroni across the 10 cities
h1_city <- do.call(rbind, lapply(city_order, function(cty) {
  x   <- stores[stores$city_area == cty, ]
  fit <- lm(is_dunkin ~ income_group, data = x)
  s   <- tapply(x$is_dunkin, x$income_group, mean)
  data.frame(city = cty, stores = nrow(x), low = unname(s["Low"]), middle = unname(s["Middle"]),
             high = unname(s["High"]), high_minus_low = unname(coef(fit)["income_groupHigh"]),
             p_raw = summary(fit)$coefficients["income_groupHigh", 4])
}))
h1_city$p_bonferroni <- p.adjust(h1_city$p_raw, method = "bonferroni")
h1_city

write.csv(h1_pairs, file.path(OUT, "s2_h1_regression_pairs.csv"), row.names = FALSE)
write.csv(h1_city, file.path(OUT, "s2_h1_by_city.csv"), row.names = FALSE)
write.csv(round(summary(h1)$coefficients, 6), file.path(OUT, "s2_h1_regression_full.csv"))

dunkin_share <- tapply(stores$is_dunkin, list(stores$city_area, stores$income_group), mean)
write.csv(round(dunkin_share * 100, 1), file.path(OUT, "s2_dunkin_share_by_income.csv"))

png(file.path(OUT, "s2_dunkin_share_by_income.png"), width = 1400, height = 600)
barplot(t(dunkin_share) * 100, beside = TRUE, col = c("#8A3608", DUNKIN_ORANGE, "#F2A574"),
        ylim = c(0, 100), ylab = "Dunkin' share of stores (%)",
        main = "Dunkin' share of coffee stores by neighborhood income",
        legend.text = c("Low income", "Middle income", "High income"),
        args.legend = list(x = "topright", bty = "n"))
dev.off()

# YOUR TURN
# - In the regression, how many points lower is Dunkin's share in High vs. Low income
#   areas? Is it still significant after the Bonferroni adjustment?
# - In how many cities is High - Low negative? In how many is p < 0.05 before and
#   after Bonferroni? Why can a city have the right direction but a high p-value?
#   (Hint: look at the number of stores per city.)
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
dunkin$drive_thru <- as.integer(dunkin$drive_through == "yes")   # 0/1 outcome

h2_table <- table(dunkin$income_group, dunkin$drive_through)
h2_table
round(prop.table(h2_table, margin = 1) * 100, 1)      # % of Dunkin' stores with a drive-thru

# Regression with a 0/1 outcome: coefficients = difference in drive-thru share vs. Low income.
# transit_share controls for dense, walkable areas (New York has almost no drive-thrus).
h2 <- lm(drive_thru ~ income_group + transit_share + city_area, data = dunkin)
summary(h2)

h2_mid <- lm(drive_thru ~ income_group_mid + transit_share + city_area, data = dunkin)
h2_pairs <- data.frame(
  comparison = c("Middle - Low", "High - Low", "High - Middle"),
  difference = c(coef(h2)["income_groupMiddle"], coef(h2)["income_groupHigh"],
                 coef(h2_mid)["income_group_midHigh"]),
  p_raw      = c(summary(h2)$coefficients["income_groupMiddle", 4],
                 summary(h2)$coefficients["income_groupHigh", 4],
                 summary(h2_mid)$coefficients["income_group_midHigh", 4]),
  row.names = NULL)
h2_pairs$p_bonferroni <- p.adjust(h2_pairs$p_raw, method = "bonferroni")
h2_pairs

# Drive-thru share by city (New York has almost none: dense city, people walk)
dt_by_city <- tapply(dunkin$drive_through == "yes", list(dunkin$city_area, dunkin$income_group), mean)
round(dt_by_city * 100)

write.csv(h2_pairs, file.path(OUT, "s4_h2_regression_pairs.csv"), row.names = FALSE)
write.csv(round(summary(h2)$coefficients, 6), file.path(OUT, "s4_h2_regression_full.csv"))
write.csv(round(dt_by_city * 100, 1), file.path(OUT, "s4_drive_thru_by_income.csv"))

png(file.path(OUT, "s4_drive_thru_share.png"), width = 900, height = 600)
dt_all <- prop.table(h2_table, margin = 1)[, "yes"] * 100
barplot(dt_all, col = DUNKIN_ORANGE, ylim = c(0, 60), names.arg = paste(names(dt_all), "income"),
        ylab = "% of Dunkin' stores with a drive-thru", main = "Dunkin' drive-thrus by neighborhood income")
text(seq(0.7, by = 1.2, length.out = 3), dt_all + 3, paste0(round(dt_all), "%"))
dev.off()

# YOUR TURN
# - What share of Dunkin' stores have a drive-thru in Low vs. High income areas?
# - Holding city and transit use fixed, how many points lower is the drive-thru share in
#   High-income areas? Is it significant after Bonferroni? Is H2 supported?
# - Why might Dunkin' put its convenience format (drive-thru) where it does?


# =============================================================================
# SECTION 5 - Income elasticity: does Starbucks act like a luxury, Dunkin' like a
#             necessity? (log-log regression)                 Owner: ____________
# =============================================================================
# Income elasticity = % change in "demand" when income rises 1% (Elasticities lecture).
# We use stores per 100k residents as the brand's presence (its supply decision).
# A log-log regression gives the elasticity directly as the coefficient of log(income).
#   below 0 = inferior, 0 to 1 = necessity, above 1 = luxury
#
# Some single ZIPs have zero stores (log of 0 is not defined), so we group ZIPs into
# income fifths inside each city: 10 cities x 5 = 50 groups, all with stores.

zips$income_fifth <- ave(zips$median_income, zips$city_area,
                         FUN = function(x) cut(x, quantile(x, probs = 0:5 / 5),
                                               include.lowest = TRUE, labels = FALSE))
zips$inc_x_pop <- as.numeric(zips$median_income) * zips$population   # as.numeric avoids integer overflow
cells <- aggregate(cbind(population, n_dunkin, n_starbucks, inc_x_pop) ~ city_area + income_fifth,
                   data = zips, FUN = sum)
cells$income             <- cells$inc_x_pop / cells$population     # population-weighted income
cells$dunkin_per_100k    <- cells$n_dunkin    / cells$population * 100000
cells$starbucks_per_100k <- cells$n_starbucks / cells$population * 100000
nrow(cells)                                            # 50 groups

el_dunkin    <- lm(log(dunkin_per_100k)    ~ log(income) + city_area, data = cells)
el_starbucks <- lm(log(starbucks_per_100k) ~ log(income) + city_area, data = cells)
summary(el_dunkin)
summary(el_starbucks)

# Is the difference between the two elasticities significant? Interaction (brand x log income)
long <- rbind(data.frame(city_area = cells$city_area, income = cells$income, brand = "Dunkin'",
                         per_100k = cells$dunkin_per_100k),
              data.frame(city_area = cells$city_area, income = cells$income, brand = "Starbucks",
                         per_100k = cells$starbucks_per_100k))
long$brand <- factor(long$brand, levels = c("Dunkin'", "Starbucks"))
el_both <- lm(log(per_100k) ~ log(income) * brand + city_area * brand, data = long)
summary(el_both)$coefficients["log(income):brandStarbucks", ]

el_table <- data.frame(
  brand      = c("Dunkin'", "Starbucks", "Difference (Starbucks - Dunkin')"),
  elasticity = c(coef(el_dunkin)[["log(income)"]], coef(el_starbucks)[["log(income)"]],
                 coef(el_both)[["log(income):brandStarbucks"]]),
  p_value    = c(summary(el_dunkin)$coefficients["log(income)", 4],
                 summary(el_starbucks)$coefficients["log(income)", 4],
                 summary(el_both)$coefficients["log(income):brandStarbucks", 4]))
el_table$ci_low  <- c(confint(el_dunkin)["log(income)", 1], confint(el_starbucks)["log(income)", 1], NA)
el_table$ci_high <- c(confint(el_dunkin)["log(income)", 2], confint(el_starbucks)["log(income)", 2], NA)
el_table

by_fifth <- aggregate(cbind(population, n_dunkin, n_starbucks) ~ income_fifth, data = cells, FUN = sum)
by_fifth$dunkin_per_100k    <- by_fifth$n_dunkin    / by_fifth$population * 100000
by_fifth$starbucks_per_100k <- by_fifth$n_starbucks / by_fifth$population * 100000
by_fifth

write.csv(el_table, file.path(OUT, "s5_income_elasticity.csv"), row.names = FALSE)
write.csv(cells, file.path(OUT, "s5_elasticity_groups.csv"), row.names = FALSE)
write.csv(by_fifth, file.path(OUT, "s5_stores_per_100k_by_fifth.csv"), row.names = FALSE)

png(file.path(OUT, "s5_income_elasticity.png"), width = 900, height = 600)
plot(by_fifth$income_fifth, by_fifth$starbucks_per_100k, type = "b", pch = 19, lwd = 3,
     col = STARBUCKS_GREEN, ylim = c(0, max(by_fifth$starbucks_per_100k) * 1.15), xaxt = "n",
     xlab = "Neighborhood income, fifths within each city (1 = lowest)",
     ylab = "Stores per 100,000 residents",
     main = sprintf("Income elasticity: Starbucks %.2f, Dunkin' %.2f",
                    coef(el_starbucks)[["log(income)"]], coef(el_dunkin)[["log(income)"]]))
lines(by_fifth$income_fifth, by_fifth$dunkin_per_100k, type = "b", pch = 19, lwd = 3, col = DUNKIN_ORANGE)
axis(1, at = 1:5)
legend("topleft", legend = c("Starbucks", "Dunkin'"), col = c(STARBUCKS_GREEN, DUNKIN_ORANGE),
       lwd = 3, pch = 19, bty = "n")
dev.off()

# YOUR TURN
# - Read the log(income) coefficient for each brand: "when neighborhood income is 1%
#   higher, the brand has X% more stores per resident."
# - Using the class definitions, is each brand a necessity (0 to 1) or a luxury (above 1)?
# - What does that say about each brand's positioning?


# =============================================================================
# SECTION 6 - Segmentation and targeting with k-means (STP)  Owner: ____________
# =============================================================================
# Segment the 1,295 neighborhoods on two basis variables: income and population density
# (people per square mile; land area from the Census Gazetteer). Both are logged and
# standardized, like Radiant's "Standardize" box. k = 4 segments.
# The 4 starting centers are fixed at the four corners of the income x density map, so
# everyone who runs this gets the same segments (like Radiant's fixed random seed).

gaz <- read.delim("data/raw/census_gazetteer/2024_Gaz_zcta_national.txt",
                  colClasses = c(GEOID = "character"))
zips$land_sqmi <- gaz$ALAND_SQMI[match(zips$zip, gaz$GEOID)]
zips$density   <- zips$population / zips$land_sqmi
summary(zips$density)

basis <- scale(cbind(log_income = log(zips$median_income), log_density = log(zips$density)))
start <- rbind(c(-1,  1),    # 1: lower income, dense
               c( 1,  1),    # 2: higher income, dense
               c(-1, -1),    # 3: lower income, less dense
               c( 1, -1))    # 4: higher income, less dense
km <- kmeans(basis, centers = start, algorithm = "Lloyd", iter.max = 100)
km$iter
round(km$centers, 2)                         # segment centers in standard deviations
zips$segment <- km$cluster

seg_names <- c("City, lower income", "City, higher income",
               "Suburbs, middle income", "Outer suburbs, high income")

# Profile each segment: who lives there, and how much of each brand is there
seg <- aggregate(cbind(population, n_dunkin, n_starbucks) ~ segment, data = zips, FUN = sum)
seg$name               <- seg_names[seg$segment]
seg$zips               <- as.vector(table(zips$segment))
seg$median_income      <- as.vector(tapply(zips$median_income, zips$segment, median))
seg$median_density     <- as.vector(tapply(zips$density, zips$segment, median))
seg$dunkin_per_100k    <- seg$n_dunkin    / seg$population * 100000
seg$starbucks_per_100k <- seg$n_starbucks / seg$population * 100000
seg$dunkin_share       <- seg$n_dunkin / (seg$n_dunkin + seg$n_starbucks)
stores$segment <- zips$segment[match(stores$zip_assigned, zips$zip)]
dk <- stores[stores$brand == "Dunkin'", ]
seg$drive_thru_share   <- as.vector(tapply(dk$drive_through == "yes", dk$segment, mean))
seg$zips_starbucks_no_dunkin <- as.vector(tapply(zips$n_dunkin == 0 & zips$n_starbucks > 0, zips$segment, sum))
seg

# Targeting: where is the target segment (3) under-served by Dunkin'?
s3 <- aggregate(cbind(population, n_dunkin, n_starbucks) ~ city_area, data = zips[zips$segment == 3, ], FUN = sum)
s3$dunkin_per_100k    <- s3$n_dunkin    / s3$population * 100000
s3$starbucks_per_100k <- s3$n_starbucks / s3$population * 100000
s3[order(s3$dunkin_per_100k), ]

# Simple sizing scenario (not a forecast): segment 3 in Dunkin's growth markets at the
# Dunkin' density that Tampa and Chicago already have in the same segment
growth <- c("Los Angeles", "Miami", "Atlanta", "Detroit")
g3 <- s3[s3$city_area %in% growth, ]
sizing <- data.frame(
  benchmark = c("Today", "At Tampa's density", "At Chicago's density"),
  dunkin_per_100k = c(sum(g3$n_dunkin) / sum(g3$population) * 100000,
                      s3$dunkin_per_100k[s3$city_area == "Tampa"],
                      s3$dunkin_per_100k[s3$city_area == "Chicago"]))
sizing$dunkin_stores <- sizing$dunkin_per_100k * sum(g3$population) / 100000
sizing$new_stores    <- sizing$dunkin_stores - sum(g3$n_dunkin)
sizing

# Target ZIPs: segment 3, Starbucks already there (proven coffee demand), no Dunkin'
targets <- zips[zips$segment == 3 & zips$n_dunkin == 0 & zips$n_starbucks > 0,
                c("zip", "city_area", "zip_city", "population", "median_income", "n_starbucks")]
targets <- targets[order(-targets$n_starbucks, -targets$population), ]
nrow(targets); sum(targets$population)
head(targets, 15)

write.csv(seg, file.path(OUT, "s6_segments.csv"), row.names = FALSE)
write.csv(s3, file.path(OUT, "s6_segment3_by_city.csv"), row.names = FALSE)
write.csv(sizing, file.path(OUT, "s6_sizing.csv"), row.names = FALSE)
write.csv(targets, file.path(OUT, "s6_target_zips.csv"), row.names = FALSE)
write.csv(zips[, c("zip", "city_area", "zip_city", "median_income", "density", "segment")],
          file.path(OUT, "s6_zip_segments.csv"), row.names = FALSE)

SEG_COLORS <- c("#8A3608", "#1F5F8B", "#E2A400", "#5E9C76")
png(file.path(OUT, "s6_segments_map.png"), width = 1000, height = 700)
plot(zips$median_income / 1000, zips$density, log = "xy", pch = 19, cex = 0.8,
     col = adjustcolor(SEG_COLORS[zips$segment], 0.6),
     xlab = "ZIP median household income ($ thousands, log scale)",
     ylab = "People per square mile (log scale)",
     main = "Four neighborhood segments (k-means on income and density)")
legend("bottomleft", legend = paste0(seq_along(seg_names), ". ", seg_names), col = SEG_COLORS,
       pch = 19, bty = "n")
dev.off()

# YOUR TURN
# - Describe each segment in one line (who lives there).
# - Which segment would you target for Dunkin' growth? Use the class criteria for an
#   attractive segment: size (population), competition (Starbucks per 100k), and fit
#   with the company (drive-thru share, Dunkin' share).
# - Which cities have the biggest gap in segment 3? Pick 3 target ZIPs for the slide.


# =============================================================================
# SECTION 7 - Check: do the R results match the numbers on our slides?
# =============================================================================
check <- data.frame(item = character(), r_value = numeric(), slide_value = numeric(),
                    tolerance = numeric(), stringsAsFactors = FALSE)
add <- function(item, r_value, slide_value, tolerance) {
  check[nrow(check) + 1, ] <<- list(item, r_value, slide_value, tolerance)
}
s3row <- seg[seg$segment == 3, ]
add("Stores",                                nrow(stores), 4307, 0)
add("Neighborhoods (ZIPs)",                  nrow(zips), 1295, 0)
add("H1 Dunkin' share, Low income",          mean(stores$is_dunkin[stores$income_group == "Low"]), 0.5778, 0.001)
add("H1 Dunkin' share, High income",         mean(stores$is_dunkin[stores$income_group == "High"]), 0.3943, 0.001)
add("H1 regression: Middle - Low",           coef(h1)[["income_groupMiddle"]], -0.0636, 0.001)
add("H1 regression: High - Low",             coef(h1)[["income_groupHigh"]], -0.1576, 0.001)
add("H1 regression: High - Middle",          coef(h1_mid)[["income_group_midHigh"]], -0.0940, 0.001)
add("H1 cities with High < Low",             sum(h1_city$high_minus_low < 0), 10, 0)
add("H1 cities p < 0.05 (raw)",              sum(h1_city$p_raw < 0.05), 7, 0)
add("H1 cities p < 0.05 (Bonferroni)",       sum(h1_city$p_bonferroni < 0.05), 2, 0)
add("H2 drive-thru share, Low income",       mean(dunkin$drive_thru[dunkin$income_group == "Low"]), 0.4113, 0.001)
add("H2 drive-thru share, High income",      mean(dunkin$drive_thru[dunkin$income_group == "High"]), 0.2754, 0.001)
add("H2 regression: High - Low",             coef(h2)[["income_groupHigh"]], -0.2429, 0.001)
add("Income elasticity, Dunkin'",            coef(el_dunkin)[["log(income)"]], 0.259, 0.005)
add("Income elasticity, Starbucks",          coef(el_starbucks)[["log(income)"]], 1.403, 0.005)
add("Elasticity difference",                 coef(el_both)[["log(income):brandStarbucks"]], 1.144, 0.005)
add("Segment 1 ZIPs",                        seg$zips[1], 280, 0)
add("Segment 2 ZIPs",                        seg$zips[2], 325, 0)
add("Segment 3 ZIPs",                        seg$zips[3], 425, 0)
add("Segment 4 ZIPs",                        seg$zips[4], 265, 0)
add("Segment 3 Dunkin' per 100k",            s3row$dunkin_per_100k, 4.43, 0.01)
add("Segment 3 Starbucks per 100k",          s3row$starbucks_per_100k, 5.39, 0.01)
add("Segment 3 Dunkin' drive-thru share",    s3row$drive_thru_share, 0.672, 0.001)
add("Target ZIPs (seg. 3, Starbucks, no Dunkin')", nrow(targets), 100, 0)
add("Sizing: stores at Tampa's density",     sizing$dunkin_stores[2], 365, 1)
add("Sizing: stores at Chicago's density",   sizing$dunkin_stores[3], 657, 1)
check$result <- ifelse(abs(check$r_value - check$slide_value) <= check$tolerance + 1e-9, "OK", "DIFFERENT")
print(check, row.names = FALSE)
write.csv(check, file.path(OUT, "s7_check_vs_slides.csv"), row.names = FALSE)
cat("\n", sum(check$result == "OK"), "of", nrow(check), "checks match.\n")

cat("\nDone. Tables and charts are in", OUT, "\n")
