# Outlines, centers and shared borders of the counties of Minnesota,
# for the spatial statistics chapter.
#
# The outlines come from the `maps` package, which isn't in `renv.lock`:
# the chapter reads only the file that this script writes.
# Install `maps` to run this script again.
#
# check-one-function-per-file: allow-multiple

load(here::here("inst/extdata/radon.rda"))

county_map <- maps::map("county", "minnesota", plot = FALSE, fill = TRUE)
simplify_name <- function(x) gsub("[^a-z]", "", tolower(x))
map_name <- sub("minnesota,", "", county_map$names)

# use the spelling of the radon data for the counties that are in it
in_radon <- match(simplify_name(map_name), simplify_name(levels(radon$county)))
stopifnot(sum(!is.na(in_radon)) == nlevels(radon$county))
county <- ifelse(
  is.na(in_radon),
  tools::toTitleCase(map_name),
  levels(radon$county)[in_radon]
)

# `maps` separates the outlines with missing values
is_break <- is.na(county_map$x)
polygon <- cumsum(is_break) + 1
outlines <- data.frame(
  county = county[polygon],
  longitude = county_map$x,
  latitude = county_map$y
)[!is_break, ]
stopifnot(length(unique(outlines$county)) == length(county))

# kilometers east and north of 46 degrees north, 94.5 degrees west,
# near enough for an area the size of one state
km_per_degree <- 111.32
outlines$east <- (outlines$longitude + 94.5) *
  cos(46 * pi / 180) * km_per_degree
outlines$north <- (outlines$latitude - 46) * km_per_degree

# the center (centroid) of each outline
center <- function(outline) {
  x <- outline$east
  y <- outline$north
  following <- c(seq_along(x)[-1], 1)
  cross <- x * y[following] - x[following] * y
  c(
    east = sum((x + x[following]) * cross),
    north = sum((y + y[following]) * cross)
  ) / (3 * sum(cross))
}
by_county <- split(outlines, factor(outlines$county, levels = county))
centers <- data.frame(county = county, t(sapply(by_county, center)))

# two counties are neighbors if their outlines share at least two points
points <- lapply(
  by_county,
  function(outline) {
    unique(paste(round(outline$longitude, 4), round(outline$latitude, 4)))
  }
)
shared <- outer(
  seq_along(points),
  seq_along(points),
  Vectorize(function(i, j) sum(points[[i]] %in% points[[j]]))
)
neighbors <- 1 * (shared >= 2)
diag(neighbors) <- 0
dimnames(neighbors) <- list(county, county)
stopifnot(isSymmetric(neighbors), rowSums(neighbors) > 0)

rownames(centers) <- rownames(outlines) <- NULL
saveRDS(
  list(
    outlines = outlines[c("county", "east", "north")],
    centers = centers,
    neighbors = neighbors
  ),
  here::here("inst/extdata/minnesota_counties.rds")
)
