// this code was generated using the rkwarddev package.
// perhaps don't make changes here, but in the rkwarddev script instead!



function preprocess(is_preview){
	// add requirements etc. here

}

function calculate(is_preview){
	// read in variables from dialog


	// the R code to be evaluated
	
    var data = getValue('slot_data');
    var yr_col = getValue('slot_year.shortname');
    var wt_col = getValue('slot_wt.shortname');
    var new_wt = getValue('inp_new_wt').trim();

    echo("n_years <- length(unique(na.omit(" + data + "[['" + yr_col + "']])))\n");
    echo("cat('========================================\\n')\n");
    echo("cat(' Adjusting weights for', n_years, 'distinct years.\\n')\n");
    echo("cat(' Original Weight:', '" + wt_col + "', '\\n')\n");
    echo("cat(' New Weight:', '" + new_wt + "', '\\n')\n");
    echo("cat('========================================\\n')\n");

    echo(".GlobalEnv$" + data + "[['" + new_wt + "']] <- .GlobalEnv$" + data + "[['" + wt_col + "']] / n_years\n");
  
}

function printout(is_preview){
	// printout the results
	new Header(i18n("Adjust Pooled Weights results")).print();

}

