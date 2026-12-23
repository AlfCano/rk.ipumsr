// this code was generated using the rkwarddev package.
// perhaps don't make changes here, but in the rkwarddev script instead!



function preprocess(is_preview){
	// add requirements etc. here
	echo("require(ipumsr)\n");	echo("require(dplyr)\n");
}

function calculate(is_preview){
	// read in variables from dialog


	// the R code to be evaluated
	
    var api = getValue('inp_apikey');
    var ow_api = getValue('chk_api_over') === 'TRUE'; // NUEVO: Leemos la casilla de sobreescribir
    var y1 = Math.floor(getValue('spin_yr_start'));
    var y2 = Math.floor(getValue('spin_yr_end'));
    var extra_vars = getValue('mat_vars.0');
    var do_varlbl = getValue('chk_varlbl') === 'TRUE';
    var s_type = getValue('samp_type');

    // NUEVO: Lógica condicional para inyectar overwrite = TRUE si la casilla está marcada
    if (api !== '') {
        if (ow_api) {
            echo("set_ipums_api_key('" + api + "', save = TRUE, overwrite = TRUE)\n\n");
        } else {
            echo("set_ipums_api_key('" + api + "', save = TRUE)\n\n");
        }
    }

    if(y1 > y2) { var temp = y1; y1 = y2; y2 = temp; }

    if(s_type === 's') {
        echo("var_list <- c('YEAR', 'SERIAL', 'ASECWTH', 'ASECWT')\n");
    } else {
        echo("var_list <- c('YEAR', 'SERIAL', 'WTFINL')\n");
    }

    if (getValue('chk_base') === 'TRUE') { echo("var_list <- c(var_list, 'AGE', 'SEX', 'RACE', 'HISPAN', 'STATEFIP')\n"); }
    if (getValue('chk_mig') === 'TRUE') { echo("var_list <- c(var_list, 'MIGRATE1', 'BPL', 'YRIMMIG', 'CITIZEN')\n"); }
    if (getValue('chk_econ') === 'TRUE') {
        if(s_type === 's') { echo("var_list <- c(var_list, 'INCWAGE', 'EMPSTAT', 'LABFORCE', 'EDUC')\n"); }
        else { echo("var_list <- c(var_list, 'EMPSTAT', 'LABFORCE', 'EDUC')\n"); }
    }
    if (extra_vars !== '') {
      var clean_ev = extra_vars.split('\n')
        .map(function(s) { return s.trim().toUpperCase(); })
        .filter(function(s) { return s !== ''; });
      if (clean_ev.length > 0) {
        echo("var_list <- c(var_list, c('" + clean_ev.join("', '") + "'))\n");
      }
    }

    echo("\nvar_list <- unique(var_list)\n");

    echo("\nyears_req <- " + y1 + ":" + y2 + "\n");
    echo("samples_list <- paste0('cps', years_req, '_03" + s_type + "')\n\n");

    echo("cps_extract <- define_extract_micro(\n");
    echo("  collection = 'cps',\n");
    echo("  description = 'RKWard Multi-Year CPS Extract',\n");
    echo("  samples = samples_list,\n");
    echo("  variables = var_list\n");
    echo(")\n\n");

    echo("cat('Submitting extract to IPUMS... This might take a moment.\\n')\n");

    // REGLA #3: Usamos EXACTAMENTE el string 'cps_asec_data' definido en el initial de saveobj
    echo("sub_ext <- ipumsr::submit_extract(cps_extract)\n");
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
    echo("cps_asec_data <- ipumsr::read_ipums_micro(dl_file)\n\n");

    if (getValue('chk_factors') === 'TRUE') {
        echo("cps_asec_data <- cps_asec_data %>% dplyr::mutate(dplyr::across(where(haven::is.labelled), ipumsr::as_factor))\n\n");
    }

    echo("# Convert to standard data.frame so RKWard's workspace browser handles attributes properly\n");
    echo("cps_asec_data <- as.data.frame(cps_asec_data)\n\n");

    if (do_varlbl) {
        echo("for (col_name in names(cps_asec_data)) {\n");
        echo("  lbl <- attr(cps_asec_data[[col_name]], 'label')\n");
        echo("  if (!is.null(lbl)) {\n");
        echo("    # Apply standard R labels\n");
        echo("    attr(cps_asec_data[[col_name]], 'variable.label') <- lbl\n");
        echo("    # Apply RKWard native GUI metadata\n");
        echo("    attr(cps_asec_data[[col_name]], '.rk.meta') <- list(label = lbl)\n");
        echo("  }\n");
        echo("}\n\n");
    }
  
}

function printout(is_preview){
	// printout the results
	
    echo("cat('========================================\\n')\n");
    echo("cat(' IPUMS CPS DOWNLOAD SUCCESSFUL\\n')\n");
    echo("cat('========================================\\n')\n");
    echo("cat('Data saved to workspace object: " + getValue('save_result') + "\\n')\n");
  
	//// save result object
	// read in saveobject variables
	var saveResult = getValue("save_result");
	var saveResultActive = getValue("save_result.active");
	var saveResultParent = getValue("save_result.parent");
	// assign object to chosen environment
	if(saveResultActive) {
		echo(".GlobalEnv$" + saveResult + " <- cps_asec_data\n");
	}

}

