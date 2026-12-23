// this code was generated using the rkwarddev package.
// perhaps don't make changes here, but in the rkwarddev script instead!



function preprocess(is_preview){
	// add requirements etc. here
	echo("require(ipumsr)\n");	echo("require(dplyr)\n");
}

function calculate(is_preview){
	// read in variables from dialog


	// the R code to be evaluated
	
    function parseMatrixExact(raw) {
      if (!raw || raw === '') return [];
      return raw.split('\n').map(function(s){ return s.trim(); }).filter(function(s){ return s !== ''; });
    }
    function toRVec(arr) {
      if (arr.length === 0) return 'NULL';
      return "c('" + arr.map(function(s){ return s.replace(/'/g, "\\'"); }).join("', '") + "')";
    }

    var api = getValue('agg_inp_apikey');
    var ow_api = getValue('agg_chk_over') === 'TRUE';
    var col = getValue('agg_col');
    var ds_name = getValue('agg_inp_ds').trim().replace(/'/g, "\\'");
    var ds_tabs = parseMatrixExact(getValue('agg_mat_tables.0'));
    var ds_geogs = parseMatrixExact(getValue('agg_mat_geogs.0'));

    var tst_name = getValue('agg_inp_tst').trim().replace(/'/g, "\\'");
    var tst_geogs = parseMatrixExact(getValue('agg_mat_tst_geogs.0'));
    var tst_years = parseMatrixExact(getValue('agg_mat_tst_years.0'));
    var shps = parseMatrixExact(getValue('agg_mat_shps.0'));
    var exts = parseMatrixExact(getValue('agg_mat_extents.0'));

    var fidx = Math.floor(getValue('agg_spin_fidx'));
    var do_lbl = getValue('agg_chk_varlbl') === 'TRUE';
    var do_join = getValue('agg_chk_join') === 'TRUE';

    if (api !== '') {
      if (ow_api) {
        echo("set_ipums_api_key('" + api + "', save = TRUE, overwrite = TRUE)\n\n");
      } else {
        echo("set_ipums_api_key('" + api + "', save = TRUE)\n\n");
      }
    }

    echo("agg_tab_data <- NULL\nagg_shp_data <- NULL\n\n");
    echo("ds_obj <- NULL\ntst_obj <- NULL\n\n");

    if (ds_name !== '') {
      if (ds_tabs.length === 0 || ds_geogs.length === 0) {
        echo("stop('When specifying a Dataset Code, both Data Table Codes and Geographic Levels are required.')\n");
      }
      if (col === 'nhgis') {
        echo("ds_obj <- ipumsr::ds_spec('" + ds_name + "', data_tables = " + toRVec(ds_tabs) + ", geog_levels = " + toRVec(ds_geogs) + ")\n");
      } else {
        echo("ds_obj <- ipumsr::ds_spec('" + ds_name + "', data_tables = " + toRVec(ds_tabs) + ", tabulation_geographies = " + toRVec(ds_geogs) + ")\n");
      }
    }

    if (col === 'nhgis' && tst_name !== '') {
      if (tst_geogs.length === 0) {
        echo("stop('Time Series Table requires at least one Geographic Level.')\n");
      }
      if (tst_years.length > 0) {
        echo("tst_obj <- ipumsr::tst_spec('" + tst_name + "', geog_levels = " + toRVec(tst_geogs) + ", years = " + toRVec(tst_years) + ")\n");
      } else {
        echo("tst_obj <- ipumsr::tst_spec('" + tst_name + "', geog_levels = " + toRVec(tst_geogs) + ")\n");
      }
    }

    echo("agg_args <- list(collection = '" + col + "', description = 'RKWard IPUMS " + col.toUpperCase() + " Extract')\n");
    echo("if (!is.null(ds_obj)) agg_args$datasets <- ds_obj\n");
    if (col === 'nhgis') {
      echo("if (!is.null(tst_obj)) agg_args$time_series_tables <- tst_obj\n");
      if (shps.length > 0) echo("agg_args$shapefiles <- " + toRVec(shps) + "\n");
      if (exts.length > 0) echo("agg_args$geographic_extents <- " + toRVec(exts) + "\n");
      echo("if (!is.null(ds_obj) || !is.null(tst_obj)) agg_args$data_format <- 'csv_no_header'\n");
    }

    echo("if (is.null(agg_args$datasets) && is.null(agg_args$time_series_tables) && is.null(agg_args$shapefiles)) stop('Specify a Dataset, Time Series Table, or Shapefile.')\n\n");

    echo("agg_ext <- do.call(ipumsr::define_extract_agg, agg_args)\n");
    echo("cat('Submitting aggregate extract to IPUMS (" + col.toUpperCase() + ")...\\n')\n");
    echo("sub_ext <- ipumsr::submit_extract(agg_ext)\n");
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
    echo("    if (chk$status == 'completed') break\n");
    echo("    if (chk$status %in% c('failed', 'canceled', 'cancelled')) stop('IPUMS extract ', chk$status)\n");
    echo("  }\n");
    echo("  wait_sec <- min(wait_sec + 10, 60)\n");
    echo("}\n");
    echo("dl_files <- tryCatch(ipumsr::download_extract(chk), error = function(e) {\n");
    echo("  cat('Download interrupted, retrying in 5 seconds...\\n')\n");
    echo("  Sys.sleep(5)\n");
    echo("  ipumsr::download_extract(chk)\n");
    echo("})\n\n");

    echo("shp_files <- dl_files[grepl('_shape', basename(dl_files), ignore.case = TRUE)]\n");
    echo("tab_files <- setdiff(dl_files, shp_files)\n\n");

    echo("if (length(tab_files) > 0) {\n");
    echo("  cat('Files inside tabular archive:\\n')\n");
    echo("  print(ipumsr::ipums_list_files(tab_files[1]))\n");
    echo("  agg_raw <- ipumsr::read_ipums_agg(tab_files[1], file_select = " + fidx + ")\n");
    echo("  agg_tab_data <- as.data.frame(agg_raw)\n");
    if (do_lbl) {
      echo("  for (col_name in names(agg_tab_data)) {\n");
      echo("    lbl <- attr(agg_tab_data[[col_name]], 'label')\n");
      echo("    if (!is.null(lbl)) {\n");
      echo("      attr(agg_tab_data[[col_name]], 'variable.label') <- lbl\n");
      echo("      attr(agg_tab_data[[col_name]], '.rk.meta') <- list(label = lbl)\n");
      echo("    }\n");
      echo("  }\n");
    }
    echo("}\n\n");

    echo("if (length(shp_files) > 0) {\n");
    echo("  if (!requireNamespace('sf', quietly = TRUE)) stop('Package sf is required to read IPUMS shapefiles.')\n");
    echo("  agg_shp_raw <- ipumsr::read_ipums_sf(shp_files[1])\n");
    if (do_join) {
      echo("  if (exists('agg_raw')) {\n");
      echo("    agg_shp_data <- ipumsr::ipums_shape_left_join(agg_raw, agg_shp_raw, by = 'GISJOIN')\n");
      echo("  } else {\n");
      echo("    agg_shp_data <- agg_shp_raw\n");
      echo("  }\n");
    } else {
      echo("  agg_shp_data <- agg_shp_raw\n");
    }
    echo("}\n");
  
}

function printout(is_preview){
	// printout the results
	
    var col = getValue('agg_col').toUpperCase();
    echo("cat('========================================\\n')\n");
    echo("cat(' IPUMS " + col + " AGGREGATE DOWNLOAD SUCCESSFUL\\n')\n");
    echo("cat('========================================\\n')\n");
    echo("if (!is.null(agg_tab_data)) cat('Tabular data saved as: " + getValue('agg_save_tab') + "\\n')\n");
    echo("if (!is.null(agg_shp_data)) cat('Spatial data (sf) saved as: " + getValue('agg_save_shp') + "\\n')\n");
  
	//// save result object
	// read in saveobject variables
	var aggSaveTab = getValue("agg_save_tab");
	var aggSaveTabActive = getValue("agg_save_tab.active");
	var aggSaveTabParent = getValue("agg_save_tab.parent");	var aggSaveShp = getValue("agg_save_shp");
	var aggSaveShpActive = getValue("agg_save_shp.active");
	var aggSaveShpParent = getValue("agg_save_shp.parent");
	// assign object to chosen environment
	if(aggSaveTabActive) {
		echo(".GlobalEnv$" + aggSaveTab + " <- agg_tab_data\n");
	}
	if(aggSaveShpActive) {
		echo(".GlobalEnv$" + aggSaveShp + " <- agg_shp_data\n");
	}

}

