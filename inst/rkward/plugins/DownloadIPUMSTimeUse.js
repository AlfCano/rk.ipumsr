// this code was generated using the rkwarddev package.
// perhaps don't make changes here, but in the rkwarddev script instead!



function preprocess(is_preview){
	// add requirements etc. here
	echo("require(ipumsr)\n");	echo("require(dplyr)\n");
}

function calculate(is_preview){
	// read in variables from dialog


	// the R code to be evaluated
	
      var api = getValue('tu_inp_apikey');
      var ow_api = getValue('tu_chk_over') === 'TRUE';
      var extra_vars = getValue('tu_mat_vars.0');
      var do_factors = getValue('tu_chk_factors') === 'TRUE';
      var do_varlbl = getValue('tu_chk_varlbl') === 'TRUE';
      var col_code = getValue('tu_col');

      if (api !== '') {
        if (ow_api) {
          echo("set_ipums_api_key('" + api + "', save = TRUE, overwrite = TRUE)\n\n");
        } else {
          echo("set_ipums_api_key('" + api + "', save = TRUE)\n\n");
        }
      }

      echo("var_list <- character(0)\n");

      if (getValue('tu_chk_base') === 'TRUE') { echo("var_list <- c(var_list, 'AGE', 'SEX')\n"); }
    
      if (extra_vars !== '') {
        var clean_ev = extra_vars.split('\n')
          .map(function(s) { return s.trim().toUpperCase(); })
          .filter(function(s) { return s !== ''; });
        if (clean_ev.length > 0) {
          echo("var_list <- c(var_list, c('" + clean_ev.join("', '") + "'))\n");
        }
      }
      echo("var_list <- unique(var_list)\n");
echo("if (length(var_list) == 0) var_list <- NULL\n\n");


      var raw_samps = getValue('tu_mat_samps.0');
      var clean_samps = raw_samps === '' ? [] : raw_samps.split('\n').map(function(s){ return s.trim().toLowerCase(); }).filter(function(s){ return s !== ''; });
      echo("samples_list <- " + (clean_samps.length > 0 ? "c('" + clean_samps.join("', '") + "')" : "character(0)") + "\n");

      var raw_tu = getValue('tu_mat_tuvars.0');
      var clean_tu = raw_tu === '' ? [] : raw_tu.split('\n').map(function(s){ return s.trim().toUpperCase(); }).filter(function(s){ return s !== ''; });
      echo("tu_var_list <- " + (clean_tu.length > 0 ? "c('" + clean_tu.join("', '") + "')" : "NULL") + "\n");
      echo("if (is.null(var_list) && is.null(tu_var_list)) stop('Provide at least one standard or time use variable.')\n");
    
      echo("if (length(samples_list) == 0) stop('Please provide at least one Sample ID (use Browse IPUMS Samples).')\n\n");

      echo("ext_def <- define_extract_micro(\n");
      echo("  collection = '" + col_code + "',\n");
      echo("  description = 'RKWard IPUMS " + col_code.toUpperCase() + " Extract',\n");
      echo("  samples = samples_list,\n");

      if (clean_tu.length > 0) {
        echo("  time_use_variables = tu_var_list,\n");
      }
      if (col_code === 'atus') {
        var sm = [];
        if (getValue('tu_chk_nonres') === 'TRUE') sm.push('include_non_respondents');
        if (getValue('tu_chk_hhmem') === 'TRUE')  sm.push('include_household_members');
        if (sm.length > 0) {
          echo("  sample_members = c('" + sm.join("', '") + "'),\n");
        }
      }
    
      echo("  variables = var_list\n");
      echo(")\n\n");

      echo("cat('Submitting extract to IPUMS (" + col_code.toUpperCase() + ")... This may take a moment.\\n')\n");
      echo("timeuse_data <- read_ipums_micro(download_extract(wait_for_extract(submit_extract(ext_def))))\n\n");

      if (do_factors) {
        echo("timeuse_data <- timeuse_data %>% dplyr::mutate(dplyr::across(where(haven::is.labelled), ipumsr::as_factor))\n\n");
      }

      echo("timeuse_data <- as.data.frame(timeuse_data)\n\n");

      if (do_varlbl) {
        echo("for (col_name in names(timeuse_data)) {\n");
        echo("  lbl <- attr(timeuse_data[[col_name]], 'label')\n");
        echo("  if (!is.null(lbl)) {\n");
        echo("    attr(timeuse_data[[col_name]], 'variable.label') <- lbl\n");
        echo("    attr(timeuse_data[[col_name]], '.rk.meta') <- list(label = lbl)\n");
        echo("  }\n");
        echo("}\n\n");
      }
    
}

function printout(is_preview){
	// printout the results
	
      echo("cat('========================================\\n')\n");
      echo("cat(' IPUMS TIME USE DOWNLOAD SUCCESSFUL\\n')\n");
      echo("cat('========================================\\n')\n");
      echo("cat('Data saved to workspace object: " + getValue('tu_save_result') + "\\n')\n");
    
	//// save result object
	// read in saveobject variables
	var tuSaveResult = getValue("tu_save_result");
	var tuSaveResultActive = getValue("tu_save_result.active");
	var tuSaveResultParent = getValue("tu_save_result.parent");
	// assign object to chosen environment
	if(tuSaveResultActive) {
		echo(".GlobalEnv$" + tuSaveResult + " <- timeuse_data\n");
	}

}

