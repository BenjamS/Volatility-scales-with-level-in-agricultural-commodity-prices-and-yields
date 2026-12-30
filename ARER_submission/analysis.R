# Baseline reconstruction. Called by build.R separately from Quarto.
suppressPackageStartupMessages({
  library(dplyr)
  library(tidyr)
  library(stringr)
})

# One record per line with area code 5000 in column one in these FAO exports.
# Stream World records so the country data need not be held in memory.
world_rows <- function(path) {
  input <- file(path, open = "r")
  on.exit(close(input))
  rows <- readLines(input, n = 1)
  stopifnot(startsWith(rows, "Area Code,"))
  repeat {
    block <- readLines(input, n = 10000, warn = FALSE)
    if (!length(block)) break
    rows <- c(rows, grep('^"?5000"?,', block, value = TRUE, useBytes = TRUE))
  }
  raw <- read.csv(text = rows, stringsAsFactors = FALSE)
  stopifnot(nrow(raw) > 0, all(raw$Area == "World"))
  raw
}

# Original classification rules, including first-match precedence.
categorizeItems <- function(thisDf){
    outDf <- thisDf %>%
  mutate(group = case_when(
    # 1. Animal products
    str_detect(Item, regex("Animal|Dairy|Meat|Bovine|Beef|Pig|Poultry|Sheep|Goat|Milk|Cheese|Butter|Egg|Yoghurt|Whey|Fat of|Honey|Beeswax|Tallow|Ghee|Offal|Lard|Fat|Fatty|Cream|Yoghurt", ignore_case = TRUE)) ~ "Animal products",

    # 2. Cereals & starchy roots
    str_detect(Item, regex("Chicory|Taro|Wheat|Fonio|Rice|Maize|Barley|Oats|Sorghum|Millet|Cereal|Buckwheat|Rye|Grain|Bran|Cassava|Potato|Sweet potatoes|Yams|Roots and Tubers|Starch of|Bread|Pastry|pasta", ignore_case = TRUE)) ~ "Cereals & starchy roots",

    # 3. Fruit & vegetables
    str_detect(Item, regex("Beet pulp|Mangoes|Cucumber|Eggplants (aubergines)|Pumpkins|Lemons|Okra|Papayas|Lettuce|Vegetable|Cherries|Apples|Bananas|Oranges|Grapes|Citrus|Berries|Onions|Tomatoes|Vegetables|Fruit|Juice|Melons|Mushrooms|Asparagus|Cabbages|Pineapples|Plantains|Garlic|Spinach|Peaches|Pears|Apricots|Raisins|Artichoke|Avocado|Cauliflower|Chillies|Carrot|Currants|Dates|Figs|Cider|Plums|Persimmons|Tangerines|Quinces", ignore_case = TRUE)) ~ "Fruit & vegetables",

    # 4. Pulses, nuts, oils
    str_detect(Item, regex("Beans|palm fruit|Peas|Lentils|Chick peas|Pulses|Almonds|Cashew|Walnut|Hazelnut|Nuts|Pistachio|Areca|Oil|Soy|Sunflower|Rape|Palm|Coconut|Olive|Linseed|Sesame|Cake of|Groundnut|Mustard|Castor|Margarine|Copra|Karite|seed", ignore_case = TRUE)) ~ "Pulses, nuts, oils",

    # 5. Sugar & stimulants
    str_detect(Item, regex("Anise|Spice|Hop|Sugar|stimulant|Molasses|Coffee|Tea|Cocoa|Maté|Confectionery|Chocolate|Glucose|Lactose|Alcoholic|Wine|Beer|Beverages|Ethyl alcohol|Cinnamon|Cloves|Ginger|Nutmeg|Malt|Pepper|Vanilla", ignore_case = TRUE)) ~ "Sugar, spices, stimulants",

    # 6. Industrial/non-food
    str_detect(Item, regex("Pyrethrum, dried flowers|Ramie, raw or retted|Sisal, raw|Pellets|Cotton|Wool|Silk|Rubber|Tobacco|Hides|Skins|Abaca|Jute|Coir|Flax|Cigarettes|Cigars|Straw|Hair|Waste|Residues|wax|feed|Hay|forage|materials|Textile|Fibre|cat food", ignore_case = TRUE)) ~ "Industrial/feed/non-food",

    # Default for miscellaneous prep or missed items
    TRUE ~ "Other"
  ))
    return(outDf)
}

series_data <- function(path, elements, units) {
  years <- paste0("Y", 1961:2024)
  world_rows(path) |>
    filter(Element %in% elements, Unit %in% units) |>
    select(Item, Element, all_of(years)) |>
    pivot_longer(all_of(years), names_to = "year", names_prefix = "Y",
                 values_to = "value", names_transform = list(year = as.integer)) |>
    group_by(Item, Element) |>
    filter(n() == 64L, !anyNA(value), all(value != 0)) |>
    ungroup() |>
    pivot_wider(names_from = Element, values_from = value)
}

panel_data <- function(data, field, panel_id) {
  data <- categorizeItems(data) |>
    filter(group != "Other", panel_id != "A" | Item != "Crude Materials nes") |>
    arrange(Item, year) |>
    mutate(level = .data[[field]]) |>
    group_by(Item, group) |>
    filter(all(is.finite(level)))
  stopifnot(all(data$level > 0), all(count(ungroup(data), Item)$n == 64L))
  # Preserve the source's [-1] for baseline comparison.
  # 64 levels, 62 changes, first retained change from 1962 to 1963.
  data |>
    summarise(panel = panel_id, mean_level = mean(level),
              sd_change = sd(diff(level)[-1]),
              mean_log = mean(log(level)), sd_log = sd(log(level)),
              .groups = "drop")
}

model_summary <- function(panel) {
  fits <- list(lm(log(sd_change) ~ log(mean_level), data = panel),
               lm(log(sd_log) ~ mean_log, data = panel))
  bind_rows(lapply(1:2, function(k) {
    fit <- fits[[k]]
    data.frame(figure = k, panel = panel$panel[1], N = nobs(fit),
               slope = unname(coef(fit)[2]), intercept = unname(coef(fit)[1]),
               R2 = summary(fit)$r.squared, adjR2 = summary(fit)$adj.r.squared)
  }))
}

analyse <- function(data_dir, output_dir) {
  if (file.exists(output_dir) || !dir.create(output_dir))
    stop("Choose a new output directory.")
  trade <- series_data(file.path(data_dir, "Trade_CropsLivestock_E_All_Data.csv"),
                       c("Export quantity", "Export value"), c("t", "1000 USD"))
  indices <- readxl::read_xlsx(file.path(data_dir, "CMO-Historical-Data-Annual.xlsx"),
                               sheet = "Annual Indices (Real)", .name_repair = "unique_quiet")
  muv <- indices |> select(year = 1, MUV = 18) |> slice(-(1:8)) |>
    mutate(year = as.integer(year), MUV = as.numeric(MUV))
  base <- mean(muv$MUV[muv$year %in% 2014:2016])
  exports <- inner_join(trade, muv, by = "year") |>
    mutate(price = `Export value` / `Export quantity` * base / MUV)
  output <- series_data(file.path(data_dir, "Production_Crops_Livestock_E_All_Data.csv"),
                        c("Production", "Area harvested", "Yield"), c("t", "ha", "kg/ha"))
  value <- series_data(file.path(data_dir, "Value_of_Production_E_All_Data.csv"),
                       "Gross Production Value (constant 2014-2016 thousand US$)", "1000 USD")
  names(value)[3] <- "VAP"
  production <- inner_join(output, value, by = c("Item", "year")) |>
    mutate(haPrice = 1000 * VAP / `Area harvested`, kgPrice = VAP / Production)
  items <- bind_rows(panel_data(exports, "price", "A"),
                     panel_data(production, "haPrice", "B"),
                     panel_data(production, "kgPrice", "C"),
                     panel_data(production, "Yield", "D"))
  models <- bind_rows(lapply(split(items, items$panel), model_summary))
  stopifnot(!anyDuplicated(items[c("panel", "Item")]), nrow(models) == 8)
  write.csv(items, file.path(output_dir, "items.csv"), row.names = FALSE)
  write.csv(models, file.path(output_dir, "models.csv"), row.names = FALSE)
  print(models, row.names = FALSE)
}
