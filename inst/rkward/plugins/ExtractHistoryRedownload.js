// this code was generated using the rkwarddev package.
// perhaps don't make changes here, but in the rkwarddev script instead!



function preprocess(is_preview){
	// add requirements etc. here
	echo("require(ipumsr)\n");	echo("require(dplyr)\n");
}

function calculate(is_preview){
	// read in variables from dialog


	// the R code to be evaluated
	
    var api = getValue('hist_inp_apikey');
    var col = getValue('hist_col');
    var mode = getValue('hist_mode');
    var how_many = Math.floor(getValue('hist_spin_n'));
    var ext_num = Math.floor(getValue('hist_spin_num'));
    var fidx = Math.floor(getValue('hist_spin_fidx'));
    var do_resub = getValue('hist_chk_resub') === 'TRUE';
    var do_fac = getValue('hist_chk_factors') === 'TRUE';
    var do_lbl = getValue('hist_chk_varlbl') === 'TRUE';
    var do_join = getValue('hist_chk_join') === 'TRUE';

    if (api !== '') {
      echo("set_ipums_api_key('" + api + "', save = TRUE)\n\n");
    }

    echo("hist_data <- NULL\nhist_shp_data <- NULL\n\n");

    if (mode === 'list') {
      echo("hist_list <- ipumsr::get_extract_history('" + col + "', how_many = " + how_many + ")\n");
      echo("if (length(hist_list) == 0) {\n");
      echo("  hist_data <- data.frame(extract_id = character(0), number = integer(0), status = character(0), downloadable = logical(0), description = character(0))\n");
      echo("} else {\n");
      echo("  hist_data <- data.frame(\n");
      echo("    extract_id   = sapply(hist_list, function(x) paste0(x$collection, ':', x$number)),\n");
      echo("    number       = sapply(hist_list, function(x) x$number),\n");
      echo("    status       = sapply(hist_list, function(x) x$status),\n");
      echo("    downloadable = sapply(hist_list, function(x) identical(x$status, 'completed') && length(x$download_links) > 0),\n");
      echo("    description  = sapply(hist_list, function(x) if (is.null(x$description) || length(x$description) == 0) '' else as.character(x$description)),\n");
      echo("    stringsAsFactors = FALSE\n");
      echo("  )\n");
      echo("}\n");
    } else {
      echo("ext_id <- paste0('" + col + "', ':', " + ext_num + ")\n");
      echo("chk <- ipumsr::get_extract_info(ext_id)\n");
      echo("has_links <- identical(chk$status, 'completed') && length(chk$download_links) > 0\n\n");

      echo("if (!has_links) {\n");
      echo("  if (chk$status %in% c('queued', 'started', 'produced')) {\n");
      echo("    cat('Extract', ext_id, 'is currently', chk$status, '- waiting for completion...\\n')\n");
      echo("    flush.console()\n");
      echo("    sub_ext <- chk\n");
      echo("  } else {\n");
      if (do_resub) {
        echo("    cat('Extract', ext_id, 'is', chk$status, '(expired or unavailable). Resubmitting definition...\\n')\n");
        echo("    flush.console()\n");
        echo("    sub_ext <- ipumsr::submit_extract(chk)\n");
        echo("    cat('New extract number:', sub_ext$number, '\\n')\n");
        echo("    flush.console()\n");
      } else {
        echo("    stop('Extract ', ext_id, ' is not downloadable (status: ', chk$status, ', expired or failed). Enable Automatically resubmit if expired.')\n");
      }
      echo("  }\n");
      echo("  wait_sec <- 5\n");
      echo("  repeat {\n");
      echo("    Sys.sleep(wait_sec)\n");
      echo("    chk <- tryCatch(ipumsr::get_extract_info(sub_ext), error = function(e) {\n");
      echo("      cat('Transient network error while checking status, retrying...\\n')\n");
      echo("      flush.console()\n");
      echo("      NULL\n");
      echo("    })\n");
      echo("    if (!is.null(chk)) {\n");
      echo("      cat('Extract status:', chk$status, '\\n')\n");
      echo("      flush.console()\n");
      echo("      if (chk$status == 'completed' && length(chk$download_links) > 0) break\n");
      echo("      if (chk$status %in% c('failed', 'canceled', 'cancelled')) stop('IPUMS extract ', chk$status)\n");
      echo("    }\n");
      echo("    wait_sec <- min(wait_sec + 10, 60)\n");
      echo("  }\n");
      echo("}\n\n");

      echo("dl_files <- tryCatch(ipumsr::download_extract(chk), error = function(e) {\n");
      echo("  cat('Download interrupted, retrying in 5 seconds...\\n')\n");
      echo("  Sys.sleep(5)\n");
      echo("  ipumsr::download_extract(chk)\n");
      echo("})\n\n");

      if (col === 'nhgis' || col === 'ihgis') {
        echo("shp_files <- dl_files[grepl('_shape', basename(dl_files), ignore.case = TRUE)]\n");
        echo("tab_files <- setdiff(dl_files, shp_files)\n");
        echo("if (length(tab_files) > 0) {\n");
        echo("  cat('Files inside tabular archive:\\n')\n");
        echo("  print(ipumsr::ipums_list_files(tab_files[1]))\n");
        echo("  agg_raw <- ipumsr::read_ipums_agg(tab_files[1], file_select = " + fidx + ")\n");
        echo("  hist_data <- as.data.frame(agg_raw)\n");
        echo("}\n");
        echo("if (length(shp_files) > 0) {\n");
        echo("  if (!requireNamespace('sf', quietly = TRUE)) stop('Package sf is required to read IPUMS shapefiles.')\n");
        echo("  shp_raw <- ipumsr::read_ipums_sf(shp_files[1])\n");
        if (do_join) {
          echo("  if (exists('agg_raw')) {\n");
          echo("    hist_shp_data <- ipumsr::ipums_shape_left_join(agg_raw, shp_raw, by = 'GISJOIN')\n");
          echo("  } else {\n");
          echo("    hist_shp_data <- shp_raw\n");
          echo("  }\n");
        } else {
          echo("  hist_shp_data <- shp_raw\n");
        }
        echo("}\n");
      } else {
        echo("hist_raw <- ipumsr::read_ipums_micro(dl_files[1])\n");
        if (do_fac) {
          echo("hist_raw <- hist_raw %>% dplyr::mutate(dplyr::across(where(haven::is.labelled), ipumsr::as_factor))\n");
        }
        echo("hist_data <- as.data.frame(hist_raw)\n");
      }

      if (do_lbl) {
        echo("if (!is.null(hist_data)) {\n");
        echo("  for (col_name in names(hist_data)) {\n");
        echo("    lbl <- attr(hist_data[[col_name]], 'label')\n");
        echo("    if (!is.null(lbl)) {\n");
        echo("      attr(hist_data[[col_name]], 'variable.label') <- lbl\n");
        echo("      attr(hist_data[[col_name]], '.rk.meta') <- list(label = lbl)\n");
        echo("    }\n");
        echo("  }\n");
        echo("}\n");
      }
    }
  
}

function printout(is_preview){
	// printout the results
	
    var col = getValue('hist_col').toUpperCase();
    var mode = getValue('hist_mode');

    if (mode === 'list') {
      echo("rk.header('IPUMS Extract History: " + col + "', level = 3)\n");
      echo("if (nrow(hist_data) == 0) {\n");
      echo("  rk.print('No extracts found for this collection.')\n");
      echo("} else {\n");
      echo("  rk.results(hist_data)\n");
      echo("}\n");
    } else {
      echo("cat('========================================\\n')\n");
      echo("cat(' IPUMS EXTRACT RE-DOWNLOAD SUCCESSFUL\\n')\n");
      echo("cat('========================================\\n')\n");
      echo("if (!is.null(hist_data)) cat('Data saved as: " + getValue('hist_save_tab') + "\\n')\n");
      echo("if (!is.null(hist_shp_data)) cat('Spatial data (sf) saved as: " + getValue('hist_save_shp') + "\\n')\n");
    }
  
	//// save result object
	// read in saveobject variables
	var histSaveTab = getValue("hist_save_tab");
	var histSaveTabActive = getValue("hist_save_tab.active");
	var histSaveTabParent = getValue("hist_save_tab.parent");	var histSaveShp = getValue("hist_save_shp");
	var histSaveShpActive = getValue("hist_save_shp.active");
	var histSaveShpParent = getValue("hist_save_shp.parent");
	// assign object to chosen environment
	if(histSaveTabActive) {
		echo(".GlobalEnv$" + histSaveTab + " <- hist_data\n");
	}
	if(histSaveShpActive) {
		echo(".GlobalEnv$" + histSaveShp + " <- hist_shp_data\n");
	}

}

