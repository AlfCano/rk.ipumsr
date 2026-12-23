// this code was generated using the rkwarddev package.
// perhaps don't make changes here, but in the rkwarddev script instead!



function preprocess(is_preview){
	// add requirements etc. here
	echo("require(ipumsr)\n");	echo("require(dplyr)\n");
}

function calculate(is_preview){
	// read in variables from dialog


	// the R code to be evaluated
	
      var api = getValue('ipumsi_inp_apikey');
      var ow_api = getValue('ipumsi_chk_over') === 'TRUE';
      var extra_vars = getValue('ipumsi_mat_vars.0');
      var do_factors = getValue('ipumsi_chk_factors') === 'TRUE';
      var do_varlbl = getValue('ipumsi_chk_varlbl') === 'TRUE';
      var col_code = 'ipumsi';

      if (api !== '') {
        if (ow_api) {
          echo("set_ipums_api_key('" + api + "', save = TRUE, overwrite = TRUE)\n\n");
        } else {
          echo("set_ipums_api_key('" + api + "', save = TRUE)\n\n");
        }
      }

      echo("var_list <- character(0)\n");

      if (getValue('ipumsi_chk_base') === 'TRUE') { echo("var_list <- c(var_list, 'YEAR', 'AGE', 'SEX')\n"); }
      if (getValue('ipumsi_chk_mig') === 'TRUE')  { echo("var_list <- c(var_list, 'BPLCOUNTRY', 'CITIZEN', 'NATIVITY')\n"); }
      if (getValue('ipumsi_chk_econ') === 'TRUE') { echo("var_list <- c(var_list, 'EDATTAIN', 'EMPSTAT')\n"); }
    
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


      var raw_samps = getValue('ipumsi_mat_samps.0');
      var clean_samps = raw_samps === '' ? [] : raw_samps.split('\n').map(function(s){ return s.trim().toLowerCase(); }).filter(function(s){ return s !== ''; });
      echo("samples_list <- " + (clean_samps.length > 0 ? "c('" + clean_samps.join("', '") + "')" : "character(0)") + "\n");
    
      echo("if (length(samples_list) == 0) stop('Please provide at least one Sample ID (use Browse IPUMS Samples).')\n\n");

      echo("ext_def <- define_extract_micro(\n");
      echo("  collection = '" + col_code + "',\n");
      echo("  description = 'RKWard IPUMS " + col_code.toUpperCase() + " Extract',\n");
      echo("  samples = samples_list,\n");

      echo("  variables = var_list\n");
      echo(")\n\n");

      echo("cat('Submitting extract to IPUMS (" + col_code.toUpperCase() + ")... This may take a moment.\\n')\n");
      echo("ipumsi_data <- read_ipums_micro(download_extract(wait_for_extract(submit_extract(ext_def))))\n\n");

      if (do_factors) {
        echo("ipumsi_data <- ipumsi_data %>% dplyr::mutate(dplyr::across(where(haven::is.labelled), ipumsr::as_factor))\n\n");
      }

      echo("ipumsi_data <- as.data.frame(ipumsi_data)\n\n");

      if (do_varlbl) {
        echo("for (col_name in names(ipumsi_data)) {\n");
        echo("  lbl <- attr(ipumsi_data[[col_name]], 'label')\n");
        echo("  if (!is.null(lbl)) {\n");
        echo("    attr(ipumsi_data[[col_name]], 'variable.label') <- lbl\n");
        echo("    attr(ipumsi_data[[col_name]], '.rk.meta') <- list(label = lbl)\n");
        echo("  }\n");
        echo("}\n\n");
      }
    
}

function printout(is_preview){
	// printout the results
	
      echo("cat('========================================\\n')\n");
      echo("cat(' IPUMS INTERNATIONAL DOWNLOAD SUCCESSFUL\\n')\n");
      echo("cat('========================================\\n')\n");
      echo("cat('Data saved to workspace object: " + getValue('ipumsi_save_result') + "\\n')\n");
    
	//// save result object
	// read in saveobject variables
	var ipumsiSaveResult = getValue("ipumsi_save_result");
	var ipumsiSaveResultActive = getValue("ipumsi_save_result.active");
	var ipumsiSaveResultParent = getValue("ipumsi_save_result.parent");
	// assign object to chosen environment
	if(ipumsiSaveResultActive) {
		echo(".GlobalEnv$" + ipumsiSaveResult + " <- ipumsi_data\n");
	}

}

