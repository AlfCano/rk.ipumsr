// this code was generated using the rkwarddev package.
// perhaps don't make changes here, but in the rkwarddev script instead!



function preprocess(is_preview){
	// add requirements etc. here
	echo("require(ipumsr)\n");	echo("require(dplyr)\n");
}

function calculate(is_preview){
	// read in variables from dialog


	// the R code to be evaluated
	
      var api = getValue('hlth_inp_apikey');
      var ow_api = getValue('hlth_chk_over') === 'TRUE';
      var extra_vars = getValue('hlth_mat_vars.0');
      var do_factors = getValue('hlth_chk_factors') === 'TRUE';
      var do_varlbl = getValue('hlth_chk_varlbl') === 'TRUE';
      var col_code = getValue('hlth_col');

      if (api !== '') {
        if (ow_api) {
          echo("set_ipums_api_key('" + api + "', save = TRUE, overwrite = TRUE)\n\n");
        } else {
          echo("set_ipums_api_key('" + api + "', save = TRUE)\n\n");
        }
      }

      echo("var_list <- character(0)\n");

      if (getValue('hlth_chk_base') === 'TRUE') { echo("var_list <- c(var_list, 'YEAR', 'AGE', 'SEX')\n"); }
      if (getValue('hlth_chk_wt') === 'TRUE')   { echo("var_list <- c(var_list, 'PERWEIGHT')\n"); }
    
      if (extra_vars !== '') {
        var clean_ev = extra_vars.split('\n')
          .map(function(s) { return s.trim().toUpperCase(); })
          .filter(function(s) { return s !== ''; });
        if (clean_ev.length > 0) {
          echo("var_list <- c(var_list, c('" + clean_ev.join("', '") + "'))\n");
        }
      }
      echo("var_list <- unique(var_list)\n");
echo("if (length(var_list) == 0) stop('Please select or enter at least one variable.')\n\n");


      var y1 = Math.floor(getValue('hlth_spin_y1'));
      var y2 = Math.floor(getValue('hlth_spin_y2'));
      if (y1 > y2) { var tmp = y1; y1 = y2; y2 = tmp; }
      var samp_pref = (getValue('hlth_col') === 'nhis') ? 'ih' : 'mp';
      echo("years_req <- " + y1 + ":" + y2 + "\n");
      echo("samples_list <- paste0('" + samp_pref + "', years_req)\n");
    
      echo("if (length(samples_list) == 0) stop('Please provide at least one Sample ID (use Browse IPUMS Samples).')\n\n");

      echo("ext_def <- define_extract_micro(\n");
      echo("  collection = '" + col_code + "',\n");
      echo("  description = 'RKWard IPUMS " + col_code.toUpperCase() + " Extract',\n");
      echo("  samples = samples_list,\n");

      if (col_code === 'meps') {
        var r_on = getValue('hlth_rect');
        if (r_on !== 'P') {
          echo("  rectangular_on = '" + r_on + "',\n");
        }
      }
    
      echo("  variables = var_list\n");
      echo(")\n\n");

      echo("cat('Submitting extract to IPUMS (" + col_code.toUpperCase() + ")... This may take a moment.\\n')\n");
      echo("health_data <- read_ipums_micro(download_extract(wait_for_extract(submit_extract(ext_def))))\n\n");

      if (do_factors) {
        echo("health_data <- health_data %>% dplyr::mutate(dplyr::across(where(haven::is.labelled), ipumsr::as_factor))\n\n");
      }

      echo("health_data <- as.data.frame(health_data)\n\n");

      if (do_varlbl) {
        echo("for (col_name in names(health_data)) {\n");
        echo("  lbl <- attr(health_data[[col_name]], 'label')\n");
        echo("  if (!is.null(lbl)) {\n");
        echo("    attr(health_data[[col_name]], 'variable.label') <- lbl\n");
        echo("    attr(health_data[[col_name]], '.rk.meta') <- list(label = lbl)\n");
        echo("  }\n");
        echo("}\n\n");
      }
    
}

function printout(is_preview){
	// printout the results
	
      echo("cat('========================================\\n')\n");
      echo("cat(' IPUMS HEALTH SURVEYS DOWNLOAD SUCCESSFUL\\n')\n");
      echo("cat('========================================\\n')\n");
      echo("cat('Data saved to workspace object: " + getValue('hlth_save_result') + "\\n')\n");
    
	//// save result object
	// read in saveobject variables
	var hlthSaveResult = getValue("hlth_save_result");
	var hlthSaveResultActive = getValue("hlth_save_result.active");
	var hlthSaveResultParent = getValue("hlth_save_result.parent");
	// assign object to chosen environment
	if(hlthSaveResultActive) {
		echo(".GlobalEnv$" + hlthSaveResult + " <- health_data\n");
	}

}

