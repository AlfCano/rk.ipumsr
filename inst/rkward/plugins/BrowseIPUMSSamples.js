// this code was generated using the rkwarddev package.
// perhaps don't make changes here, but in the rkwarddev script instead!



function preprocess(is_preview){
	// add requirements etc. here
	echo("require(ipumsr)\n");	echo("require(dplyr)\n");
}

function calculate(is_preview){
	// read in variables from dialog


	// the R code to be evaluated
	
    var api = getValue('br_inp_apikey');
    var col = getValue('br_col');
    var flt = getValue('br_inp_filter').trim().replace(/'/g, "\\'");

    if (api !== '') {
      echo("set_ipums_api_key('" + api + "', save = TRUE)\n\n");
    }

    echo("ipums_samples_df <- ipumsr::get_sample_info('" + col + "')\n");
    if (flt !== '') {
      echo("ipums_samples_df <- ipums_samples_df %>% dplyr::filter(grepl('" + flt + "', description, ignore.case = TRUE) | grepl('" + flt + "', name, ignore.case = TRUE))\n");
    }
    echo("ipums_samples_df <- as.data.frame(ipums_samples_df)\n");
  
}

function printout(is_preview){
	// printout the results
	
    var col = getValue('br_col').toUpperCase();
    echo("rk.header('IPUMS Samples Catalog: " + col + "', level = 3)\n");
    echo("if (nrow(ipums_samples_df) == 0) {\n");
    echo("  rk.print('No samples matched your filter.')\n");
    echo("} else {\n");
    echo("  rk.results(ipums_samples_df)\n");
    echo("}\n");
  
	//// save result object
	// read in saveobject variables
	var brSaveResult = getValue("br_save_result");
	var brSaveResultActive = getValue("br_save_result.active");
	var brSaveResultParent = getValue("br_save_result.parent");
	// assign object to chosen environment
	if(brSaveResultActive) {
		echo(".GlobalEnv$" + brSaveResult + " <- ipums_samples_df\n");
	}

}

