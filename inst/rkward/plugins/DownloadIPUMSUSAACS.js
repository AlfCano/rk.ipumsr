// this code was generated using the rkwarddev package.
// perhaps don't make changes here, but in the rkwarddev script instead!



function preprocess(is_preview){
	// add requirements etc. here
	echo("require(ipumsr)\n");	echo("require(dplyr)\n");
}

function calculate(is_preview){
	// read in variables from dialog


	// the R code to be evaluated
	
    var api = getValue('usa_inp_apikey');
    var ow_api = getValue('usa_chk_over') === 'TRUE';
    var y1 = Math.floor(getValue('usa_spin_y1'));
    var y2 = Math.floor(getValue('usa_spin_y2'));
    var s_type = getValue('usa_samp_type');
    var extra_vars = getValue('usa_mat_vars.0');
    var do_varlbl = getValue('usa_chk_varlbl') === 'TRUE';

    if (api !== '') {
      if (ow_api) {
        echo("set_ipums_api_key('" + api + "', save = TRUE, overwrite = TRUE)\n\n");
      } else {
        echo("set_ipums_api_key('" + api + "', save = TRUE)\n\n");
      }
    }

    echo("var_list <- c('YEAR', 'SAMPLE', 'SERIAL', 'HHWT', 'PERWT')\n");
    if (getValue('usa_chk_base') === 'TRUE') {
      echo("var_list <- c(var_list, 'AGE', 'SEX', 'RACE', 'HISPAN', 'STATEFIP', 'MET2023')\n");
    }
    if (getValue('usa_chk_mig') === 'TRUE') {
      echo("var_list <- c(var_list, 'BPL', 'CITIZEN', 'YRIMMIG', 'YRSUSA1', 'SPEAKENG')\n");
    }
    if (getValue('usa_chk_econ') === 'TRUE') {
      echo("var_list <- c(var_list, 'EDUC', 'DEGFIELD', 'OCC2010', 'EMPSTAT', 'UHRSWORK', 'WKSWORK2', 'INCWAGE')\n");
    }

    if (extra_vars !== '') {
      var clean_ev = extra_vars.split('\n')
        .map(function(s) { return s.trim().toUpperCase(); })
        .filter(function(s) { return s !== ''; });
      if (clean_ev.length > 0) {
        echo("var_list <- c(var_list, c('" + clean_ev.join("', '") + "'))\n");
      }
    }

    echo("var_list <- unique(var_list)\n\n");

    if (s_type === 'c') {
      echo("samples_list <- paste0('us', " + y1 + ", 'c')\n\n");
    } else {
      if (y1 > y2) { var tmp = y1; y1 = y2; y2 = tmp; }
      echo("years_req <- " + y1 + ":" + y2 + "\n");
      echo("samples_list <- paste0('us', years_req, 'a')\n\n");
    }

    echo("usa_extract <- define_extract_micro(\n");
    echo("  collection = 'usa',\n");
    echo("  description = 'RKWard IPUMS USA (ACS) Extract',\n");
    echo("  samples = samples_list,\n");
    echo("  variables = var_list\n");
    echo(")\n\n");

    echo("cat('Submitting extract to IPUMS USA... This may take several minutes.\\n')\n");

    echo("sub_ext <- ipumsr::submit_extract(usa_extract)\n");
    echo("cat('Submitted extract number:', sub_ext$number, '\\n')\n");
    echo("flush.console()\n");
    echo("wait_sec <- 5\n");
    echo("repeat {\n");
    echo("  Sys.sleep(wait_sec)\n");
    echo("  chk <- tryCatch(ipumsr::get_extract_info(sub_ext), error = function(e) {\n");
    echo("    cat('Transient network error while checking status, retrying...\\n')\n");
    echo("    flush.console()\n");
    echo("    NULL\n");
    echo("  })\n");
    echo("  if (!is.null(chk)) {\n");
    echo("    cat('Extract status:', chk$status, '\\n')\n");
    echo("    flush.console()\n");
    echo("    if (chk$status == 'completed' && length(chk$download_links) > 0) break\n");
    echo("    if (chk$status %in% c('failed', 'canceled', 'cancelled')) stop('IPUMS extract ', chk$status)\n");
    echo("  }\n");
    echo("  wait_sec <- min(wait_sec + 10, 60)\n");
    echo("}\n");
    echo("dl_file <- tryCatch(ipumsr::download_extract(chk), error = function(e) {\n");
    echo("  cat('Download interrupted, retrying in 5 seconds...\\n')\n");
    echo("  Sys.sleep(5)\n");
    echo("  ipumsr::download_extract(chk)\n");
    echo("})\n");
    echo("usa_acs_data <- ipumsr::read_ipums_micro(dl_file)\n\n");

    if (getValue('usa_chk_factors') === 'TRUE') {
      echo("usa_acs_data <- usa_acs_data %>% dplyr::mutate(dplyr::across(where(haven::is.labelled), ipumsr::as_factor))\n\n");
    }

    echo("usa_acs_data <- as.data.frame(usa_acs_data)\n\n");

    if (do_varlbl) {
      echo("for (col_name in names(usa_acs_data)) {\n");
      echo("  lbl <- attr(usa_acs_data[[col_name]], 'label')\n");
      echo("  if (!is.null(lbl)) {\n");
      echo("    attr(usa_acs_data[[col_name]], 'variable.label') <- lbl\n");
      echo("    attr(usa_acs_data[[col_name]], '.rk.meta') <- list(label = lbl)\n");
      echo("  }\n");
      echo("}\n\n");
    }
  
}

function printout(is_preview){
	// printout the results
	
    echo("cat('========================================\\n')\n");
    echo("cat(' IPUMS USA (ACS) DOWNLOAD SUCCESSFUL\\n')\n");
    echo("cat('========================================\\n')\n");
    echo("cat('Data saved to workspace object: " + getValue('usa_save_result') + "\\n')\n");
  
	//// save result object
	// read in saveobject variables
	var usaSaveResult = getValue("usa_save_result");
	var usaSaveResultActive = getValue("usa_save_result.active");
	var usaSaveResultParent = getValue("usa_save_result.parent");
	// assign object to chosen environment
	if(usaSaveResultActive) {
		echo(".GlobalEnv$" + usaSaveResult + " <- usa_acs_data\n");
	}

}

