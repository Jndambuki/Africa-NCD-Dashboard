# Exploring the Burden of Non-Communicable Diseases (NCDs) in Africa, 1990-2019
# R Shiny dashboard (shinydashboard layout)
#

library(shiny)
library(shinydashboard)
library(sf)
library(dplyr)
library(tidyr)
library(ggplot2)
library(plotly)
library(DT)
library(shinycssloaders)   # loading spinner while a chart draws

# ---- Data -------------------------------------------------------------------
africa     <- readRDS("data/africa.rds")
ncd        <- readRDS("data/ncd.rds")
benchmarks <- readRDS("data/benchmarks.rds")

diseases  <- sort(unique(ncd$disease))
countries <- sort(unique(ncd$country))
yr_min    <- min(ncd$year)
yr_max    <- max(ncd$year)

# Label positions for the map: country code at a point inside each country.
# Very small countries are left unlabelled so labels don't overlap.
map_labels <- suppressWarnings(africa |> st_point_on_surface())
map_labels <- map_labels |>
  mutate(area = as.numeric(st_area(africa)),
         lon = st_coordinates(map_labels)[, 1],
         lat = st_coordinates(map_labels)[, 2]) |>
  st_drop_geometry() |>
  filter(area > 6e10, code %in% ncd$code)

# Wide version (one row per country-year), as in the original dataset
ncd_wide <- ncd |>
  select(Country = country, Code = code, Year = year, disease, dalys) |>
  mutate(dalys = round(dalys)) |>
  pivot_wider(names_from = disease, values_from = dalys)

fmt_num <- function(x) format(round(x), big.mark = ",", scientific = FALSE)

# Links shown in the header (replace with your own)
link_github   <- "https://github.com/Jndambuki"
link_linkedin <- "https://www.linkedin.com/in/jane-ndambuki"
link_source   <- "https://github.com/Jndambuki/Africa-NCD-Dashboard"

# ---- Header -------------------------------------------------------------------
header <- dashboardHeader(
  title = "Exploring the Burden of NCDs in Africa, 1990-2019",
  titleWidth = 520,
  tags$li(class = "dropdown",
          tags$a(href = link_github, target = "_blank", icon("github"), "My GitHub")),
  tags$li(class = "dropdown",
          tags$a(href = link_linkedin, target = "_blank", icon("linkedin"), "My Profile")),
  tags$li(class = "dropdown",
          tags$a(href = link_source, target = "_blank", icon("code"), "Source Code"))
)

# ---- Sidebar ------------------------------------------------------------------
sidebar <- dashboardSidebar(
  width = 260,
  sidebarMenu(
    id = "sidebar",
    menuItem("Dataset", tabName = "data", icon = icon("database")),
    menuItem("Visualization", tabName = "viz", icon = icon("chart-line")),

    # Inputs that appear under "Visualization", depending on the open tab
    conditionalPanel(
      "input.sidebar == 'viz' && input.viz_tabs != 'relationship'",
      selectInput("disease", "Select the disease group", diseases,
                  selected = "Cardiovascular diseases")
    ),
    conditionalPanel(
      "input.sidebar == 'viz' && (input.viz_tabs == 'country' ||
       input.viz_tabs == 'distribution' || input.viz_tabs == 'correlation')",
      sliderInput("year", "Select the year", yr_min, yr_max, yr_max,
                  step = 1, sep = "")
    ),
    conditionalPanel(
      "input.sidebar == 'viz' && input.viz_tabs == 'trends'",
      selectizeInput("trend_countries", "Select countries (up to 6)", countries,
                     selected = c("Kenya", "Uganda", "Tanzania", "Nigeria"),
                     multiple = TRUE, options = list(maxItems = 6))
    ),
    conditionalPanel(
      "input.sidebar == 'viz' && input.viz_tabs == 'relationship'",
      selectInput("var_x", "Select the X variable", diseases,
                  selected = "Diabetes and kidney diseases"),
      selectInput("var_y", "Select the Y variable", diseases,
                  selected = "Cardiovascular diseases"),
      sliderInput("rel_year", "Select the year", yr_min, yr_max, yr_max,
                  step = 1, sep = "")
    ),

    menuItem("Choropleth Map", tabName = "map", icon = icon("map"))
  )
)

# ---- Body ----------------------------------------------------------------------
body <- dashboardBody(
  tags$head(tags$style(HTML("
    .content-wrapper { background-color: #ecf0f5; }
    .about-text { font-size: 15px; line-height: 1.65; }
    .about-text h3 { margin-top: 0; }
    .small-note { font-size: 12px; color: #777; }
    .nav-tabs-custom > .nav-tabs > li > a { font-weight: 500; }
    .shiny-text-output pre, pre { font-size: 12px; }
  "))),

  tabItems(

    # ===== Dataset =====
    tabItem(
      tabName = "data",
      fluidRow(
        tabBox(
          id = "data_tabs", width = 12,
          tabPanel(
            "About", icon = icon("address-card"),
            fluidRow(
              column(
                width = 5,
                tags$img(src = "ncd.png", width = "100%",
                         alt = "Map of Africa shaded by growth in NCD burden since 1990"),
                p(class = "small-note", style = "text-align:center; margin-top:6px;",
                  "Non Communicable diseases")
              ),
              column(
                width = 7, class = "about-text",
                h3("About the dataset"),
                p(HTML(paste0(
                  "This dashboard explores the burden of non-communicable diseases ",
                  "(NCDs) in <b>", length(countries), "</b> African countries from ",
                  yr_min, " to ", yr_max, ". NCDs include heart disease, cancers, ",
                  "diabetes, chronic respiratory disease and mental disorders, and are a ",
                  "growing share of ill health in Africa."))),
                p(HTML(paste0(
                  "The burden is measured in <b>disability-adjusted life years (DALYs)</b>. ",
                  "One DALY is one year of healthy life lost, either through early ",
                  "death or through living with illness or disability. The data covers ",
                  "12 NCD groups, for both sexes and all ages."))),
                p(HTML(paste0(
                  "Totals grow with population size, so the dashboard also uses each ",
                  "disease's <b>share of a country's total NCD burden</b>, which compares ",
                  "countries more fairly."))),
                h4("Source"),
                p("Institute for Health Metrics and Evaluation (IHME), Global Burden of ",
                  "Disease Study 2019, via Our World in Data. Country boundaries: ",
                  "Natural Earth."),
                p(class = "small-note",
                  "Limitations: GBD figures are modelled estimates with uncertainty. ",
                  "No population data is included therefore growth in totals partly reflects ",
                  "population growth and ageing. Somaliland and Western Sahara are not ",
                  "estimated separately.")
              )
            )
          ),
          tabPanel("Data", icon = icon("table"), DTOutput("data_table")),
          tabPanel("Structure", icon = icon("sitemap"), verbatimTextOutput("structure")),
          tabPanel("Summary Stats", icon = icon("chart-pie"), verbatimTextOutput("summary"))
        )
      )
    ),

    # ===== Visualization =====
    tabItem(
      tabName = "viz",
      fluidRow(
        tabBox(
          id = "viz_tabs", width = 12,

          tabPanel(
            "NCD Burden by Country", value = "country",
            fluidRow(
              box(title = textOutput("top5_title"), width = 6, status = "primary",
                  solidHeader = TRUE, collapsible = TRUE, collapsed = TRUE,
                  tableOutput("top5")),
              box(title = textOutput("low5_title"), width = 6, status = "primary",
                  solidHeader = TRUE, collapsible = TRUE, collapsed = TRUE,
                  tableOutput("low5"))
            ),
            withSpinner(plotlyOutput("country_bar", height = 520))
          ),

          tabPanel(
            "Distribution", value = "distribution",
            fluidRow(
              column(7, plotlyOutput("histogram", height = 450)),
              column(5, plotlyOutput("boxplot", height = 450))
            )
          ),

          tabPanel(
            "Correlation Matrix", value = "correlation",
            withSpinner(plotlyOutput("corr", height = 620)),
            p(class = "small-note",
              "Correlation between disease shares across countries. Shares add up to ",
              "100%, so some negative correlation is built in.")
          ),

          tabPanel(
            "Trends over Time", value = "trends",
            plotlyOutput("trend_share", height = 400),
            plotlyOutput("trend_dalys", height = 400)
          ),

          tabPanel(
            "Relationship among Disease Groups", value = "relationship",
            radioButtons("smooth", "Select smooth method", c("loess", "lm"),
                         selected = "lm", inline = TRUE),
            withSpinner(plotOutput("scatter", height = 520))
          )
        )
      )
    ),

    # ===== Choropleth Map =====
    tabItem(
      tabName = "map",
      fluidRow(
        box(
          width = 12,
          fluidRow(
            column(4, selectInput("map_disease", "Select disease group", diseases,
                                  selected = "Cardiovascular diseases")),
            column(4, radioButtons("map_measure", "Select measure",
                                   c("Share of NCD burden (%)" = "share",
                                     "Total DALYs" = "dalys"), inline = TRUE)),
            column(4, sliderInput("map_year", "Select year (press play to animate)",
                                  yr_min, yr_max, yr_max, step = 1, sep = "",
                                  animate = animationOptions(interval = 900)))
          ),
          withSpinner(plotOutput("map_plot", height = "680px")),
          p(class = "small-note",
            "Countries are labelled with their ISO3 codes; very small countries are unlabelled. ",
            "The colour scale is fixed across years so the animation shows real change.")
        )
      )
    )
  )
)

ui <- dashboardPage(header, sidebar, body, skin = "blue",
                    title = "NCD Burden in Africa")

# ---- Server ----------------------------------------------------------------------
server <- function(input, output, session) {

  # ===== Dataset =====
  output$data_table <- renderDT(
    datatable(ncd_wide, rownames = FALSE,
              options = list(pageLength = 10, scrollX = TRUE)) |>
      formatRound(columns = diseases, digits = 0, mark = ",")
  )
  output$structure <- renderPrint(str(ncd_wide))
  output$summary   <- renderPrint(summary(ncd_wide |> select(-Country, -Code)))

  # ===== Visualization =====
  sel <- reactive(ncd |> filter(disease == input$disease, year == input$year))

  output$top5_title <- renderText(paste("5 countries with the highest share:", input$disease))
  output$low5_title <- renderText(paste("5 countries with the lowest share:", input$disease))

  five <- function(d) {
    d |> transmute(Country = country,
                   `Share of NCD burden (%)` = sprintf("%.1f", share),
                   DALYs = fmt_num(dalys))
  }
  output$top5 <- renderTable(five(sel() |> slice_max(share, n = 5)),
                             striped = TRUE, width = "100%")
  output$low5 <- renderTable(five(sel() |> slice_min(share, n = 5)),
                             striped = TRUE, width = "100%")

  output$country_bar <- renderPlotly({
    d <- sel() |> arrange(desc(share)) |>
      mutate(country = factor(country, levels = country),
             col = ifelse(country == "Kenya", "#c0392b", "#3c8dbc"))
    plot_ly(d, x = ~country, y = ~share, type = "bar",
            marker = list(color = ~col),
            customdata = ~fmt_num(dalys),
            hovertemplate = "%{x}<br>%{y:.1f}% of NCD burden<br>%{customdata} DALYs<extra></extra>") |>
      layout(title = paste0("Share of NCD burden from ", tolower(input$disease),
                            " by country, ", input$year),
             xaxis = list(title = "", tickangle = -60),
             yaxis = list(title = "Share of NCD DALYs (%)")) |>
      config(displaylogo = FALSE)
  })

  output$histogram <- renderPlotly({
    plot_ly(sel(), x = ~share, type = "histogram", nbinsx = 15,
            marker = list(color = "#3c8dbc", line = list(color = "white", width = 1)),
            hovertemplate = "%{x}%: %{y} countries<extra></extra>") |>
      layout(title = paste("Distribution across countries,", input$year),
             xaxis = list(title = "Share of NCD DALYs (%)"),
             yaxis = list(title = "Number of countries")) |>
      config(displaylogo = FALSE)
  })

  output$boxplot <- renderPlotly({
    d <- ncd |> filter(disease == input$disease,
                       year %in% unique(c(yr_min, 2000, 2010, input$year)))
    plot_ly(d, x = ~factor(year), y = ~share, type = "box", text = ~country,
            marker = list(color = "#3c8dbc"), line = list(color = "#1f5f8b"),
            hoverinfo = "y+text") |>
      layout(title = "How the spread has changed",
             xaxis = list(title = "Year"),
             yaxis = list(title = "Share of NCD DALYs (%)")) |>
      config(displaylogo = FALSE)
  })

  output$corr <- renderPlotly({
    w <- ncd |> filter(year == input$year) |>
      select(country, disease, share) |>
      pivot_wider(names_from = disease, values_from = share)
    cm <- round(cor(w[, -1]), 2)
    plot_ly(x = colnames(cm), y = rownames(cm), z = cm, type = "heatmap",
            colors = colorRamp(c("#2166ac", "#f7f7f7", "#b2182b")),
            zmin = -1, zmax = 1, text = cm, texttemplate = "%{text}",
            hovertemplate = "%{x}<br>%{y}<br>r = %{z}<extra></extra>") |>
      layout(title = paste("Correlation between disease shares,", input$year),
             xaxis = list(tickangle = -40), yaxis = list(autorange = "reversed"),
             margin = list(l = 230, b = 200)) |>
      config(displaylogo = FALSE)
  })

  trend_data <- reactive({
    req(input$trend_countries)
    bind_rows(ncd |> filter(country %in% input$trend_countries),
              benchmarks |> filter(country == "Sub-Saharan Africa (WB)")) |>
      filter(disease == input$disease)
  })

  # Same colour for each country in both trend charts
  trend_lines <- function(d, y, title, ytitle, hover) {
    pal <- c("#e41a1c", "#377eb8", "#4daf4a", "#984ea3", "#ff7f00", "#a65628")
    cols <- c(setNames(pal[seq_along(input$trend_countries)], input$trend_countries),
              "Sub-Saharan Africa (WB)" = "#7f7f7f")
    p <- plot_ly()
    for (cn in intersect(names(cols), unique(d$country))) {
      dd <- d[d$country == cn, ]
      p <- p |> add_trace(
        x = dd$year, y = dd[[y]], name = cn, type = "scatter", mode = "lines+markers",
        line = list(color = cols[[cn]], width = 2.5,
                    dash = if (cn == "Sub-Saharan Africa (WB)") "dash" else "solid"),
        marker = list(color = cols[[cn]], size = 4), hovertemplate = hover)
    }
    p |> layout(title = title, xaxis = list(title = ""), yaxis = list(title = ytitle)) |>
      config(displaylogo = FALSE)
  }

  output$trend_share <- renderPlotly(
    trend_lines(trend_data(), "share",
                paste0(input$disease, ": share of NCD burden"), "Share (%)",
                "%{x}: %{y:.1f}%<extra>%{fullData.name}</extra>")
  )

  output$trend_dalys <- renderPlotly(
    trend_lines(trend_data() |> filter(country != "Sub-Saharan Africa (WB)"), "dalys",
                paste0(input$disease, ": total DALYs"), "DALYs",
                "%{x}: %{y:,.0f}<extra>%{fullData.name}</extra>")
  )

  output$scatter <- renderPlot({
    validate(need(input$var_x != input$var_y, "Please pick two different disease groups."))
    w <- ncd |> filter(year == input$rel_year) |>
      select(country, disease, share) |>
      pivot_wider(names_from = disease, values_from = share)
    w$x <- w[[input$var_x]]; w$y <- w[[input$var_y]]
    r <- cor(w$x, w$y)
    ggplot(w, aes(x, y)) +
      geom_smooth(method = input$smooth, formula = y ~ x, colour = "#3c8dbc",
                  fill = "grey70") +
      geom_point(size = 2.5, colour = "grey20") +
      geom_point(data = subset(w, country == "Kenya"), colour = "#c0392b", size = 4) +
      geom_text(data = subset(w, country == "Kenya"), aes(label = country),
                colour = "#c0392b", vjust = -1, fontface = "bold") +
      labs(title = sprintf("Relation between %s and %s, %d (r = %.2f)",
                           input$var_x, input$var_y, input$rel_year, r),
           x = paste(input$var_x, "(% of NCD burden)"),
           y = paste(input$var_y, "(% of NCD burden)")) +
      theme_grey(base_size = 14) +
      theme(plot.title = element_text(hjust = 0.5, size = 14))
  })

  # ===== Choropleth Map =====
  # Choropleth map drawn with ggplot (same approach as the US Arrests dashboard)
  output$map_plot <- renderPlot({
    m <- input$map_measure
    d <- africa |>
      left_join(ncd |> filter(year == input$map_year, disease == input$map_disease) |>
                  select(code, value = all_of(m)), by = "code")
    rng <- range(ncd[[m]][ncd$disease == input$map_disease])  # fixed across years
    legend_title <- if (m == "share") "Share of NCD burden (%)" else "DALYs"

    ggplot(d) +
      geom_sf(aes(fill = value), colour = "black", linewidth = 0.3) +
      scale_fill_gradient(low = "#73A5C6", high = "#001B3A", limits = rng,
                          na.value = "grey85", name = legend_title,
                          labels = if (m == "share") waiver() else scales::label_comma()) +
      geom_text(data = map_labels, aes(lon, lat, label = code),
                colour = "white", size = 3.2, fontface = "bold") +
      labs(title = paste0("Choropleth map of ", tolower(input$map_disease),
                          if (m == "share") " (share of NCD burden)" else " (total DALYs)",
                          " in Africa, ", input$map_year)) +
      guides(fill = guide_colourbar(title.position = "top")) +
      coord_sf(xlim = c(-19, 53), ylim = c(-36, 38), expand = FALSE, datum = NA) +
      theme_void(base_size = 14) +
      theme(plot.title = element_text(face = "bold", size = 18, hjust = 0.5,
                                      margin = margin(b = 10)),
            legend.position = c(0.2, 0.12),
            legend.direction = "horizontal",
            legend.key.width = unit(1.6, "cm"),
            legend.title = element_text(size = 11),
            plot.margin = margin(10, 10, 10, 10))
  })
}

shinyApp(ui, server)
