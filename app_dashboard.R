library(shiny)
library(dplyr)
library(tidyr)
library(ggplot2)
library(bslib)
library(here)

# Load data
df_all_groups <- read.csv(here("Daten", "Daten_cleaned", "df_all_groups.csv"))
df_all_countries <- read.csv(here("Daten", "Daten_cleaned", "df_all_countries.csv"))

my_theme <- bs_theme(
  bg = "#e8e9ea",       # Background color
  fg = "#212529",       # Text color
  primary = "#00008B",  # Primary buttons / highlights
  secondary = "#e74c3c",
  success = "#2ecc71",
  info = "#3498db",
  warning = "#f39c12",
  danger = "#e74c3c"
)


# UI
ui <- fluidPage(
  theme = my_theme, 
  
  titlePanel("What influences happiness?"),
  
  br(),
  
  # -----------------------------------------------------
  # Global settings
  # -----------------------------------------------------
  fluidRow(
    column(12, 
           radioButtons("data_type", "Data source",
                        choices = list("Countries" = "countries",
                                       "Country income groups" = "groups"),
                        selected = "countries",
                        inline = TRUE) 
    )
  ),
  
  tags$hr(), 
  
  # -----------------------------------------------------
  # Tabsets settings
  # -----------------------------------------------------
  
  tabsetPanel(
    
    # --- Scatter plot tab ---
    tabPanel("Main Plot",
             sidebarLayout(
               sidebarPanel(
                 selectInput("scatter_xvar", "X variable", choices = NULL, selected = NULL),
                 selectInput("scatter_yvar", "Y variable", choices = NULL, selected = NULL),
                 checkboxInput("show_smooth", "Show smoothing line", value = TRUE),
                 
                 tags$span("Countries",
                           styles = "font-size: 16pt"),
                 div(style = "margin-bottom: 10px;"),
                 actionButton("scatter_toggle_countries", "Select/Unselect all Countries"),
                 div(style = "margin-bottom: 16px;"),
                 
                 selectInput("scatter_countries", label = NULL ,choices = NULL, selected = NULL, multiple = TRUE),
                 sliderInput("scatter_year_slider", "Year range (slider)",
                             min = min(df_all_groups$year, na.rm = TRUE), max = max(df_all_groups$year, na.rm = TRUE),
                             value = c(min(df_all_groups$year, na.rm = TRUE), max(df_all_groups$year, na.rm = TRUE)), step = 1),
                 numericInput("scatter_year_min", "Year min", value = min(df_all_groups$year, na.rm = TRUE)),
                 numericInput("scatter_year_max", "Year max", value = max(df_all_groups$year, na.rm = TRUE))
               ),
               mainPanel(
                 plotOutput("scatter_plot")
               )
             )
    ),
    
    # --- Line plot tab ---
    tabPanel("Comparison View",
             sidebarLayout(
               sidebarPanel(
                 selectInput("line_xvar", "X variable", choices = NULL, selected = NULL),
                 selectInput("line_yvar", "Y variable", choices = NULL, selected = NULL),
                 
                 tags$span("Countries",
                           styles = "font-size: 16pt"),
                 div(style = "margin-bottom: 10px;"),
                 actionButton("line_toggle_countries", "Select/Unselect all Countries"),
                 div(style = "margin-bottom: 16px;"),
                 
                 selectInput("line_countries", label = NULL, choices = NULL, selected = NULL, multiple = TRUE),
                 sliderInput("line_year_slider", "Year range (slider)",
                             min = min(df_all_groups$year, na.rm = TRUE), max = max(df_all_groups$year, na.rm = TRUE),
                             value = c(min(df_all_groups$year, na.rm = TRUE), max(df_all_groups$year, na.rm = TRUE)), step = 1),
                 numericInput("line_year_min", "Year min", value = min(df_all_groups$year, na.rm = TRUE)),
                 numericInput("line_year_max", "Year max", value = max(df_all_groups$year, na.rm = TRUE))
               ),
               mainPanel(
                 plotOutput("line_plot")
               )
             )
    ),
    
    # --- Stacked line plots tab ---
    tabPanel("Detail view",
             sidebarLayout(
               sidebarPanel(
                 selectInput("stacked_country", "Country", choices = NULL, selected = NULL),
                 checkboxGroupInput("stacked_variables", "Variables to plot",
                                    choices = c("happiness_score", "gdp_per_capita", "avg_schooling_years", "life_expectancy_years"),
                                    selected = c("happiness_score", "gdp_per_capita", "avg_schooling_years", "life_expectancy_years")),
                 sliderInput("stacked_year_slider", "Year range (slider)",
                             min = min(df_all_groups$year, na.rm = TRUE), max = max(df_all_groups$year, na.rm = TRUE),
                             value = c(min(df_all_groups$year, na.rm = TRUE), max(df_all_groups$year, na.rm = TRUE)), step = 1),
                 numericInput("stacked_year_min", "Year min", value = min(df_all_groups$year, na.rm = TRUE)),
                 numericInput("stacked_year_max", "Year max", value = max(df_all_groups$year, na.rm = TRUE))
               ),
               mainPanel(
                 plotOutput("stacked_plot")
               )
             )
             )
    )
  )

# Server
server <- function(input, output, session) {
  
  # Globale Variablen
  
  # dynamically load correct data set
  data_to_work <- reactive({
    req(input$data_type) 
    
    if (input$data_type == "countries") {
      return(df_all_countries)
    } else {
      return(df_all_groups)
    }
  })
  
  # set default choices based on dynamic dataset
  observeEvent(data_to_work(), {
    
    current_data <- data_to_work()
    new_country_choices <- unique(current_data$country)
    
    
    numeric_cols <- names(current_data)[sapply(current_data, is.numeric)]
    
    # handle default countries/groups correctly
    desired_default_country_selection <- c("Switzerland", "Brazil")
    
    valid_selection <- intersect(new_country_choices, desired_default_country_selection)
    
    if (length(valid_selection) == 0) {
      
      # If valid_selection is empty select first two elements
      if (length(new_country_choices) > 0) {
        final_selection <- new_country_choices[1:2] 
      } else {
        # Exception case
        final_selection <- NULL
      }
    } else { # desired_country selection is valid
      final_selection <- valid_selection
    }
    
    
    # Countries
    updateSelectInput(session, "scatter_countries", 
                      choices = new_country_choices, 
                      selected = new_country_choices[1:length(new_country_choices)])
    updateSelectInput(session, "line_countries", 
                      choices = new_country_choices, 
                      selected = final_selection[1:2])
    updateSelectInput(session, "stacked_country", 
                      choices = new_country_choices, 
                      selected = final_selection[2])
    
    
    
    # Spezifische Standardvariablen
    
    # scatter
    updateSelectInput(session, "scatter_xvar", 
                      choices = numeric_cols, 
                      selected = "avg_schooling_years")
    updateSelectInput(session, "scatter_yvar", 
                      choices = numeric_cols, 
                      selected = "happiness_score")
    
    # line
    updateSelectInput(session, "line_xvar", 
                      choices = numeric_cols, 
                      selected = "year")
    updateSelectInput(session, "line_yvar", 
                      choices = numeric_cols, 
                      selected = "happiness_score")
  })
  
  
  # --- Scatter plot ---
  
  # Toggle select/unselect all countries
  observeEvent(input$scatter_toggle_countries, {
    countries <- unique(data_to_work()$country)
    if(setequal(input$scatter_countries, countries)) {
      updateSelectInput(session, "scatter_countries", selected = character(0))
    } else {
      updateSelectInput(session, "scatter_countries", selected = countries)
    }
  })
  
  # Keep slider and numeric inputs in sync
  observe({
    updateSliderInput(session, "scatter_year_slider",
                      value = c(input$scatter_year_min, input$scatter_year_max))
  })
  observe({
    updateNumericInput(session, "scatter_year_min", value = input$scatter_year_slider[1])
    updateNumericInput(session, "scatter_year_max", value = input$scatter_year_slider[2])
  })
  
  filtered_scatter <- reactive({
    req(input$scatter_countries)
    data_to_work() %>%
      filter(year >= input$scatter_year_min & year <= input$scatter_year_max,
             country %in% input$scatter_countries)
  })
  
  output$scatter_plot <- renderPlot({
    df <- filtered_scatter()
    p <- ggplot(df, aes_string(x = input$scatter_xvar, y = input$scatter_yvar)) +
      geom_point() +
      labs(title = "Scatter plot")
    
    if(input$show_smooth) {
      p <- p + geom_smooth()
    }
    
    p
  })
  
  # --- Line plot ---
  
  observeEvent(input$line_toggle_countries, {
    countries <- unique(data_to_work()$country)
    if(setequal(input$line_countries, countries)) {
      updateSelectInput(session, "line_countries", selected = character(0))
    } else {
      updateSelectInput(session, "line_countries", selected = countries)
    }
  })
  
  observe({
    updateSliderInput(session, "line_year_slider",
                      value = c(input$line_year_min, input$line_year_max))
  })
  observe({
    updateNumericInput(session, "line_year_min", value = input$line_year_slider[1])
    updateNumericInput(session, "line_year_max", value = input$line_year_slider[2])
  })
  
  filtered_line <- reactive({
    req(input$line_countries)
    data_to_work() %>%
      filter(year >= input$line_year_min & year <= input$line_year_max,
             country %in% input$line_countries)
  })
  
  output$line_plot <- renderPlot({
    df <- filtered_line()
    ggplot(df, aes_string(x = input$line_xvar, y = input$line_yvar, color = "country")) +
      geom_line() +
      labs(title = "Line plot")
  })
  
  # --- Stacked line plots ---
  
  observe({
    updateSliderInput(session, "stacked_year_slider",
                      value = c(input$stacked_year_min, input$stacked_year_max))
  })
  observe({
    updateNumericInput(session, "stacked_year_min", value = input$stacked_year_slider[1])
    updateNumericInput(session, "stacked_year_max", value = input$stacked_year_slider[2])
  })
  
  filtered_stacked <- reactive({
    data_to_work() %>%
      filter(year >= input$stacked_year_min & year <= input$stacked_year_max,
             country == input$stacked_country)
  })
  
  output$stacked_plot <- renderPlot({
    req(input$stacked_variables)
    
    df <- filtered_stacked() %>%
      pivot_longer(cols = input$stacked_variables,
                   names_to = "variable", values_to = "value")
    
    req(nrow(df) > 0)
    
    ggplot(df, aes(x = year, y = value, color = variable)) +
      geom_line() +
      facet_wrap(~ variable, ncol = 1, scales = "free_y") +
      labs(title = "Stacked line plots",
           y = "Value range")
  })
  
}

# Connect ui to server
shinyApp(ui, server)
