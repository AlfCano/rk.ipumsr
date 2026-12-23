// this code was generated using the rkwarddev package.
// perhaps don't make changes here, but in the rkwarddev script instead!



function preprocess(is_preview){
	// add requirements etc. here
	echo("require(ipumsr)\n");
}

function calculate(is_preview){
	// read in variables from dialog


	// the R code to be evaluated
	
    var api = getValue('agbr_inp_apikey');
    var col = getValue('agbr_col');
    var mode = getValue('agbr_mode');
    var mtype = getValue('agbr_type');
    var ds_id = getValue('agbr_inp_ds').trim().replace(/'/g, "\\'");
    var flt = getValue('agbr_inp_filter').trim().replace(/'/g, "\\'");

    if (api !== '') {
      echo("set_ipums_api_key('" + api + "', save = TRUE)\n\n");
    }

    echo("flatten_df <- function(df) {\n");
    echo("  df <- as.data.frame(df)\n");
    echo("  for (nm in names(df)) {\n");
    echo("    if (is.list(df[[nm]])) df[[nm]] <- sapply(df[[nm]], function(x) paste(unlist(x), collapse = ', '))\n");
    echo("  }\n");
    echo("  df\n");
    echo("}\n\n");

    echo("ipums_agg_geogs <- NULL\n");

    if (mode === 'catalog') {
      echo("if (!('" + mtype + "' %in% ipumsr::catalog_types('" + col + "'))) stop('Catalog type " + mtype + " is not supported for " + col + ".')\n");
      echo("ipums_agg_meta <- flatten_df(ipumsr::get_metadata_catalog('" + col + "', '" + mtype + "'))\n");
    } else {
      echo("if ('" + ds_id + "' == '') stop('Please provide a Dataset Code for Dataset Mode.')\n");
      echo("meta_raw <- ipumsr::get_metadata('" + col + "', dataset = '" + ds_id + "')\n");
      echo("ipums_agg_meta <- flatten_df(meta_raw$data_tables)\n");
      if (col === 'nhgis') {
        echo("if (!is.null(meta_raw$geog_levels)) ipums_agg_geogs <- flatten_df(meta_raw$geog_levels)\n");
      } else {
        echo("if (!is.null(meta_raw$tabulation_geographies)) ipums_agg_geogs <- flatten_df(meta_raw$tabulation_geographies)\n");
      }
    }

    if (flt !== '') {
      echo("if (nrow(ipums_agg_meta) > 0) {\n");
      echo("  keep_idx <- Reduce('|', lapply(ipums_agg_meta, function(v) grepl('" + flt + "', as.character(v), ignore.case = TRUE)))\n");
      echo("  ipums_agg_meta <- ipums_agg_meta[keep_idx, , drop = FALSE]\n");
      echo("}\n");
    }
  
}

function printout(is_preview){
	// printout the results
	
    var col = getValue('agbr_col').toUpperCase();
    var mode = getValue('agbr_mode');
    var mtype = getValue('agbr_type');
    var ds_id = getValue('agbr_inp_ds').trim();

    if (mode === 'catalog') {
      echo("rk.header('IPUMS " + col + " Catalog: " + mtype + "', level = 3)\n");
    } else {
      echo("rk.header('IPUMS " + col + " Dataset Tables: " + ds_id + "', level = 3)\n");
    }
    echo("if (nrow(ipums_agg_meta) == 0) {\n");
    echo("  rk.print('No matching records found.')\n");
    echo("} else {\n");
    echo("  rk.results(utils::head(ipums_agg_meta, 200))\n");
    echo("  if (nrow(ipums_agg_meta) > 200) rk.print(paste('Showing first 200 of', nrow(ipums_agg_meta), 'rows. Use Filter text or Save to workspace to inspect all.'))\n");
    echo("}\n");
    echo("if (!is.null(ipums_agg_geogs)) {\n");
    echo("  rk.header('Available Geographic Levels / Tabulation Geographies', level = 4)\n");
    echo("  rk.results(ipums_agg_geogs)\n");
    echo("}\n");
  
	//// save result object
	// read in saveobject variables
	var agbrSaveResult = getValue("agbr_save_result");
	var agbrSaveResultActive = getValue("agbr_save_result.active");
	var agbrSaveResultParent = getValue("agbr_save_result.parent");
	// assign object to chosen environment
	if(agbrSaveResultActive) {
		echo(".GlobalEnv$" + agbrSaveResult + " <- ipums_agg_meta\n");
	}

}

