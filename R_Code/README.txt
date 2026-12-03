To run, you need to open CovidData.R and CovidByGenre.R

Please include monthly.csv into source folder (R_Code), not the R folder.

--- CovidData.R ---
Gets the graphs and tables for general statistics for all genres.
Line 9: Set date range you're looking for
Line 14: Set which parameters to check (optional)
Line 29: Set the date of the event to highlight. This creates the red line in the graph.
Line 35: Set the date range of the breaks. Set dates for the labels that print in the table.
Run the file.

--- CovidByGenre.R ---
Get graphs and tables for a specific genre. You must run CovidData.R first for this to work.
Line 37: Enter the date of the event you put in CovidData.R
Run the file.
In console, input 'covid_genre([name of genre], min_unique=<min song threshold>)'
min_unique is an optional parameter. Default minimum song threshold per genre is 50.