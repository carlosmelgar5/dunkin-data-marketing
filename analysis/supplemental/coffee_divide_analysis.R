# =============================================================================
# The Coffee Divide: Dunkin' vs. Starbucks across neighborhood income
# MKTG 6428 Data-Driven Marketing - Final group project - Fall 2026
#
# SUPPLEMENTAL. This is the team's first, fuller study. Its data-building steps
# produce the cleaned files in data/cleaned/, which the final analysis
# (analysis/simple_analysis.R) uses. Its extra tests (chi-square, logistic
# regression, Poisson) were robustness checks and are NOT in the final deck or
# report, which use class methods only.
#
# This script:
#   1. Reads the raw store files (All The Places) and Census ACS income data
#   2. Matches every store to a ZIP-code neighborhood in each city area
#   3. Runs the earlier tests: chi-square tests, logistic regressions,
#      robustness checks, store density, positioning index, head-to-head
#      distance, drive-thru model, Poisson "white space" model, LA sizing
#   4. Saves tables (CSV), charts (PNG), a results log and the cleaned data
#      (data_*.csv) in outputs/supplemental/
#   5. In 5-city mode, checks its key numbers against the first draft deck
#
# How to run (RStudio):
#   - Double-click dunkin-data-marketing.Rproj in the repo's top folder
#     (this sets the working folder to the repo root)
#   - Open analysis/supplemental/coffee_divide_analysis.R and click "Source"
#     (Cmd + Shift + S on a Mac, Ctrl + Shift + S on Windows)
#   - It takes about 1 minute. Results print in the Console and go to
#     outputs/supplemental/coffee_divide_10cities/ (10 cities, default) or
#     outputs/supplemental/coffee_divide_5cities/ (5 cities).
#     In 5-city mode the log should end with "19 of 19 checks match."
#
# Which cities: set CITY_SET in section 0 below.
#   5  = Boston, New York, Chicago, Miami, Los Angeles (the original study)
#   10 = the 5 above plus Philadelphia, Washington DC, Atlanta, Tampa, Detroit
#
# Input files (all in data/raw/):
#   alltheplaces/dunkin_us.geojson, alltheplaces/starbucks_us.geojson,
#   census_acs/acs5_2024_zcta.json, zip_lookup/zip_lookup.csv
# =============================================================================


# ---- 0. Setup ----------------------------------------------------------------

packages <- c("jsonlite", "sandwich", "lmtest", "ggplot2")
missing_pkgs <- packages[!packages %in% rownames(installed.packages())]
if (length(missing_pkgs) > 0) install.packages(missing_pkgs)

library(jsonlite)   # read the JSON / GeoJSON files
library(sandwich)   # cluster-robust standard errors
library(lmtest)     # coefficient tables with robust standard errors
library(ggplot2)    # charts

# ---- Choose the city set: 5 (original study) or 10 ----
if (!exists("CITY_SET")) CITY_SET <- 10

# City areas added in the 10-city version: state + county name as in zip_lookup.csv.
# The original 5 are already marked in zip_lookup.csv's city_area column.
# DC and Detroit include inner suburbs; the core county alone has too few stores.
EXTRA_AREAS <- data.frame(
  city_area = c("Philadelphia",
                rep("Washington DC", 5),
                rep("Atlanta", 2),
                rep("Tampa", 2),
                rep("Detroit", 2)),
  state     = c("PA",
                "DC", "VA", "VA", "MD", "MD",
                "GA", "GA",
                "FL", "FL",
                "MI", "MI"),
  county    = c("Philadelphia County",
                "District of Columbia", "Arlington County", "Alexandria city",
                "Montgomery County", "Prince George's County",
                "Fulton County", "DeKalb County",
                "Hillsborough County", "Pinellas County",
                "Wayne County", "Oakland County"),
  stringsAsFactors = FALSE
)

# Paths are relative to the repo root (the folder with dunkin-data-marketing.Rproj)
DATA <- file.path("data", "raw")
OUT  <- file.path("outputs", "supplemental", if (CITY_SET == 10) "coffee_divide_10cities" else "coffee_divide_5cities")
if (!dir.exists(DATA)) {
  stop("Can't find ", DATA, ". Open dunkin-data-marketing.Rproj, or run ",
       "setwd() to the repo's top folder, then run this script again.")
}
dir.create(OUT, showWarnings = FALSE, recursive = TRUE)

CITY_ORDER <- c("Boston", "New York", "Chicago", "Miami", "Los Angeles")
if (CITY_SET == 10) CITY_ORDER <- c(CITY_ORDER, unique(EXTRA_AREAS$city_area))
ALL        <- paste("All", length(CITY_ORDER), "cities")
GROUPS     <- c("Low", "Middle", "High")
DK_COLOR   <- "#E2621B"
SB_COLOR   <- "#007A4D"

while (sink.number() > 0) sink()                       # close any old log
sink(file.path(OUT, "results_log.txt"), split = TRUE)  # print to Console AND file

section <- function(title) cat("\n\n==========", title, "==========\n")


# ---- 1. Load the data --------------------------------------------------------

# 1a. Store locations from All The Places (one GeoJSON file per brand)
read_stores <- function(path, brand_key, brand) {
  g <- fromJSON(path, simplifyVector = TRUE)
  f <- g$features
  p <- f$properties

  col <- function(name) {
    if (!name %in% names(p)) return(rep(NA_character_, nrow(p)))
    v <- p[[name]]
    if (is.list(v)) {
      v <- vapply(v, function(x) if (length(x) > 0) as.character(x[[1]]) else NA_character_, "")
    }
    as.character(v)
  }

  # coordinates: [longitude, latitude] for Point features
  co <- f$geometry$coordinates
  is_point <- !is.na(f$geometry$type) & f$geometry$type == "Point"
  if (is.matrix(co)) {
    lon <- co[, 1]; lat <- co[, 2]
  } else {
    lon <- vapply(co, function(v) if (is.numeric(v) && length(v) >= 2) v[1] else NA_real_, numeric(1))
    lat <- vapply(co, function(v) if (is.numeric(v) && length(v) >= 2) v[2] else NA_real_, numeric(1))
  }
  lon[!is_point] <- NA
  lat[!is_point] <- NA

  data.frame(
    brand_key      = brand_key,
    brand          = brand,
    store_ref      = col("ref"),
    name           = col("name"),
    street         = col("addr:street_address"),
    city_raw       = col("addr:city"),
    state_raw      = col("addr:state"),
    postcode_raw   = col("addr:postcode"),
    country        = col("addr:country"),
    lat            = lat,
    lon            = lon,
    drive_through  = col("drive_through"),
    ownership_type = col("ownership_type"),
    stringsAsFactors = FALSE
  )
}

stores <- rbind(
  read_stores(file.path(DATA, "alltheplaces", "dunkin_us.geojson"),    "dunkin",    "Dunkin'"),
  read_stores(file.path(DATA, "alltheplaces", "starbucks_us.geojson"), "starbucks", "Starbucks")
)

# 1b. Census ACS 2020-2024 5-year estimates by ZIP code (ZCTA)
acs_raw <- fromJSON(file.path(DATA, "census_acs", "acs5_2024_zcta.json"))   # character matrix, row 1 = header
acs <- as.data.frame(acs_raw[-1, , drop = FALSE], stringsAsFactors = FALSE)
names(acs) <- acs_raw[1, ]
to_num <- function(x) suppressWarnings(as.numeric(x))

income <- data.frame(
  zip               = acs[["zip code tabulation area"]],
  median_income     = to_num(acs$B19013_001E),   # median household income
  population        = to_num(acs$B01003_001E),   # total population
  workers           = to_num(acs$B08301_001E),   # workers 16+
  transit_commuters = to_num(acs$B08301_010E),   # commute by public transit
  stringsAsFactors = FALSE
)
income$median_income[!is.na(income$median_income) & income$median_income < 0] <- NA  # Census "no data" codes
income$transit_share <- ifelse(!is.na(income$workers) & income$workers > 0,
                               income$transit_commuters / income$workers, NA)

# 1c. ZIP-to-county lookup (USPS ZIP list), with our 5 city areas marked
zl <- read.csv(file.path(DATA, "zip_lookup", "zip_lookup.csv"), colClasses = c(zip = "character"),
               na.strings = "", stringsAsFactors = FALSE)
if (CITY_SET == 10) {
  # Mark the ZIPs of the added city areas (county names compared without case: "Alexandria City")
  for (k in seq_len(nrow(EXTRA_AREAS))) {
    i <- which(zl$zip_state == EXTRA_AREAS$state[k] &
               tolower(zl$zip_county) == tolower(EXTRA_AREAS$county[k]))
    zl$city_area[i] <- EXTRA_AREAS$city_area[k]
  }
}

section("1. Raw data")
cat("Stores in files:", table(stores$brand), "(Dunkin', Starbucks)\n")
cat("ZIP areas with Census rows:", nrow(income), "\n")


# ---- 2. Build neighborhoods and match stores ---------------------------------

# Neighborhood = one ZIP code inside the 5 city areas, with 500+ residents and an income estimate
nb <- merge(zl[!is.na(zl$city_area), ], income, by = "zip")
nb <- nb[which(nb$population >= 500 & !is.na(nb$median_income)), ]

# Keep U.S. stores with coordinates
country <- ifelse(is.na(stores$country), "US", stores$country)
stores <- stores[!is.na(stores$lat) & country == "US", ]

# Clean ZIP: first 5 digits of the listed postcode
clean_zip <- function(x) {
  x <- substr(trimws(ifelse(is.na(x), "", x)), 1, 10)
  d <- gsub("[^0-9]", "", x)
  ifelse(nchar(d) >= 5, substr(d, 1, 5), NA_character_)
}
stores$zip5 <- clean_zip(stores$postcode_raw)

city_of_zip <- setNames(zl$city_area, zl$zip)    # NA = ZIP outside the 5 city areas
in_nb    <- !is.na(stores$zip5) & stores$zip5 %in% nb$zip
known    <- !is.na(stores$zip5) & stores$zip5 %in% zl$zip
own_city <- ifelse(known, unname(city_of_zip[stores$zip5]), "unknown")
five_states <- c("MA", "NY", "FL", "IL", "CA")             # states of the city areas
if (CITY_SET == 10) five_states <- c(five_states, unique(EXTRA_AREAS$state))

stores$zip_assigned <- NA_character_
stores$zip_match    <- NA_character_
stores$zip_assigned[in_nb] <- stores$zip5[in_nb]
stores$zip_match[in_nb]    <- "listed ZIP"

# Rule: a store whose listed ZIP is outside the 5 city areas is left out
outside <- !in_nb & (is.na(own_city) |
                     (own_city == "unknown" & !(stores$state_raw %in% five_states)))
stores$zip_match[outside] <- "outside the city areas"

# Rule: a store whose ZIP is inside a city area but is not a neighborhood
# (business-only ZIP, under 500 residents, no income) goes to the nearest
# neighborhood centroid within 3 km
haversine_km <- function(lat1, lon1, lat2, lon2) {
  r <- pi / 180
  a <- sin((lat2 - lat1) * r / 2)^2 + cos(lat1 * r) * cos(lat2 * r) * sin((lon2 - lon1) * r / 2)^2
  2 * 6371 * asin(sqrt(a))
}
for (i in which(!in_nb & !outside)) {
  d <- haversine_km(stores$lat[i], stores$lon[i], nb$zip_lat, nb$zip_lon)
  j <- which.min(d)
  if (d[j] <= 3) {
    stores$zip_assigned[i] <- nb$zip[j]
    stores$zip_match[i]    <- "nearest neighborhood (within 3 km)"
  } else {
    stores$zip_match[i] <- "no neighborhood within 3 km"
  }
}

st <- stores[!is.na(stores$zip_assigned), ]

# Store counts per neighborhood
count_in <- function(zips) as.integer(table(factor(zips, levels = nb$zip)))
nb$n_dunkin    <- count_in(st$zip_assigned[st$brand_key == "dunkin"])
nb$n_starbucks <- count_in(st$zip_assigned[st$brand_key == "starbucks"])
nb$n_both      <- nb$n_dunkin + nb$n_starbucks
nb$dunkin_share       <- ifelse(nb$n_both > 0, nb$n_dunkin / nb$n_both, NA)
nb$dunkin_per_100k    <- nb$n_dunkin / nb$population * 1e5
nb$starbucks_per_100k <- nb$n_starbucks / nb$population * 1e5
nb$log_income  <- log(nb$median_income)
nb$log_pop     <- log(nb$population)
nb$transit_pct <- nb$transit_share * 100

# Income groups WITHIN each city: thirds of ZIP median income
cut_groups <- function(x, k, labels) {
  br <- quantile(x, probs = seq(0, 1, length.out = k + 1), type = 7, names = FALSE)
  as.character(cut(x, breaks = br, labels = labels, include.lowest = TRUE))
}
nb$income_group <- NA_character_
for (cty in CITY_ORDER) {
  i <- nb$city_area == cty
  nb$income_group[i] <- cut_groups(nb$median_income[i], 3, GROUPS)
}

# Add neighborhood data to each store
m <- match(st$zip_assigned, nb$zip)
st$city_area     <- nb$city_area[m]
st$median_income <- nb$median_income[m]
st$log_income    <- nb$log_income[m]
st$income_group  <- nb$income_group[m]
st$population    <- nb$population[m]
st$transit_pct   <- nb$transit_pct[m]
st$is_dunkin     <- as.integer(st$brand_key == "dunkin")
st$city_f        <- factor(st$city_area, levels = CITY_ORDER)   # Boston = reference city

section("2. Matching")
print(table(stores$brand, stores$zip_match))
cat("\nNeighborhoods (ZIPs):", nrow(nb), " Residents:", format(sum(nb$population), big.mark = ","), "\n")
cat("Matched stores:", nrow(st), " (Dunkin':", sum(st$is_dunkin), " Starbucks:", sum(1 - st$is_dunkin), ")\n")


# ---- 3. Descriptive tables ---------------------------------------------------

pick_st <- function(cty) if (cty == ALL) st else st[st$city_area == cty, ]
pick_nb <- function(cty) if (cty == ALL) nb else nb[nb$city_area == cty, ]

overview <- do.call(rbind, lapply(c(CITY_ORDER, ALL), function(cty) {
  s <- pick_st(cty); n <- pick_nb(cty)
  d <- sum(s$is_dunkin); b <- sum(1 - s$is_dunkin); pop <- sum(n$population)
  data.frame(city = cty, dunkin = d, starbucks = b, dunkin_share = d / (d + b),
             zips = nrow(n), population = pop,
             dunkin_per_100k = d / pop * 1e5, starbucks_per_100k = b / pop * 1e5,
             pct_zips_with_dunkin = mean(n$n_dunkin > 0))
}))

share_group <- do.call(rbind, lapply(c(CITY_ORDER, ALL), function(cty) {
  s <- pick_st(cty)
  do.call(rbind, lapply(GROUPS, function(g) {
    x <- s$is_dunkin[s$income_group == g]
    data.frame(city = cty, income_group = g, dunkin = sum(x), stores = length(x), dunkin_share = mean(x))
  }))
}))

section("3. Stores by city")
print(overview, digits = 3, row.names = FALSE)
section("3b. Dunkin' share by income group (H1)")
print(reshape(share_group[, c("city", "income_group", "dunkin_share")], idvar = "city",
              timevar = "income_group", direction = "wide"), digits = 3, row.names = FALSE)


# ---- 4. Chi-square tests (H1) ------------------------------------------------
# H0: the Dunkin'/Starbucks mix is the same in low, middle and high income ZIPs

chi <- do.call(rbind, lapply(c(CITY_ORDER, ALL), function(cty) {
  s <- pick_st(cty)
  tab <- table(factor(s$income_group, levels = GROUPS), factor(s$brand, levels = c("Dunkin'", "Starbucks")))
  ct <- suppressWarnings(chisq.test(tab, correct = FALSE))
  data.frame(city = cty, chi_square = unname(ct$statistic), df = unname(ct$parameter),
             p_value = ct$p.value, cramers_v = sqrt(unname(ct$statistic) / sum(tab)))
}))
section("4. Chi-square tests")
print(chi, digits = 4, row.names = FALSE)


# ---- 5. Logistic regressions (H1) --------------------------------------------
# Outcome: 1 if the store is a Dunkin', 0 if Starbucks. One row per store.
# Standard errors clustered by ZIP (stores in one ZIP share its income).

fit_logit <- function(formula, data) {
  data <- data[!is.na(data$log_income) & !is.na(data$transit_pct), ]
  model <- glm(formula, data = data, family = binomial())
  V <- vcovCL(model, cluster = data$zip_assigned, type = "HC1")
  list(model = model, vcov = V)
}
or_double <- function(fit, label, var = "log_income") {
  b  <- unname(coef(fit$model)[var])
  se <- unname(sqrt(diag(fit$vcov))[var])
  z  <- qnorm(0.975)
  data.frame(model = label, coef = b, std_error = se, p_value = 2 * pnorm(-abs(b / se)),
             odds_ratio_income_x2 = exp(b * log(2)),           # odds ratio when income doubles
             ci_low  = exp((b - z * se) * log(2)),
             ci_high = exp((b + z * se) * log(2)),
             n_stores = nobs(fit$model))
}

m1 <- fit_logit(is_dunkin ~ log_income + city_f, st)
m2 <- fit_logit(is_dunkin ~ log_income + transit_pct + log(population) + city_f, st)
st_co <- st[st$brand_key == "dunkin" | (!is.na(st$ownership_type) & st$ownership_type == "CO"), ]
m3 <- fit_logit(is_dunkin ~ log_income + transit_pct + log(population) + city_f, st_co)

# Robustness: drop business-district ZIPs (top 5% by coffee stores per resident), drop Manhattan
nb$coffee_per_100k <- nb$n_both / nb$population * 1e5
dense_cut <- quantile(nb$coffee_per_100k, 0.95, type = 7, names = FALSE)
dense_zips <- nb$zip[nb$coffee_per_100k > dense_cut]
manhattan_zips <- nb$zip[nb$city_area == "New York" & nb$zip_county == "New York County"]
m4 <- fit_logit(is_dunkin ~ log_income + transit_pct + log(population) + city_f, st[!st$zip_assigned %in% dense_zips, ])
m5 <- fit_logit(is_dunkin ~ log_income + transit_pct + log(population) + city_f, st[!st$zip_assigned %in% manhattan_zips, ])

models <- rbind(
  or_double(m1, "M1: income + city"),
  or_double(m2, "M2: + transit + population"),
  or_double(m3, "M3: company-run Starbucks only"),
  or_double(m4, "Robust: no business-district ZIPs"),
  or_double(m5, "Robust: no Manhattan")
)
section("5. Logistic regressions (odds ratio when ZIP income doubles)")
cat("Business-district ZIPs:", length(dense_zips), "ZIPs over", round(dense_cut, 1), "coffee stores per 100k residents\n")
print(models, digits = 3, row.names = FALSE)
cat("\nFull M2 coefficients (cluster-robust SE):\n")
print(coeftest(m2$model, vcov. = m2$vcov))

per_city <- do.call(rbind, lapply(CITY_ORDER, function(cty) {
  f <- fit_logit(is_dunkin ~ log_income + transit_pct + log(population), st[st$city_area == cty, ])
  cbind(city = cty, or_double(f, cty)[, -1])
}))
section("5b. Same model in each city")
print(per_city, digits = 3, row.names = FALSE)


# ---- 6. Stores per 100k residents by income group ----------------------------

per_capita <- do.call(rbind, lapply(c(CITY_ORDER, ALL), function(cty) {
  n <- pick_nb(cty)
  do.call(rbind, lapply(GROUPS, function(g) {
    x <- n[n$income_group == g, ]
    data.frame(city = cty, income_group = g, population = sum(x$population),
               dunkin_per_100k = sum(x$n_dunkin) / sum(x$population) * 1e5,
               starbucks_per_100k = sum(x$n_starbucks) / sum(x$population) * 1e5)
  }))
}))
section("6. Stores per 100k residents")
print(per_capita, digits = 3, row.names = FALSE)


# ---- 7. Positioning index ----------------------------------------------------
# Average income of the ZIPs where a brand's stores are, divided by the city's
# population-weighted average ZIP income, x 100 (100 = like the average resident)

positioning <- do.call(rbind, lapply(CITY_ORDER, function(cty) {
  n <- nb[nb$city_area == cty, ]
  base <- weighted.mean(n$median_income, n$population)
  data.frame(city = cty, resident_avg_income = base,
             dunkin_index    = mean(st$median_income[st$city_area == cty & st$brand_key == "dunkin"]) / base * 100,
             starbucks_index = mean(st$median_income[st$city_area == cty & st$brand_key == "starbucks"]) / base * 100)
}))
w_d <- sapply(CITY_ORDER, function(cty) sum(st$city_area == cty & st$brand_key == "dunkin"))
w_s <- sapply(CITY_ORDER, function(cty) sum(st$city_area == cty & st$brand_key == "starbucks"))
positioning <- rbind(positioning, data.frame(
  city = ALL, resident_avg_income = weighted.mean(nb$median_income, nb$population),
  dunkin_index = weighted.mean(positioning$dunkin_index, w_d),
  starbucks_index = weighted.mean(positioning$starbucks_index, w_s)))
section("7. Positioning index")
print(positioning, digits = 4, row.names = FALSE)


# ---- 8. Head-to-head: distance from each Dunkin' to the nearest Starbucks ----

haversine_mi <- function(lat1, lon1, lat2, lon2) haversine_km(lat1, lon1, lat2, lon2) / 6371 * 3958.8
dk <- st[st$brand_key == "dunkin", ]
sb <- st[st$brand_key == "starbucks", ]
dk$near_sbux_mi <- vapply(seq_len(nrow(dk)), function(i)
  min(haversine_mi(dk$lat[i], dk$lon[i], sb$lat, sb$lon)), numeric(1))
dk$sbux_quarter <- as.integer(dk$near_sbux_mi <= 0.25)

head_to_head <- do.call(rbind, lapply(c(CITY_ORDER, ALL), function(cty) {
  x <- if (cty == ALL) dk else dk[dk$city_area == cty, ]
  do.call(rbind, lapply(GROUPS, function(g) {
    y <- x[x$income_group == g, ]
    data.frame(city = cty, income_group = g, dunkin_stores = nrow(y),
               share_with_starbucks_within_quarter_mile = mean(y$sbux_quarter),
               median_distance_mi = median(y$near_sbux_mi))
  }))
}))
h2h <- fit_logit(sbux_quarter ~ log_income + transit_pct + city_f, dk)
section("8. Head-to-head distance")
print(head_to_head, digits = 3, row.names = FALSE)
print(or_double(h2h, "Starbucks within 1/4 mile ~ income"), digits = 3, row.names = FALSE)


# ---- 9. Drive-thru (H2) ------------------------------------------------------

dk$has_drive_thru <- as.integer(!is.na(dk$drive_through) & dk$drive_through == "yes")
drive_thru <- do.call(rbind, lapply(c(CITY_ORDER, ALL), function(cty) {
  x <- if (cty == ALL) dk else dk[dk$city_area == cty, ]
  data.frame(city = cty, t(sapply(GROUPS, function(g) mean(x$has_drive_thru[x$income_group == g]))))
}))
dt_fit <- fit_logit(has_drive_thru ~ log_income + transit_pct + city_f, dk)
section("9. Share of Dunkin' stores with a drive-thru (H2)")
print(drive_thru, digits = 3, row.names = FALSE)
print(or_double(dt_fit, "Drive-thru ~ income"), digits = 3, row.names = FALSE)


# ---- 10. Why Boston is different ---------------------------------------------

boston_check <- do.call(rbind, lapply(CITY_ORDER, function(cty) {
  n <- nb[nb$city_area == cty, ]
  data.frame(city = cty,
             income_spread_p90_p10 = quantile(n$median_income, 0.9, type = 7, names = FALSE) /
                                     quantile(n$median_income, 0.1, type = 7, names = FALSE),
             dunkin_per_100k = sum(n$n_dunkin) / sum(n$population) * 1e5,
             pct_zips_with_dunkin = mean(n$n_dunkin > 0))
}))
section("10. Boston: income spread vs. Dunkin' saturation")
print(boston_check, digits = 3, row.names = FALSE)


# ---- 11. White-space model (Poisson) and growth targets ----------------------
# Expected Dunkin' stores per ZIP from income, transit, Starbucks presence and
# city, with population as the exposure (offset)

nb2 <- nb[!is.na(nb$transit_pct), ]
nb2$city_f <- factor(nb2$city_area, levels = CITY_ORDER)
pois <- glm(n_dunkin ~ log_income + I(log_income^2) + transit_pct + log1p(n_starbucks) + city_f + offset(log_pop),
            family = poisson(), data = nb2)
nb2$dunkin_expected <- fitted(pois)
nb2$dunkin_gap <- nb2$dunkin_expected - nb2$n_dunkin
nb$dunkin_expected <- nb2$dunkin_expected[match(nb$zip, nb2$zip)]
nb$dunkin_gap      <- nb2$dunkin_gap[match(nb$zip, nb2$zip)]

cand <- nb[nb$income_group %in% c("Low", "Middle") & nb$population >= 20000, ]
cand <- cand[order(cand$city_area, -cand$dunkin_gap), ]
opportunities <- do.call(rbind, lapply(split(cand, cand$city_area), head, 5))
opportunities <- opportunities[, c("city_area", "zip", "zip_city", "population", "median_income",
                                   "income_group", "n_dunkin", "n_starbucks", "dunkin_expected", "dunkin_gap")]

conquest <- nb[nb$city_area %in% c("Los Angeles", "Miami") & nb$income_group %in% c("Low", "Middle") &
               nb$n_starbucks >= 2 & nb$n_dunkin == 0, ]
conquest <- conquest[order(conquest$city_area, -conquest$n_starbucks, -conquest$population),
                     c("city_area", "zip", "zip_city", "population", "median_income", "income_group", "n_starbucks")]

la <- nb[nb$city_area == "Los Angeles" & nb$income_group %in% c("Low", "Middle"), ]
la_sizing <- do.call(rbind, lapply(c("Miami", "Chicago", "New York"), function(cty) {
  x <- nb[nb$city_area == cty & nb$income_group %in% c("Low", "Middle"), ]
  dens <- sum(x$n_dunkin) / sum(x$population) * 1e5
  data.frame(benchmark = cty, dunkin_per_100k = dens,
             implied_la_stores = dens * sum(la$population) / 1e5,
             new_stores_vs_today = dens * sum(la$population) / 1e5 - sum(la$n_dunkin))
}))

section("11. White-space model and growth targets")
print(coeftest(pois, vcov. = vcovHC(pois, type = "HC1")))
cat("\nTop gaps by city (expected minus actual Dunkin' stores):\n")
print(opportunities, digits = 3, row.names = FALSE)
cat("\nLA low/middle-income ZIPs with 2+ Starbucks and no Dunkin':", sum(conquest$city_area == "Los Angeles"),
    "ZIPs,", format(sum(conquest$population[conquest$city_area == "Los Angeles"]), big.mark = ","), "residents\n")
cat("LA low + middle income: residents", format(sum(la$population), big.mark = ","),
    "| Dunkin'", sum(la$n_dunkin), "| Starbucks", sum(la$n_starbucks), "\n")
print(la_sizing, digits = 3, row.names = FALSE)


# ---- 12. Robustness: ZIP-level rank correlation ------------------------------

spearman <- do.call(rbind, lapply(CITY_ORDER, function(cty) {
  x <- nb[nb$city_area == cty & nb$n_both > 0, ]
  ct <- suppressWarnings(cor.test(x$median_income, x$dunkin_share, method = "spearman", exact = FALSE))
  data.frame(city = cty, zips_with_a_store = nrow(x), spearman_rho = unname(ct$estimate), p_value = ct$p.value)
}))
section("12. ZIP-level Spearman correlation (income vs. Dunkin' share)")
print(spearman, digits = 3, row.names = FALSE)


# ---- 13. Charts --------------------------------------------------------------

city_levels <- c(CITY_ORDER, ALL)
theme_set(theme_minimal(base_size = 12) +
          theme(legend.position = "top", panel.grid.minor = element_blank(),
                plot.title = element_text(face = "bold")))
pct <- function(x) paste0(round(x * 100), "%")

# Fig 1: Dunkin' share by income group in each city
share_group$city_f  <- factor(share_group$city, levels = city_levels)
share_group$group_f <- factor(share_group$income_group, levels = GROUPS)
p1 <- ggplot(share_group, aes(x = city_f, y = dunkin_share, fill = group_f)) +
  geom_col(position = position_dodge(width = 0.8), width = 0.75) +
  geom_text(aes(label = pct(dunkin_share)), position = position_dodge(width = 0.8), vjust = -0.4, size = 3.2) +
  scale_fill_manual(values = c(Low = "#8A3608", Middle = DK_COLOR, High = "#F2A574"), name = "Neighborhood income") +
  scale_y_continuous(labels = pct, limits = c(0, 1)) +
  labs(title = "Dunkin' share of coffee stores falls as neighborhood income rises",
       x = NULL, y = "Dunkin' share of Dunkin' + Starbucks stores")
ggsave(file.path(OUT, "fig1_share_by_income.png"), p1, width = if (CITY_SET == 10) 15 else 10,
       height = 5.5, dpi = 200)

# Fig 2: odds ratio when income doubles, by city (log scale)
forest <- rbind(per_city[, c("city", "odds_ratio_income_x2", "ci_low", "ci_high")],
                data.frame(city = paste(ALL, "(M2)"), models[2, c("odds_ratio_income_x2", "ci_low", "ci_high")]))
forest$city_f <- factor(forest$city, levels = rev(forest$city))
p2 <- ggplot(forest, aes(y = city_f)) +
  geom_vline(xintercept = 1, linetype = "dashed", colour = "grey50") +
  geom_segment(aes(x = ci_low, xend = ci_high, yend = city_f), linewidth = 0.9) +
  geom_point(aes(x = odds_ratio_income_x2), size = 3.5, colour = DK_COLOR) +
  scale_x_log10(breaks = c(0.125, 0.25, 0.5, 1, 2)) +
  labs(title = "Odds that a coffee store is a Dunkin' when ZIP income doubles",
       subtitle = "Logistic regression with 95% confidence intervals; 1.0 = no effect",
       x = "Odds ratio (log scale)", y = NULL)
ggsave(file.path(OUT, "fig2_odds_ratios.png"), p2, width = 9, height = 5, dpi = 200)

# Fig 3: stores per 100k residents by income group (all 5 cities)
pc_all <- per_capita[per_capita$city == ALL, ]
pc_long <- rbind(data.frame(income_group = pc_all$income_group, brand = "Dunkin'",   per_100k = pc_all$dunkin_per_100k),
                 data.frame(income_group = pc_all$income_group, brand = "Starbucks", per_100k = pc_all$starbucks_per_100k))
pc_long$group_f <- factor(pc_long$income_group, levels = GROUPS)
p3 <- ggplot(pc_long, aes(x = group_f, y = per_100k, fill = brand)) +
  geom_col(position = position_dodge(width = 0.8), width = 0.75) +
  geom_text(aes(label = sprintf("%.1f", per_100k)), position = position_dodge(width = 0.8), vjust = -0.4, size = 3.5) +
  scale_fill_manual(values = c("Dunkin'" = DK_COLOR, "Starbucks" = SB_COLOR), name = NULL) +
  labs(title = "Starbucks adds stores as income rises; Dunkin' stays almost flat",
       x = "Neighborhood income group", y = "Stores per 100,000 residents")
ggsave(file.path(OUT, "fig3_stores_per_100k.png"), p3, width = 8, height = 5, dpi = 200)

# Fig 4: positioning index
positioning$city_f <- factor(positioning$city, levels = rev(city_levels))
p4 <- ggplot(positioning, aes(y = city_f)) +
  geom_vline(xintercept = 100, colour = "grey60") +
  geom_segment(aes(x = dunkin_index, xend = starbucks_index, yend = city_f), colour = "grey60", linewidth = 1) +
  geom_point(aes(x = dunkin_index, colour = "Dunkin'"), size = 4) +
  geom_point(aes(x = starbucks_index, colour = "Starbucks"), size = 4) +
  scale_colour_manual(values = c("Dunkin'" = DK_COLOR, "Starbucks" = SB_COLOR), name = NULL) +
  labs(title = "Positioning index: income of a brand's store neighborhoods vs. the city average",
       subtitle = "100 = the city's average resident income", x = "Index", y = NULL)
ggsave(file.path(OUT, "fig4_positioning.png"), p4, width = 9, height = 5, dpi = 200)

# Fig 5: head-to-head
h_all <- head_to_head[head_to_head$city == ALL, ]
h_all$group_f <- factor(h_all$income_group, levels = GROUPS)
p5 <- ggplot(h_all, aes(x = group_f, y = share_with_starbucks_within_quarter_mile)) +
  geom_col(fill = DK_COLOR, width = 0.6) +
  geom_text(aes(label = pct(share_with_starbucks_within_quarter_mile)), vjust = -0.4, size = 4) +
  scale_y_continuous(labels = pct, limits = c(0, 0.65)) +
  labs(title = "Share of Dunkin' stores with a Starbucks within 1/4 mile",
       x = "Neighborhood income group", y = NULL)
ggsave(file.path(OUT, "fig5_head_to_head.png"), p5, width = 7, height = 5, dpi = 200)


# ---- 14. Save tables ---------------------------------------------------------

save_csv <- function(df, name) write.csv(df, file.path(OUT, name), row.names = FALSE)
save_csv(overview, "table_overview.csv")
save_csv(share_group[, c("city", "income_group", "dunkin", "stores", "dunkin_share")], "table_share_by_income.csv")
save_csv(chi, "table_chi_square.csv")
save_csv(models, "table_logit_models.csv")
save_csv(per_city, "table_logit_by_city.csv")
save_csv(per_capita, "table_stores_per_100k.csv")
save_csv(positioning[, c("city", "resident_avg_income", "dunkin_index", "starbucks_index")], "table_positioning.csv")
save_csv(head_to_head, "table_head_to_head.csv")
save_csv(drive_thru, "table_drive_thru.csv")
save_csv(boston_check, "table_boston_check.csv")
save_csv(opportunities, "table_growth_gaps.csv")
save_csv(conquest, "table_la_miami_conquest_zips.csv")
save_csv(la_sizing, "table_la_sizing.csv")
save_csv(spearman, "table_spearman.csv")
save_csv(nb[, c("zip", "city_area", "zip_county", "zip_city", "population", "median_income", "transit_share",
                "income_group", "n_dunkin", "n_starbucks", "dunkin_share", "dunkin_per_100k",
                "starbucks_per_100k", "dunkin_expected", "dunkin_gap")], "data_neighborhoods.csv")
save_csv(st[, c("brand", "store_ref", "name", "street", "city_raw", "state_raw", "postcode_raw", "lat", "lon",
                "drive_through", "ownership_type", "zip_assigned", "zip_match", "city_area", "income_group",
                "median_income")], "data_stores.csv")


# ---- 15. Check: do the R results match the numbers on our slides? -----------
# The slide numbers are from the 5-city version, so this check runs only there.

if (CITY_SET == 5) {
check <- data.frame(
  item = c("Matched stores", "Dunkin' stores", "Starbucks stores", "Neighborhoods (ZIPs)",
           "Dunkin' share, low income", "Dunkin' share, high income", "Chi-square, all cities",
           "Boston chi-square p-value", "M1 odds ratio (income x2)", "M2 odds ratio (income x2)",
           "M3 odds ratio (income x2)", "No business districts OR", "No Manhattan OR",
           "Positioning: Dunkin' (all)", "Positioning: Starbucks (all)",
           "Head-to-head: high income", "Head-to-head OR (income x2)", "Drive-thru OR (income x2)",
           "LA stores at Chicago density"),
  r_value = c(nrow(st), sum(st$is_dunkin), sum(1 - st$is_dunkin), nrow(nb),
              share_group$dunkin_share[share_group$city == ALL & share_group$income_group == "Low"],
              share_group$dunkin_share[share_group$city == ALL & share_group$income_group == "High"],
              chi$chi_square[chi$city == ALL], chi$p_value[chi$city == "Boston"],
              models$odds_ratio_income_x2[1], models$odds_ratio_income_x2[2], models$odds_ratio_income_x2[3],
              models$odds_ratio_income_x2[4], models$odds_ratio_income_x2[5],
              positioning$dunkin_index[positioning$city == ALL], positioning$starbucks_index[positioning$city == ALL],
              head_to_head$share_with_starbucks_within_quarter_mile[head_to_head$city == ALL & head_to_head$income_group == "High"],
              or_double(h2h, "")$odds_ratio_income_x2, or_double(dt_fit, "")$odds_ratio_income_x2,
              la_sizing$implied_la_stores[la_sizing$benchmark == "Chicago"]),
  deck_value = c(3240, 1600, 1640, 846, 0.5871, 0.4002, 78.353, 0.3642, 0.4660, 0.4570, 0.3811,
                 0.4096, 0.4959, 105.07, 115.60, 0.5158, 3.579, 0.2226, 534.5),
  tolerance  = c(0, 0, 0, 0, 0.001, 0.001, 0.01, 0.001, 0.001, 0.001, 0.001,
                 0.001, 0.001, 0.05, 0.05, 0.001, 0.005, 0.001, 0.5)
)
check$result <- ifelse(abs(check$r_value - check$deck_value) <= check$tolerance, "OK", "CHECK")
section("15. R results vs. the numbers on our slides")
print(check[, c("item", "r_value", "deck_value", "result")], digits = 5, row.names = FALSE)
cat("\n", sum(check$result == "OK"), "of", nrow(check), "checks match.\n")
save_csv(check, "check_vs_slides.csv")
} else {
  section("15. Check vs. slides skipped")
  cat("The slide numbers are from the 5-city version. Set CITY_SET <- 5 to run the check.\n")
}

sink()
message("Done. Tables, charts and results_log.txt are in the '", OUT, "' folder.")
