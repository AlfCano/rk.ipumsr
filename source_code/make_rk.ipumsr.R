local({
  # =========================================================================================
  # 1. Setup and Metadata
  # =========================================================================================
  require(rkwarddev)

  plugin_name <- "rk.ipumsr"

  about_info <- rk.XML.about(
    name = plugin_name,
    author = person(
      given = "Alfonso",
      family = "Cano",
      email = "alfonso.cano@correo.buap.mx",
      role = c("aut", "cre")
    ),
    about = list(
      desc = "IPUMS API Data Downloader (CPS ASEC & USA ACS Multi-year) and Survey Weight Tools",
      version = "0.2.0",
      date = format(Sys.Date(), "%Y-%m-%d"),
      url = "https://github.com/AlfCano/rk.ipumsr",
      license = "GPL (>= 3)"
    )
  )

  dependencies_node <- rk.XML.dependencies(
    dependencies = list(R.min = "3.5.0"),
    package = list(c(name = "ipumsr"), c(name = "dplyr"), c(name = "haven"))
  )

  # =========================================================================================
  # PLUGIN PRINCIPAL: Download IPUMS CPS (ASEC) - MULTI-YEAR
  # =========================================================================================

  api_key_1 <- rk.XML.input(label = "IPUMS API Key (leave empty if stored in .Renviron)", id.name = "inp_apikey")

  # NUEVO: Casilla de verificación para sobreescribir el archivo .Renviron
  chk_api_over <- rk.XML.cbox(label = "Overwrite existing API key in .Renviron", value="TRUE", chk=FALSE, id.name="chk_api_over")

  # Selección múltiple de años para facilitar el POOLING automático
  yr_start <- rk.XML.spinbox(label = "Start Year", min=2000, max=2030, initial=2023, id.name = "spin_yr_start")
  yr_end <- rk.XML.spinbox(label = "End Year (Set same as Start for a single year)", min=2000, max=2030, initial=2023, id.name = "spin_yr_end")

  # Selector de Muestra (ASEC vs Basic Monthly)
  samp_type <- rk.XML.dropdown("Sample Type (March)", id.name="samp_type", options=list(
    "ASEC Supplement (Includes INCWAGE, Poverty)"=list(val="s", chk=TRUE),
    "Basic Monthly ORG (Includes EARNWT, UNION)"=list(val="b")
  ))

  chk_base <- rk.XML.cbox(label = "Base Demographics (AGE, SEX, RACE, HISPAN, STATEFIP)", value="TRUE", chk=TRUE, id.name="chk_base")
  chk_mig <- rk.XML.cbox(label = "Migration Data (MIGRATE1, BPL, YRIMMIG, CITIZEN)", value="TRUE", chk=TRUE, id.name="chk_mig")
  chk_econ <- rk.XML.cbox(label = "Economic/Labor Data (INCWAGE, EMPSTAT, LABFORCE, EDUC)", value="TRUE", chk=FALSE, id.name="chk_econ")
  var_matrix <- rk.XML.matrix("Extra Variables (Optional)", mode="string", min=0, horiz_headers=c("Variable"), id.name="mat_vars")

  chk_factors <- rk.XML.cbox(label = "Convert value labels to factors", value="TRUE", chk=TRUE, id.name="chk_factors")
  chk_varlbl <- rk.XML.cbox(label = "Apply variable labels for RKWard Data Viewer", value="TRUE", chk=TRUE, id.name="chk_varlbl")

  # CORRECCIÓN PARA EVITAR LA DOBLE ASIGNACIÓN:
  save_res_1 <- rk.XML.saveobj(label = "Save Data as", initial="cps_asec_data", chk=TRUE, id.name="save_result")

   tabbook_1 <- rk.XML.tabbook(tabs = list(
    # Agregamos chk_api_over a la interfaz justo debajo del input de la API
    "Setup & Years" = rk.XML.col(api_key_1, chk_api_over, rk.XML.row(yr_start, yr_end), samp_type, rk.XML.text("Note: Requesting multiple years will automatically download harmonized, pooled data.")),
    "Variables" = rk.XML.col(chk_base, chk_mig, chk_econ, var_matrix),
    "Output" = rk.XML.col(chk_factors, chk_varlbl, save_res_1)
  ))

  dialog_cps <- rk.XML.dialog(tabbook_1, label="Download IPUMS CPS Data")

  js_calc_cps <- rk.paste.JS("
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
            echo(\"set_ipums_api_key('\" + api + \"', save = TRUE, overwrite = TRUE)\\n\\n\");
        } else {
            echo(\"set_ipums_api_key('\" + api + \"', save = TRUE)\\n\\n\");
        }
    }

    if(y1 > y2) { var temp = y1; y1 = y2; y2 = temp; }

    if(s_type === 's') {
        echo(\"var_list <- c('YEAR', 'SERIAL', 'ASECWTH', 'ASECWT')\\n\");
    } else {
        echo(\"var_list <- c('YEAR', 'SERIAL', 'WTFINL')\\n\");
    }

    if (getValue('chk_base') === 'TRUE') { echo(\"var_list <- c(var_list, 'AGE', 'SEX', 'RACE', 'HISPAN', 'STATEFIP')\\n\"); }
    if (getValue('chk_mig') === 'TRUE') { echo(\"var_list <- c(var_list, 'MIGRATE1', 'BPL', 'YRIMMIG', 'CITIZEN')\\n\"); }
    if (getValue('chk_econ') === 'TRUE') {
        if(s_type === 's') { echo(\"var_list <- c(var_list, 'INCWAGE', 'EMPSTAT', 'LABFORCE', 'EDUC')\\n\"); }
        else { echo(\"var_list <- c(var_list, 'EMPSTAT', 'LABFORCE', 'EDUC')\\n\"); }
    }
    if (extra_vars !== '') {
      var clean_ev = extra_vars.split('\\n')
        .map(function(s) { return s.trim().toUpperCase(); })
        .filter(function(s) { return s !== ''; });
      if (clean_ev.length > 0) {
        echo(\"var_list <- c(var_list, c('\" + clean_ev.join(\"', '\") + \"'))\\n\");
      }
    }

    echo(\"\\nvar_list <- unique(var_list)\\n\");

    echo(\"\\nyears_req <- \" + y1 + \":\" + y2 + \"\\n\");
    echo(\"samples_list <- paste0('cps', years_req, '_03\" + s_type + \"')\\n\\n\");

    echo(\"cps_extract <- define_extract_micro(\\n\");
    echo(\"  collection = 'cps',\\n\");
    echo(\"  description = 'RKWard Multi-Year CPS Extract',\\n\");
    echo(\"  samples = samples_list,\\n\");
    echo(\"  variables = var_list\\n\");
    echo(\")\\n\\n\");

    echo(\"cat('Submitting extract to IPUMS... This might take a moment.\\\\n')\\n\");

    // REGLA #3: Usamos EXACTAMENTE el string 'cps_asec_data' definido en el initial de saveobj
    echo(\"sub_ext <- ipumsr::submit_extract(cps_extract)\\n\");
    echo(\"cat('Submitted extract number:', sub_ext$number, '\\\\n')\\n\");
    echo(\"flush.console()\\n\");
    echo(\"wait_sec <- 5\\n\");
    echo(\"repeat {\\n\");
    echo(\"  Sys.sleep(wait_sec)\\n\");
    echo(\"  chk <- tryCatch(ipumsr::get_extract_info(sub_ext), error = function(e) {\\n\");
    echo(\"    cat('Transient network error while checking status, retrying...\\\\n')\\n\");
    echo(\"    flush.console()\\n\");
    echo(\"    NULL\\n\");
    echo(\"  })\\n\");
    echo(\"  if (!is.null(chk)) {\\n\");
    echo(\"    cat('Extract status:', chk$status, '\\\\n')\\n\");
    echo(\"    flush.console()\\n\");
    echo(\"    if (chk$status == 'completed' && length(chk$download_links) > 0) break\\n\");
    echo(\"    if (chk$status %in% c('failed', 'canceled', 'cancelled')) stop('IPUMS extract ', chk$status)\\n\");
    echo(\"  }\\n\");
    echo(\"  wait_sec <- min(wait_sec + 10, 60)\\n\");
    echo(\"}\\n\");
    echo(\"dl_file <- tryCatch(ipumsr::download_extract(chk), error = function(e) {\\n\");
    echo(\"  cat('Download interrupted, retrying in 5 seconds...\\\\n')\\n\");
    echo(\"  Sys.sleep(5)\\n\");
    echo(\"  ipumsr::download_extract(chk)\\n\");
    echo(\"})\\n\");
    echo(\"cps_asec_data <- ipumsr::read_ipums_micro(dl_file)\\n\\n\");

    if (getValue('chk_factors') === 'TRUE') {
        echo(\"cps_asec_data <- cps_asec_data %>% dplyr::mutate(dplyr::across(where(haven::is.labelled), ipumsr::as_factor))\\n\\n\");
    }

    echo(\"# Convert to standard data.frame so RKWard's workspace browser handles attributes properly\\n\");
    echo(\"cps_asec_data <- as.data.frame(cps_asec_data)\\n\\n\");

    if (do_varlbl) {
        echo(\"for (col_name in names(cps_asec_data)) {\\n\");
        echo(\"  lbl <- attr(cps_asec_data[[col_name]], 'label')\\n\");
        echo(\"  if (!is.null(lbl)) {\\n\");
        echo(\"    # Apply standard R labels\\n\");
        echo(\"    attr(cps_asec_data[[col_name]], 'variable.label') <- lbl\\n\");
        echo(\"    # Apply RKWard native GUI metadata\\n\");
        echo(\"    attr(cps_asec_data[[col_name]], '.rk.meta') <- list(label = lbl)\\n\");
        echo(\"  }\\n\");
        echo(\"}\\n\\n\");
    }
  ")

  js_print_cps <- rk.paste.JS("
    echo(\"cat('========================================\\\\n')\\n\");
    echo(\"cat(' IPUMS CPS DOWNLOAD SUCCESSFUL\\\\n')\\n\");
    echo(\"cat('========================================\\\\n')\\n\");
    echo(\"cat('Data saved to workspace object: \" + getValue('save_result') + \"\\\\n')\\n\");
  ")

  # =========================================================================================
  # COMPONENTE SECUNDARIO: Adjust Pooled Weights
  # =========================================================================================

  var_sel <- rk.XML.varselector(id.name="v_sel")
  var_data <- rk.XML.varslot("Data.frame with Pooled Data", source=var_sel, classes="data.frame", required=TRUE, id.name="slot_data")
  col_year <- rk.XML.varslot("YEAR variable", source=var_sel, required=TRUE, id.name="slot_year")
  col_weight <- rk.XML.varslot("Weight variable (e.g. PERWT, ASECWT, EARNWT)", source=var_sel, required=TRUE, id.name="slot_wt")
  new_wt_name <- rk.XML.input("Name for the new adjusted weight variable", initial="WEIGHT_POOLED", id.name="inp_new_wt")

  dialog_pool <- rk.XML.dialog(rk.XML.row(var_sel, rk.XML.col(var_data, col_year, col_weight, new_wt_name)), label="Adjust Pooled Weights")

  logic_pool <- rk.XML.logic(
    rk.XML.connect(governor = var_data, get = "available", client = var_sel, set = "root")
  )

  js_calc_pool <- rk.paste.JS("
    var data = getValue('slot_data');
    var yr_col = getValue('slot_year.shortname');
    var wt_col = getValue('slot_wt.shortname');
    var new_wt = getValue('inp_new_wt').trim();

    echo(\"n_years <- length(unique(na.omit(\" + data + \"[['\" + yr_col + \"']])))\\n\");
    echo(\"cat('========================================\\\\n')\\n\");
    echo(\"cat(' Adjusting weights for', n_years, 'distinct years.\\\\n')\\n\");
    echo(\"cat(' Original Weight:', '\" + wt_col + \"', '\\\\n')\\n\");
    echo(\"cat(' New Weight:', '\" + new_wt + \"', '\\\\n')\\n\");
    echo(\"cat('========================================\\\\n')\\n\");

    echo(\".GlobalEnv$\" + data + \"[['\" + new_wt + \"']] <- .GlobalEnv$\" + data + \"[['\" + wt_col + \"']] / n_years\\n\");
  ")

  cmp_pool <- rk.plugin.component(
    "Adjust Pooled Weights",
    xml = list(dialog = dialog_pool, logic = logic_pool),
    js = list(calculate = js_calc_pool),
    hierarchy = list("data", "Official Statistics", "IPUMS")
  )

  # =========================================================================================
  # COMPONENTE ADICIONAL: Download IPUMS USA (ACS)
  # =========================================================================================

  usa_api_key <- rk.XML.input(label = "IPUMS API Key (leave empty if stored in .Renviron)", id.name = "usa_inp_apikey")
  usa_chk_over <- rk.XML.cbox(label = "Overwrite existing API key in .Renviron", value = "TRUE", chk = FALSE, id.name = "usa_chk_over")

  usa_yr_start <- rk.XML.spinbox(label = "Start Year (or Single Year for 5-Yr)", min = 2014, max = 2030, initial = 2023, id.name = "usa_spin_y1")
  usa_yr_end   <- rk.XML.spinbox(label = "End Year (1-Year ACS only)", min = 2014, max = 2030, initial = 2023, id.name = "usa_spin_y2")

  usa_samp_type <- rk.XML.dropdown("ACS Sample Type", id.name = "usa_samp_type", options = list(
    "ACS 1-Year Sample (usYYYYa)" = list(val = "a", chk = TRUE),
    "ACS 5-Year Sample (usYYYYc - Uses Start Year only)" = list(val = "c")
  ))

  usa_chk_base <- rk.XML.cbox(label = "Base Demographics (AGE, SEX, RACE, HISPAN, STATEFIP, MET2023)", value = "TRUE", chk = TRUE, id.name = "usa_chk_base")
  usa_chk_mig  <- rk.XML.cbox(label = "Migration & Language (BPL, CITIZEN, YRIMMIG, YRSUSA1, SPEAKENG)", value = "TRUE", chk = TRUE, id.name = "usa_chk_mig")
  usa_chk_econ <- rk.XML.cbox(label = "Qualification & Labor (EDUC, DEGFIELD, OCC2010, EMPSTAT, UHRSWORK, WKSWORK2, INCWAGE)", value = "TRUE", chk = TRUE, id.name = "usa_chk_econ")
  usa_var_mat  <- rk.XML.matrix("Extra Variables (Optional, e.g. BPLD, OCCSOC, INDNAICS, WKSWORK1)", mode = "string", min = 0, horiz_headers = c("Variable"), id.name = "usa_mat_vars")

  usa_chk_factors <- rk.XML.cbox(label = "Convert value labels to factors", value = "TRUE", chk = TRUE, id.name = "usa_chk_factors")
  usa_chk_varlbl  <- rk.XML.cbox(label = "Apply variable labels for RKWard Data Viewer", value = "TRUE", chk = TRUE, id.name = "usa_chk_varlbl")

  # REGLA #3: El objeto en calculate DEBE llamarse exactamente 'usa_acs_data'
  usa_save_res <- rk.XML.saveobj(label = "Save Data as", initial = "usa_acs_data", chk = TRUE, id.name = "usa_save_result")

  usa_tabbook <- rk.XML.tabbook(tabs = list(
    "Setup & Years" = rk.XML.col(
      usa_api_key, usa_chk_over,
      rk.XML.row(usa_yr_start, usa_yr_end),
      usa_samp_type,
      rk.XML.text("Warning: Each 1-year ACS file has ~3.3M rows. Pooling multiple years requires high RAM.")
    ),
    "Variables" = rk.XML.col(usa_chk_base, usa_chk_mig, usa_chk_econ, usa_var_mat),
    "Output"    = rk.XML.col(usa_chk_factors, usa_chk_varlbl, usa_save_res)
  ))

  dialog_usa <- rk.XML.dialog(usa_tabbook, label = "Download IPUMS USA (ACS)")

  # Lógica XML: Deshabilitar End Year automáticamente cuando se elige ACS 5-Year ("c")
  conv_is_1yr <- rk.XML.convert(
    sources = list(string = usa_samp_type),
    mode = c(equals = "a"),
    id.name = "conv_is_1yr"
  )
  logic_usa <- rk.XML.logic(
    conv_is_1yr,
    rk.XML.connect(governor = conv_is_1yr, client = usa_yr_end, set = "enabled")
  )

  js_calc_usa <- rk.paste.JS("
    var api = getValue('usa_inp_apikey');
    var ow_api = getValue('usa_chk_over') === 'TRUE';
    var y1 = Math.floor(getValue('usa_spin_y1'));
    var y2 = Math.floor(getValue('usa_spin_y2'));
    var s_type = getValue('usa_samp_type');
    var extra_vars = getValue('usa_mat_vars.0');
    var do_varlbl = getValue('usa_chk_varlbl') === 'TRUE';

    if (api !== '') {
      if (ow_api) {
        echo(\"set_ipums_api_key('\" + api + \"', save = TRUE, overwrite = TRUE)\\n\\n\");
      } else {
        echo(\"set_ipums_api_key('\" + api + \"', save = TRUE)\\n\\n\");
      }
    }

    echo(\"var_list <- c('YEAR', 'SAMPLE', 'SERIAL', 'HHWT', 'PERWT')\\n\");
    if (getValue('usa_chk_base') === 'TRUE') {
      echo(\"var_list <- c(var_list, 'AGE', 'SEX', 'RACE', 'HISPAN', 'STATEFIP', 'MET2023')\\n\");
    }
    if (getValue('usa_chk_mig') === 'TRUE') {
      echo(\"var_list <- c(var_list, 'BPL', 'CITIZEN', 'YRIMMIG', 'YRSUSA1', 'SPEAKENG')\\n\");
    }
    if (getValue('usa_chk_econ') === 'TRUE') {
      echo(\"var_list <- c(var_list, 'EDUC', 'DEGFIELD', 'OCC2010', 'EMPSTAT', 'UHRSWORK', 'WKSWORK2', 'INCWAGE')\\n\");
    }

    if (extra_vars !== '') {
      var clean_ev = extra_vars.split('\\n')
        .map(function(s) { return s.trim().toUpperCase(); })
        .filter(function(s) { return s !== ''; });
      if (clean_ev.length > 0) {
        echo(\"var_list <- c(var_list, c('\" + clean_ev.join(\"', '\") + \"'))\\n\");
      }
    }

    echo(\"var_list <- unique(var_list)\\n\\n\");

    if (s_type === 'c') {
      echo(\"samples_list <- paste0('us', \" + y1 + \", 'c')\\n\\n\");
    } else {
      if (y1 > y2) { var tmp = y1; y1 = y2; y2 = tmp; }
      echo(\"years_req <- \" + y1 + \":\" + y2 + \"\\n\");
      echo(\"samples_list <- paste0('us', years_req, 'a')\\n\\n\");
    }

    echo(\"usa_extract <- define_extract_micro(\\n\");
    echo(\"  collection = 'usa',\\n\");
    echo(\"  description = 'RKWard IPUMS USA (ACS) Extract',\\n\");
    echo(\"  samples = samples_list,\\n\");
    echo(\"  variables = var_list\\n\");
    echo(\")\\n\\n\");

    echo(\"cat('Submitting extract to IPUMS USA... This may take several minutes.\\\\n')\\n\");

    echo(\"sub_ext <- ipumsr::submit_extract(usa_extract)\\n\");
    echo(\"cat('Submitted extract number:', sub_ext$number, '\\\\n')\\n\");
    echo(\"flush.console()\\n\");
    echo(\"wait_sec <- 5\\n\");
    echo(\"repeat {\\n\");
    echo(\"  Sys.sleep(wait_sec)\\n\");
    echo(\"  chk <- tryCatch(ipumsr::get_extract_info(sub_ext), error = function(e) {\\n\");
    echo(\"    cat('Transient network error while checking status, retrying...\\\\n')\\n\");
    echo(\"    flush.console()\\n\");
    echo(\"    NULL\\n\");
    echo(\"  })\\n\");
    echo(\"  if (!is.null(chk)) {\\n\");
    echo(\"    cat('Extract status:', chk$status, '\\\\n')\\n\");
    echo(\"    flush.console()\\n\");
    echo(\"    if (chk$status == 'completed' && length(chk$download_links) > 0) break\\n\");
    echo(\"    if (chk$status %in% c('failed', 'canceled', 'cancelled')) stop('IPUMS extract ', chk$status)\\n\");
    echo(\"  }\\n\");
    echo(\"  wait_sec <- min(wait_sec + 10, 60)\\n\");
    echo(\"}\\n\");
    echo(\"dl_file <- tryCatch(ipumsr::download_extract(chk), error = function(e) {\\n\");
    echo(\"  cat('Download interrupted, retrying in 5 seconds...\\\\n')\\n\");
    echo(\"  Sys.sleep(5)\\n\");
    echo(\"  ipumsr::download_extract(chk)\\n\");
    echo(\"})\\n\");
    echo(\"usa_acs_data <- ipumsr::read_ipums_micro(dl_file)\\n\\n\");

    if (getValue('usa_chk_factors') === 'TRUE') {
      echo(\"usa_acs_data <- usa_acs_data %>% dplyr::mutate(dplyr::across(where(haven::is.labelled), ipumsr::as_factor))\\n\\n\");
    }

    echo(\"usa_acs_data <- as.data.frame(usa_acs_data)\\n\\n\");

    if (do_varlbl) {
      echo(\"for (col_name in names(usa_acs_data)) {\\n\");
      echo(\"  lbl <- attr(usa_acs_data[[col_name]], 'label')\\n\");
      echo(\"  if (!is.null(lbl)) {\\n\");
      echo(\"    attr(usa_acs_data[[col_name]], 'variable.label') <- lbl\\n\");
      echo(\"    attr(usa_acs_data[[col_name]], '.rk.meta') <- list(label = lbl)\\n\");
      echo(\"  }\\n\");
      echo(\"}\\n\\n\");
    }
  ")

  js_print_usa <- rk.paste.JS("
    echo(\"cat('========================================\\\\n')\\n\");
    echo(\"cat(' IPUMS USA (ACS) DOWNLOAD SUCCESSFUL\\\\n')\\n\");
    echo(\"cat('========================================\\\\n')\\n\");
    echo(\"cat('Data saved to workspace object: \" + getValue('usa_save_result') + \"\\\\n')\\n\");
  ")

  cmp_usa <- rk.plugin.component(
    "Download IPUMS USA (ACS)",
    xml = list(dialog = dialog_usa, logic = logic_usa),
    js = list(require = c("ipumsr", "dplyr"), results.header = FALSE, calculate = js_calc_usa, printout = js_print_usa),
    hierarchy = list("data", "Official Statistics", "IPUMS")
  )

  # =========================================================================================
  # FUNCIÓN AUXILIAR COMPARTIDA PARA MICRODATOS (Golden Rules #1, #3, #7)
  # =========================================================================================
  make_micro_js <- function(
    id_prefix,
    collection_js,
    samples_r_js,
    vars_blocks_js = "",
    extra_extract_args_js = "",
    allow_empty_vars = FALSE,
    save_id,
    obj_name,
    banner_title
  ) {
    empty_vars_guard <- if (allow_empty_vars) {
      "echo(\"if (length(var_list) == 0) var_list <- NULL\\n\\n\");\n"
    } else {
      "echo(\"if (length(var_list) == 0) stop('Please select or enter at least one variable.')\\n\\n\");\n"
    }

    js_calc <- rk.paste.JS(paste0("
      var api = getValue('", id_prefix, "_inp_apikey');
      var ow_api = getValue('", id_prefix, "_chk_over') === 'TRUE';
      var extra_vars = getValue('", id_prefix, "_mat_vars.0');
      var do_factors = getValue('", id_prefix, "_chk_factors') === 'TRUE';
      var do_varlbl = getValue('", id_prefix, "_chk_varlbl') === 'TRUE';
      var col_code = ", collection_js, ";

      if (api !== '') {
        if (ow_api) {
          echo(\"set_ipums_api_key('\" + api + \"', save = TRUE, overwrite = TRUE)\\n\\n\");
        } else {
          echo(\"set_ipums_api_key('\" + api + \"', save = TRUE)\\n\\n\");
        }
      }

      echo(\"var_list <- character(0)\\n\");
", vars_blocks_js, "
      if (extra_vars !== '') {
        var clean_ev = extra_vars.split('\\n')
          .map(function(s) { return s.trim().toUpperCase(); })
          .filter(function(s) { return s !== ''; });
        if (clean_ev.length > 0) {
          echo(\"var_list <- c(var_list, c('\" + clean_ev.join(\"', '\") + \"'))\\n\");
        }
      }
      echo(\"var_list <- unique(var_list)\\n\");
", empty_vars_guard, "
", samples_r_js, "
      echo(\"if (length(samples_list) == 0) stop('Please provide at least one Sample ID (use Browse IPUMS Samples).')\\n\\n\");

      echo(\"ext_def <- define_extract_micro(\\n\");
      echo(\"  collection = '\" + col_code + \"',\\n\");
      echo(\"  description = 'RKWard IPUMS \" + col_code.toUpperCase() + \" Extract',\\n\");
      echo(\"  samples = samples_list,\\n\");
", extra_extract_args_js, "
      echo(\"  variables = var_list\\n\");
      echo(\")\\n\\n\");

      echo(\"cat('Submitting extract to IPUMS (\" + col_code.toUpperCase() + \")... This may take a moment.\\\\n')\\n\");
      echo(\"", obj_name, " <- read_ipums_micro(download_extract(wait_for_extract(submit_extract(ext_def))))\\n\\n\");

      if (do_factors) {
        echo(\"", obj_name, " <- ", obj_name, " %>% dplyr::mutate(dplyr::across(where(haven::is.labelled), ipumsr::as_factor))\\n\\n\");
      }

      echo(\"", obj_name, " <- as.data.frame(", obj_name, ")\\n\\n\");

      if (do_varlbl) {
        echo(\"for (col_name in names(", obj_name, ")) {\\n\");
        echo(\"  lbl <- attr(", obj_name, "[[col_name]], 'label')\\n\");
        echo(\"  if (!is.null(lbl)) {\\n\");
        echo(\"    attr(", obj_name, "[[col_name]], 'variable.label') <- lbl\\n\");
        echo(\"    attr(", obj_name, "[[col_name]], '.rk.meta') <- list(label = lbl)\\n\");
        echo(\"  }\\n\");
        echo(\"}\\n\\n\");
      }
    "))

    js_print <- rk.paste.JS(paste0("
      echo(\"cat('========================================\\\\n')\\n\");
      echo(\"cat(' ", banner_title, " DOWNLOAD SUCCESSFUL\\\\n')\\n\");
      echo(\"cat('========================================\\\\n')\\n\");
      echo(\"cat('Data saved to workspace object: \" + getValue('", save_id, "') + \"\\\\n')\\n\");
    "))

    list(calculate = js_calc, printout = js_print)
  }

  # =========================================================================================
  # COMPONENTE 1: Download IPUMS International (ipumsi)
  # =========================================================================================
  ipumsi_api   <- rk.XML.input("IPUMS API Key (leave empty if stored in .Renviron)", id.name = "ipumsi_inp_apikey")
  ipumsi_over  <- rk.XML.cbox("Overwrite existing API key in .Renviron", value = "TRUE", chk = FALSE, id.name = "ipumsi_chk_over")
  ipumsi_samps <- rk.XML.matrix("Sample IDs (Required, e.g. mx2020a, co2018a; see Browse IPUMS Samples)", mode = "string", min = 0, horiz_headers = c("Sample ID"), id.name = "ipumsi_mat_samps")

  ipumsi_base  <- rk.XML.cbox("Base Demographics (YEAR, AGE, SEX)", value = "TRUE", chk = TRUE, id.name = "ipumsi_chk_base")
  ipumsi_mig   <- rk.XML.cbox("Migration (BPLCOUNTRY, CITIZEN, NATIVITY)", value = "TRUE", chk = FALSE, id.name = "ipumsi_chk_mig")
  ipumsi_econ  <- rk.XML.cbox("Education & Labor (EDATTAIN, EMPSTAT)", value = "TRUE", chk = FALSE, id.name = "ipumsi_chk_econ")
  ipumsi_vars  <- rk.XML.matrix("Extra Variables (Optional, e.g. MARST, OCCISCO, INDGEN, URBAN)", mode = "string", min = 0, horiz_headers = c("Variable"), id.name = "ipumsi_mat_vars")

  ipumsi_fac   <- rk.XML.cbox("Convert value labels to factors", value = "TRUE", chk = TRUE, id.name = "ipumsi_chk_factors")
  ipumsi_lbl   <- rk.XML.cbox("Apply variable labels for RKWard Data Viewer", value = "TRUE", chk = TRUE, id.name = "ipumsi_chk_varlbl")
  ipumsi_save  <- rk.XML.saveobj("Save Data as", initial = "ipumsi_data", chk = TRUE, id.name = "ipumsi_save_result")

  dialog_ipumsi <- rk.XML.dialog(
    rk.XML.tabbook(tabs = list(
      "Setup & Samples" = rk.XML.col(ipumsi_api, ipumsi_over, ipumsi_samps),
      "Variables"       = rk.XML.col(ipumsi_base, ipumsi_mig, ipumsi_econ, ipumsi_vars),
      "Output"          = rk.XML.col(ipumsi_fac, ipumsi_lbl, ipumsi_save)
    )),
    label = "Download IPUMS International"
  )

  js_ipumsi <- make_micro_js(
    id_prefix = "ipumsi",
    collection_js = "'ipumsi'",
    samples_r_js = "
      var raw_samps = getValue('ipumsi_mat_samps.0');
      var clean_samps = raw_samps === '' ? [] : raw_samps.split('\\n').map(function(s){ return s.trim().toLowerCase(); }).filter(function(s){ return s !== ''; });
      echo(\"samples_list <- \" + (clean_samps.length > 0 ? \"c('\" + clean_samps.join(\"', '\") + \"')\" : \"character(0)\") + \"\\n\");
    ",
    vars_blocks_js = "
      if (getValue('ipumsi_chk_base') === 'TRUE') { echo(\"var_list <- c(var_list, 'YEAR', 'AGE', 'SEX')\\n\"); }
      if (getValue('ipumsi_chk_mig') === 'TRUE')  { echo(\"var_list <- c(var_list, 'BPLCOUNTRY', 'CITIZEN', 'NATIVITY')\\n\"); }
      if (getValue('ipumsi_chk_econ') === 'TRUE') { echo(\"var_list <- c(var_list, 'EDATTAIN', 'EMPSTAT')\\n\"); }
    ",
    save_id = "ipumsi_save_result",
    obj_name = "ipumsi_data",
    banner_title = "IPUMS INTERNATIONAL"
  )

  cmp_ipumsi <- rk.plugin.component(
    "Download IPUMS International",
    xml = list(dialog = dialog_ipumsi),
    js = list(require = c("ipumsr", "dplyr"), results.header = FALSE, calculate = js_ipumsi$calculate, printout = js_ipumsi$printout),
    hierarchy = list("data", "Official Statistics", "IPUMS")
  )

  # =========================================================================================
  # COMPONENTE 2: Download IPUMS Time Use (atus, ahtus, mtus)
  # =========================================================================================
  tu_api    <- rk.XML.input("IPUMS API Key (leave empty if stored in .Renviron)", id.name = "tu_inp_apikey")
  tu_over   <- rk.XML.cbox("Overwrite existing API key in .Renviron", value = "TRUE", chk = FALSE, id.name = "tu_chk_over")
  tu_col    <- rk.XML.dropdown("Time Use Collection", id.name = "tu_col", options = list(
    "IPUMS ATUS (United States, 2003+)" = list(val = "atus", chk = TRUE),
    "IPUMS AHTUS (Historical US)"       = list(val = "ahtus"),
    "IPUMS MTUS (Multinational)"        = list(val = "mtus")
  ))
  tu_samps  <- rk.XML.matrix("Sample IDs (Required, e.g. at2023; see Browse IPUMS Samples)", mode = "string", min = 0, horiz_headers = c("Sample ID"), id.name = "tu_mat_samps")

  tu_nonres <- rk.XML.cbox("Include non-respondents (ATUS only)", value = "TRUE", chk = FALSE, id.name = "tu_chk_nonres")
  tu_hhmem  <- rk.XML.cbox("Include household members (ATUS only)", value = "TRUE", chk = FALSE, id.name = "tu_chk_hhmem")

  tu_base   <- rk.XML.cbox("Base Demographics (AGE, SEX)", value = "TRUE", chk = TRUE, id.name = "tu_chk_base")
  tu_tuvars <- rk.XML.matrix("Time Use Variables (Optional, e.g. ACT_PCARE, ACT_WORK)", mode = "string", min = 0, horiz_headers = c("Time Use Var"), id.name = "tu_mat_tuvars")
  tu_vars   <- rk.XML.matrix("Extra Standard Variables (Optional)", mode = "string", min = 0, horiz_headers = c("Variable"), id.name = "tu_mat_vars")

  tu_fac    <- rk.XML.cbox("Convert value labels to factors", value = "TRUE", chk = TRUE, id.name = "tu_chk_factors")
  tu_lbl    <- rk.XML.cbox("Apply variable labels for RKWard Data Viewer", value = "TRUE", chk = TRUE, id.name = "tu_chk_varlbl")
  tu_save   <- rk.XML.saveobj("Save Data as", initial = "timeuse_data", chk = TRUE, id.name = "tu_save_result")

  dialog_tu <- rk.XML.dialog(
    rk.XML.tabbook(tabs = list(
      "Setup & Samples" = rk.XML.col(tu_api, tu_over, tu_col, tu_samps, tu_nonres, tu_hhmem),
      "Variables" = rk.XML.col(tu_base, rk.XML.row(tu_tuvars, tu_vars)),
      "Output"          = rk.XML.col(tu_fac, tu_lbl, tu_save)
    )),
    label = "Download IPUMS Time Use"
  )

  conv_tu_atus <- rk.XML.convert(sources = list(string = tu_col), mode = c(equals = "atus"), id.name = "conv_tu_atus")
  logic_tu <- rk.XML.logic(
    conv_tu_atus,
    rk.XML.connect(governor = conv_tu_atus, client = tu_nonres, set = "enabled"),
    rk.XML.connect(governor = conv_tu_atus, client = tu_hhmem, set = "enabled")
  )

  js_tu <- make_micro_js(
    id_prefix = "tu",
    collection_js = "getValue('tu_col')",
    samples_r_js = "
      var raw_samps = getValue('tu_mat_samps.0');
      var clean_samps = raw_samps === '' ? [] : raw_samps.split('\\n').map(function(s){ return s.trim().toLowerCase(); }).filter(function(s){ return s !== ''; });
      echo(\"samples_list <- \" + (clean_samps.length > 0 ? \"c('\" + clean_samps.join(\"', '\") + \"')\" : \"character(0)\") + \"\\n\");

      var raw_tu = getValue('tu_mat_tuvars.0');
      var clean_tu = raw_tu === '' ? [] : raw_tu.split('\\n').map(function(s){ return s.trim().toUpperCase(); }).filter(function(s){ return s !== ''; });
      echo(\"tu_var_list <- \" + (clean_tu.length > 0 ? \"c('\" + clean_tu.join(\"', '\") + \"')\" : \"NULL\") + \"\\n\");
      echo(\"if (is.null(var_list) && is.null(tu_var_list)) stop('Provide at least one standard or time use variable.')\\n\");
    ",
    vars_blocks_js = "
      if (getValue('tu_chk_base') === 'TRUE') { echo(\"var_list <- c(var_list, 'AGE', 'SEX')\\n\"); }
    ",
    extra_extract_args_js = "
      if (clean_tu.length > 0) {
        echo(\"  time_use_variables = tu_var_list,\\n\");
      }
      if (col_code === 'atus') {
        var sm = [];
        if (getValue('tu_chk_nonres') === 'TRUE') sm.push('include_non_respondents');
        if (getValue('tu_chk_hhmem') === 'TRUE')  sm.push('include_household_members');
        if (sm.length > 0) {
          echo(\"  sample_members = c('\" + sm.join(\"', '\") + \"'),\\n\");
        }
      }
    ",
    allow_empty_vars = TRUE,
    save_id = "tu_save_result",
    obj_name = "timeuse_data",
    banner_title = "IPUMS TIME USE"
  )

  cmp_timeuse <- rk.plugin.component(
    "Download IPUMS Time Use",
    xml = list(dialog = dialog_tu, logic = logic_tu),
    js = list(require = c("ipumsr", "dplyr"), results.header = FALSE, calculate = js_tu$calculate, printout = js_tu$printout),
    hierarchy = list("data", "Official Statistics", "IPUMS")
  )

  # =========================================================================================
  # COMPONENTE 3: Download IPUMS Health Surveys (nhis, meps)
  # =========================================================================================
  hlth_api   <- rk.XML.input("IPUMS API Key (leave empty if stored in .Renviron)", id.name = "hlth_inp_apikey")
  hlth_over  <- rk.XML.cbox("Overwrite existing API key in .Renviron", value = "TRUE", chk = FALSE, id.name = "hlth_chk_over")
  hlth_col   <- rk.XML.dropdown("Health Survey Collection", id.name = "hlth_col", options = list(
    "IPUMS NHIS (National Health Interview Survey)"    = list(val = "nhis", chk = TRUE),
    "IPUMS MEPS (Medical Expenditure Panel Survey)"    = list(val = "meps")
  ))
  hlth_y1    <- rk.XML.spinbox("Start Year", min = 1963, max = 2030, initial = 2023, id.name = "hlth_spin_y1")
  hlth_y2    <- rk.XML.spinbox("End Year", min = 1963, max = 2030, initial = 2023, id.name = "hlth_spin_y2")
  hlth_rect  <- rk.XML.dropdown("Rectangular On (MEPS only)", id.name = "hlth_rect", options = list(
    "Person ('P' - Default)" = list(val = "P", chk = TRUE),
    "Round ('R')"            = list(val = "R"),
    "Activity ('A')"         = list(val = "A"),
    "Injury ('I')"           = list(val = "I")
  ))

  hlth_base  <- rk.XML.cbox("Base Demographics (YEAR, AGE, SEX)", value = "TRUE", chk = TRUE, id.name = "hlth_chk_base")
  hlth_wt    <- rk.XML.cbox("Include Person Weight (PERWEIGHT)", value = "TRUE", chk = TRUE, id.name = "hlth_chk_wt")
  hlth_vars  <- rk.XML.matrix("Extra Variables (Optional, e.g. HEALTH, BMI, STRATA, PSU)", mode = "string", min = 0, horiz_headers = c("Variable"), id.name = "hlth_mat_vars")

  hlth_fac   <- rk.XML.cbox("Convert value labels to factors", value = "TRUE", chk = TRUE, id.name = "hlth_chk_factors")
  hlth_lbl   <- rk.XML.cbox("Apply variable labels for RKWard Data Viewer", value = "TRUE", chk = TRUE, id.name = "hlth_chk_varlbl")
  hlth_save  <- rk.XML.saveobj("Save Data as", initial = "health_data", chk = TRUE, id.name = "hlth_save_result")

  dialog_hlth <- rk.XML.dialog(
    rk.XML.tabbook(tabs = list(
      "Setup & Years" = rk.XML.col(hlth_api, hlth_over, hlth_col, rk.XML.row(hlth_y1, hlth_y2), hlth_rect),
      "Variables"     = rk.XML.col(hlth_base, hlth_wt, hlth_vars),
      "Output"        = rk.XML.col(hlth_fac, hlth_lbl, hlth_save)
    )),
    label = "Download IPUMS Health Surveys"
  )

  conv_hlth_meps <- rk.XML.convert(sources = list(string = hlth_col), mode = c(equals = "meps"), id.name = "conv_hlth_meps")
  logic_hlth <- rk.XML.logic(
    conv_hlth_meps,
    rk.XML.connect(governor = conv_hlth_meps, client = hlth_rect, set = "enabled")
  )

  js_hlth <- make_micro_js(
    id_prefix = "hlth",
    collection_js = "getValue('hlth_col')",
    samples_r_js = "
      var y1 = Math.floor(getValue('hlth_spin_y1'));
      var y2 = Math.floor(getValue('hlth_spin_y2'));
      if (y1 > y2) { var tmp = y1; y1 = y2; y2 = tmp; }
      var samp_pref = (getValue('hlth_col') === 'nhis') ? 'ih' : 'mp';
      echo(\"years_req <- \" + y1 + \":\" + y2 + \"\\n\");
      echo(\"samples_list <- paste0('\" + samp_pref + \"', years_req)\\n\");
    ",
    vars_blocks_js = "
      if (getValue('hlth_chk_base') === 'TRUE') { echo(\"var_list <- c(var_list, 'YEAR', 'AGE', 'SEX')\\n\"); }
      if (getValue('hlth_chk_wt') === 'TRUE')   { echo(\"var_list <- c(var_list, 'PERWEIGHT')\\n\"); }
    ",
    extra_extract_args_js = "
      if (col_code === 'meps') {
        var r_on = getValue('hlth_rect');
        if (r_on !== 'P') {
          echo(\"  rectangular_on = '\" + r_on + \"',\\n\");
        }
      }
    ",
    save_id = "hlth_save_result",
    obj_name = "health_data",
    banner_title = "IPUMS HEALTH SURVEYS"
  )

  cmp_health <- rk.plugin.component(
    "Download IPUMS Health Surveys",
    xml = list(dialog = dialog_hlth, logic = logic_hlth),
    js = list(require = c("ipumsr", "dplyr"), results.header = FALSE, calculate = js_hlth$calculate, printout = js_hlth$printout),
    hierarchy = list("data", "Official Statistics", "IPUMS")
  )

  # =========================================================================================
  # COMPONENTE 4: Download IPUMS DHS (dhs)
  # =========================================================================================
  dhs_api   <- rk.XML.input("IPUMS API Key (leave empty if stored in .Renviron)", id.name = "dhs_inp_apikey")
  dhs_over  <- rk.XML.cbox("Overwrite existing API key in .Renviron", value = "TRUE", chk = FALSE, id.name = "dhs_chk_over")
  dhs_samps <- rk.XML.matrix("Sample IDs (Required; see Browse IPUMS Samples for DHS codes)", mode = "string", min = 0, horiz_headers = c("Sample ID"), id.name = "dhs_mat_samps")

  dhs_base  <- rk.XML.cbox("Base Variables (COUNTRY, YEAR, SAMPLE, AGE)", value = "TRUE", chk = TRUE, id.name = "dhs_chk_base")
  dhs_wt_w  <- rk.XML.cbox("Include Women/Child Weight (PERWEIGHT)", value = "TRUE", chk = TRUE, id.name = "dhs_chk_wtw")
  dhs_wt_hh <- rk.XML.cbox("Include Household Weight (HHWEIGHT)", value = "TRUE", chk = FALSE, id.name = "dhs_chk_wthh")
  dhs_vars  <- rk.XML.matrix("Extra Variables (Optional, e.g. PERWEIGHTMN, URBAN, EDUCLVL)", mode = "string", min = 0, horiz_headers = c("Variable"), id.name = "dhs_mat_vars")

  dhs_fac   <- rk.XML.cbox("Convert value labels to factors", value = "TRUE", chk = TRUE, id.name = "dhs_chk_factors")
  dhs_lbl   <- rk.XML.cbox("Apply variable labels for RKWard Data Viewer", value = "TRUE", chk = TRUE, id.name = "dhs_chk_varlbl")
  dhs_save  <- rk.XML.saveobj("Save Data as", initial = "dhs_data", chk = TRUE, id.name = "dhs_save_result")

  dialog_dhs <- rk.XML.dialog(
    rk.XML.tabbook(tabs = list(
      "Setup & Samples" = rk.XML.col(dhs_api, dhs_over, dhs_samps),
      "Variables"       = rk.XML.col(dhs_base, dhs_wt_w, dhs_wt_hh, dhs_vars),
      "Output"          = rk.XML.col(dhs_fac, dhs_lbl, dhs_save)
    )),
    label = "Download IPUMS DHS"
  )

  js_dhs <- make_micro_js(
    id_prefix = "dhs",
    collection_js = "'dhs'",
    samples_r_js = "
      var raw_samps = getValue('dhs_mat_samps.0');
      var clean_samps = raw_samps === '' ? [] : raw_samps.split('\\n').map(function(s){ return s.trim().toLowerCase(); }).filter(function(s){ return s !== ''; });
      echo(\"samples_list <- \" + (clean_samps.length > 0 ? \"c('\" + clean_samps.join(\"', '\") + \"')\" : \"character(0)\") + \"\\n\");
    ",
    vars_blocks_js = "
      if (getValue('dhs_chk_base') === 'TRUE') { echo(\"var_list <- c(var_list, 'COUNTRY', 'YEAR', 'SAMPLE', 'AGE')\\n\"); }
      if (getValue('dhs_chk_wtw') === 'TRUE')  { echo(\"var_list <- c(var_list, 'PERWEIGHT')\\n\"); }
      if (getValue('dhs_chk_wthh') === 'TRUE') { echo(\"var_list <- c(var_list, 'HHWEIGHT')\\n\"); }
    ",
    save_id = "dhs_save_result",
    obj_name = "dhs_data",
    banner_title = "IPUMS DHS"
  )

  cmp_dhs <- rk.plugin.component(
    "Download IPUMS DHS",
    xml = list(dialog = dialog_dhs),
    js = list(require = c("ipumsr", "dplyr"), results.header = FALSE, calculate = js_dhs$calculate, printout = js_dhs$printout),
    hierarchy = list("data", "Official Statistics", "IPUMS")
  )

  # =========================================================================================
  # COMPONENTE 5: Browse IPUMS Samples (get_sample_info)
  # =========================================================================================
  br_api    <- rk.XML.input("IPUMS API Key (leave empty if stored in .Renviron)", id.name = "br_inp_apikey")
  br_col    <- rk.XML.dropdown("Microdata Collection", id.name = "br_col", options = list(
    "IPUMS USA (usa)"                     = list(val = "usa"),
    "IPUMS CPS (cps)"                     = list(val = "cps"),
    "IPUMS International (ipumsi)"        = list(val = "ipumsi", chk = TRUE),
    "IPUMS ATUS (atus)"                   = list(val = "atus"),
    "IPUMS AHTUS (ahtus)"                 = list(val = "ahtus"),
    "IPUMS MTUS (mtus)"                   = list(val = "mtus"),
    "IPUMS NHIS (nhis)"                   = list(val = "nhis"),
    "IPUMS MEPS (meps)"                   = list(val = "meps"),
    "IPUMS DHS (dhs)"                     = list(val = "dhs")
  ))
  br_filter <- rk.XML.input("Filter text (optional, e.g. Mexico, 2023, India)", id.name = "br_inp_filter")
  br_save   <- rk.XML.saveobj("Save sample catalog to workspace (optional)", initial = "ipums_samples_df", chk = FALSE, id.name = "br_save_result")

  dialog_browse <- rk.XML.dialog(
    rk.XML.col(br_api, br_col, br_filter, br_save),
    label = "Browse IPUMS Samples"
  )

  js_calc_browse <- rk.paste.JS("
    var api = getValue('br_inp_apikey');
    var col = getValue('br_col');
    var flt = getValue('br_inp_filter').trim().replace(/'/g, \"\\\\'\");

    if (api !== '') {
      echo(\"set_ipums_api_key('\" + api + \"', save = TRUE)\\n\\n\");
    }

    echo(\"ipums_samples_df <- ipumsr::get_sample_info('\" + col + \"')\\n\");
    if (flt !== '') {
      echo(\"ipums_samples_df <- ipums_samples_df %>% dplyr::filter(grepl('\" + flt + \"', description, ignore.case = TRUE) | grepl('\" + flt + \"', name, ignore.case = TRUE))\\n\");
    }
    echo(\"ipums_samples_df <- as.data.frame(ipums_samples_df)\\n\");
  ")

  js_print_browse <- rk.paste.JS("
    var col = getValue('br_col').toUpperCase();
    echo(\"rk.header('IPUMS Samples Catalog: \" + col + \"', level = 3)\\n\");
    echo(\"if (nrow(ipums_samples_df) == 0) {\\n\");
    echo(\"  rk.print('No samples matched your filter.')\\n\");
    echo(\"} else {\\n\");
    echo(\"  rk.results(ipums_samples_df)\\n\");
    echo(\"}\\n\");
  ")

  cmp_browse <- rk.plugin.component(
    "Browse IPUMS Samples",
    xml = list(dialog = dialog_browse),
    js = list(require = c("ipumsr", "dplyr"), results.header = FALSE, calculate = js_calc_browse, printout = js_print_browse),
    hierarchy = list("data", "Official Statistics", "IPUMS")
  )




 # =========================================================================================
  # COMPONENTE 6: Download IPUMS Aggregate / GIS (nhgis, ihgis)
  # =========================================================================================
  agg_api  <- rk.XML.input("IPUMS API Key (leave empty if stored in .Renviron)", id.name = "agg_inp_apikey")
  agg_over <- rk.XML.cbox("Overwrite existing API key in .Renviron", value = "TRUE", chk = FALSE, id.name = "agg_chk_over")
  agg_col  <- rk.XML.dropdown("Aggregate Collection", id.name = "agg_col", options = list(
    "IPUMS NHGIS (US Census/ACS Tables & GIS)"  = list(val = "nhgis", chk = TRUE),
    "IPUMS IHGIS (International Census Tables)" = list(val = "ihgis")
  ))

  agg_ds_name <- rk.XML.input("Dataset Code (e.g. 2018_2022_ACS5a, 1990_STF1, KZ2009pop)", id.name = "agg_inp_ds")
  agg_tables  <- rk.XML.matrix("Data Table Codes (e.g. B01001, NP1, KZ2009pop.AAA)", mode = "string", min = 0, horiz_headers = c("Table Code"), id.name = "agg_mat_tables")
  agg_geogs   <- rk.XML.matrix("Geographic Levels / Tabulation Geographies (e.g. state, county, KZ2009pop.g0)", mode = "string", min = 0, horiz_headers = c("Geog Level"), id.name = "agg_mat_geogs")

  agg_tst_name  <- rk.XML.input("Time Series Table Code (NHGIS only, optional, e.g. CW5)", id.name = "agg_inp_tst")
  agg_tst_geogs <- rk.XML.matrix("Time Series Geog Levels (NHGIS only, e.g. county, state)", mode = "string", min = 0, horiz_headers = c("Geog Level"), id.name = "agg_mat_tst_geogs")
  agg_tst_years <- rk.XML.matrix("Time Series Years (optional, leave empty for all years)", mode = "string", min = 0, horiz_headers = c("Year"), id.name = "agg_mat_tst_years")
  agg_shps      <- rk.XML.matrix("Shapefile Names (NHGIS only, optional, e.g. us_county_2021_tl2021)", mode = "string", min = 0, horiz_headers = c("Shapefile"), id.name = "agg_mat_shps")
  agg_extents   <- rk.XML.matrix("Geographic Extents FIPS (NHGIS only, optional, e.g. 010, 050)", mode = "string", min = 0, horiz_headers = c("Extent"), id.name = "agg_mat_extents")

  agg_file_idx  <- rk.XML.spinbox("Data File Index inside ZIP (if extract has multiple CSVs)", min = 1, max = 50, initial = 1, id.name = "agg_spin_fidx")
  agg_lbl       <- rk.XML.cbox("Apply variable labels for RKWard Data Viewer", value = "TRUE", chk = TRUE, id.name = "agg_chk_varlbl")
  agg_join_shp  <- rk.XML.cbox("Auto-join Shapefile to Tabular Data by GISJOIN (NHGIS, requires sf)", value = "TRUE", chk = FALSE, id.name = "agg_chk_join")

  # REGLA #3: Los objetos en calculate DEBEN llamarse exactamente 'agg_tab_data' y 'agg_shp_data'
  agg_save_tab  <- rk.XML.saveobj("Save Tabular Data as", initial = "agg_tab_data", chk = TRUE, id.name = "agg_save_tab")
  agg_save_shp  <- rk.XML.saveobj("Save Spatial / Joined Data (sf) as (check if requesting shapefiles)", initial = "agg_shp_data", chk = FALSE, id.name = "agg_save_shp")

  dialog_agg <- rk.XML.dialog(
    rk.XML.tabbook(tabs = list(
      "Setup" = rk.XML.col(
        agg_api,
        agg_over,
        agg_col,
        rk.XML.stretch()
      ),
      "Dataset" = rk.XML.col(
        agg_ds_name,
        rk.XML.row(agg_tables, agg_geogs)
      ),
      "Time Series" = rk.XML.col(
        rk.XML.text("NHGIS only (case-sensitive codes; leave empty if using Dataset only)."),
        agg_tst_name,
        rk.XML.row(agg_tst_geogs, agg_tst_years)
      ),
      "GIS & Extents" = rk.XML.col(
        rk.XML.text("NHGIS only (optional shapefiles and state/FIPS extents)."),
        rk.XML.row(agg_shps, agg_extents),
        rk.XML.stretch()
      ),
      "Output" = rk.XML.col(
        agg_file_idx,
        agg_lbl,
        agg_join_shp,
        agg_save_tab,
        agg_save_shp,
        rk.XML.stretch()
      )
    )),
    label = "Download IPUMS Aggregate / GIS"
  )

  conv_agg_nhgis <- rk.XML.convert(sources = list(string = agg_col), mode = c(equals = "nhgis"), id.name = "conv_agg_nhgis")
  logic_agg <- rk.XML.logic(
    conv_agg_nhgis,
    rk.XML.connect(governor = conv_agg_nhgis, client = agg_tst_name, set = "enabled"),
    rk.XML.connect(governor = conv_agg_nhgis, client = agg_tst_geogs, set = "enabled"),
    rk.XML.connect(governor = conv_agg_nhgis, client = agg_tst_years, set = "enabled"),
    rk.XML.connect(governor = conv_agg_nhgis, client = agg_shps, set = "enabled"),
    rk.XML.connect(governor = conv_agg_nhgis, client = agg_extents, set = "enabled"),
    rk.XML.connect(governor = conv_agg_nhgis, client = agg_join_shp, set = "enabled")
  )

  js_calc_agg <- rk.paste.JS("
    function parseMatrixExact(raw) {
      if (!raw || raw === '') return [];
      return raw.split('\\n').map(function(s){ return s.trim(); }).filter(function(s){ return s !== ''; });
    }
    function toRVec(arr) {
      if (arr.length === 0) return 'NULL';
      return \"c('\" + arr.map(function(s){ return s.replace(/'/g, \"\\\\'\"); }).join(\"', '\") + \"')\";
    }

    var api = getValue('agg_inp_apikey');
    var ow_api = getValue('agg_chk_over') === 'TRUE';
    var col = getValue('agg_col');
    var ds_name = getValue('agg_inp_ds').trim().replace(/'/g, \"\\\\'\");
    var ds_tabs = parseMatrixExact(getValue('agg_mat_tables.0'));
    var ds_geogs = parseMatrixExact(getValue('agg_mat_geogs.0'));

    var tst_name = getValue('agg_inp_tst').trim().replace(/'/g, \"\\\\'\");
    var tst_geogs = parseMatrixExact(getValue('agg_mat_tst_geogs.0'));
    var tst_years = parseMatrixExact(getValue('agg_mat_tst_years.0'));
    var shps = parseMatrixExact(getValue('agg_mat_shps.0'));
    var exts = parseMatrixExact(getValue('agg_mat_extents.0'));

    var fidx = Math.floor(getValue('agg_spin_fidx'));
    var do_lbl = getValue('agg_chk_varlbl') === 'TRUE';
    var do_join = getValue('agg_chk_join') === 'TRUE';

    if (api !== '') {
      if (ow_api) {
        echo(\"set_ipums_api_key('\" + api + \"', save = TRUE, overwrite = TRUE)\\n\\n\");
      } else {
        echo(\"set_ipums_api_key('\" + api + \"', save = TRUE)\\n\\n\");
      }
    }

    echo(\"agg_tab_data <- NULL\\nagg_shp_data <- NULL\\n\\n\");
    echo(\"ds_obj <- NULL\\ntst_obj <- NULL\\n\\n\");

    if (ds_name !== '') {
      if (ds_tabs.length === 0 || ds_geogs.length === 0) {
        echo(\"stop('When specifying a Dataset Code, both Data Table Codes and Geographic Levels are required.')\\n\");
      }
      if (col === 'nhgis') {
        echo(\"ds_obj <- ipumsr::ds_spec('\" + ds_name + \"', data_tables = \" + toRVec(ds_tabs) + \", geog_levels = \" + toRVec(ds_geogs) + \")\\n\");
      } else {
        echo(\"ds_obj <- ipumsr::ds_spec('\" + ds_name + \"', data_tables = \" + toRVec(ds_tabs) + \", tabulation_geographies = \" + toRVec(ds_geogs) + \")\\n\");
      }
    }

    if (col === 'nhgis' && tst_name !== '') {
      if (tst_geogs.length === 0) {
        echo(\"stop('Time Series Table requires at least one Geographic Level.')\\n\");
      }
      if (tst_years.length > 0) {
        echo(\"tst_obj <- ipumsr::tst_spec('\" + tst_name + \"', geog_levels = \" + toRVec(tst_geogs) + \", years = \" + toRVec(tst_years) + \")\\n\");
      } else {
        echo(\"tst_obj <- ipumsr::tst_spec('\" + tst_name + \"', geog_levels = \" + toRVec(tst_geogs) + \")\\n\");
      }
    }

    echo(\"agg_args <- list(collection = '\" + col + \"', description = 'RKWard IPUMS \" + col.toUpperCase() + \" Extract')\\n\");
    echo(\"if (!is.null(ds_obj)) agg_args$datasets <- ds_obj\\n\");
    if (col === 'nhgis') {
      echo(\"if (!is.null(tst_obj)) agg_args$time_series_tables <- tst_obj\\n\");
      if (shps.length > 0) echo(\"agg_args$shapefiles <- \" + toRVec(shps) + \"\\n\");
      if (exts.length > 0) echo(\"agg_args$geographic_extents <- \" + toRVec(exts) + \"\\n\");
      echo(\"if (!is.null(ds_obj) || !is.null(tst_obj)) agg_args$data_format <- 'csv_no_header'\\n\");
    }

    echo(\"if (is.null(agg_args$datasets) && is.null(agg_args$time_series_tables) && is.null(agg_args$shapefiles)) stop('Specify a Dataset, Time Series Table, or Shapefile.')\\n\\n\");

    echo(\"agg_ext <- do.call(ipumsr::define_extract_agg, agg_args)\\n\");
    echo(\"cat('Submitting aggregate extract to IPUMS (\" + col.toUpperCase() + \")...\\\\n')\\n\");
    echo(\"sub_ext <- ipumsr::submit_extract(agg_ext)\\n\");
    echo(\"cat('Submitted extract number:', sub_ext$number, '\\\\n')\\n\");
    echo(\"flush.console()\\n\");
    echo(\"wait_sec <- 5\\n\");
    echo(\"repeat {\\n\");
    echo(\"  Sys.sleep(wait_sec)\\n\");
    echo(\"  chk <- tryCatch(ipumsr::get_extract_info(sub_ext), error = function(e) {\\n\");
    echo(\"    cat('Transient network error while checking status, retrying...\\\\n')\\n\");
    echo(\"    flush.console()\\n\");
    echo(\"    NULL\\n\");
    echo(\"  })\\n\");
    echo(\"  if (!is.null(chk)) {\\n\");
    echo(\"    cat('Extract status:', chk$status, '\\\\n')\\n\");
    echo(\"    flush.console()\\n\");
    echo(\"    if (chk$status == 'completed') break\\n\");
    echo(\"    if (chk$status %in% c('failed', 'canceled', 'cancelled')) stop('IPUMS extract ', chk$status)\\n\");
    echo(\"  }\\n\");
    echo(\"  wait_sec <- min(wait_sec + 10, 60)\\n\");
    echo(\"}\\n\");
    echo(\"dl_files <- tryCatch(ipumsr::download_extract(chk), error = function(e) {\\n\");
    echo(\"  cat('Download interrupted, retrying in 5 seconds...\\\\n')\\n\");
    echo(\"  Sys.sleep(5)\\n\");
    echo(\"  ipumsr::download_extract(chk)\\n\");
    echo(\"})\\n\\n\");

    echo(\"shp_files <- dl_files[grepl('_shape', basename(dl_files), ignore.case = TRUE)]\\n\");
    echo(\"tab_files <- setdiff(dl_files, shp_files)\\n\\n\");

    echo(\"if (length(tab_files) > 0) {\\n\");
    echo(\"  cat('Files inside tabular archive:\\\\n')\\n\");
    echo(\"  print(ipumsr::ipums_list_files(tab_files[1]))\\n\");
    echo(\"  agg_raw <- ipumsr::read_ipums_agg(tab_files[1], file_select = \" + fidx + \")\\n\");
    echo(\"  agg_tab_data <- as.data.frame(agg_raw)\\n\");
    if (do_lbl) {
      echo(\"  for (col_name in names(agg_tab_data)) {\\n\");
      echo(\"    lbl <- attr(agg_tab_data[[col_name]], 'label')\\n\");
      echo(\"    if (!is.null(lbl)) {\\n\");
      echo(\"      attr(agg_tab_data[[col_name]], 'variable.label') <- lbl\\n\");
      echo(\"      attr(agg_tab_data[[col_name]], '.rk.meta') <- list(label = lbl)\\n\");
      echo(\"    }\\n\");
      echo(\"  }\\n\");
    }
    echo(\"}\\n\\n\");

    echo(\"if (length(shp_files) > 0) {\\n\");
    echo(\"  if (!requireNamespace('sf', quietly = TRUE)) stop('Package sf is required to read IPUMS shapefiles.')\\n\");
    echo(\"  agg_shp_raw <- ipumsr::read_ipums_sf(shp_files[1])\\n\");
    if (do_join) {
      echo(\"  if (exists('agg_raw')) {\\n\");
      echo(\"    agg_shp_data <- ipumsr::ipums_shape_left_join(agg_raw, agg_shp_raw, by = 'GISJOIN')\\n\");
      echo(\"  } else {\\n\");
      echo(\"    agg_shp_data <- agg_shp_raw\\n\");
      echo(\"  }\\n\");
    } else {
      echo(\"  agg_shp_data <- agg_shp_raw\\n\");
    }
    echo(\"}\\n\");
  ")

  js_print_agg <- rk.paste.JS("
    var col = getValue('agg_col').toUpperCase();
    echo(\"cat('========================================\\\\n')\\n\");
    echo(\"cat(' IPUMS \" + col + \" AGGREGATE DOWNLOAD SUCCESSFUL\\\\n')\\n\");
    echo(\"cat('========================================\\\\n')\\n\");
    echo(\"if (!is.null(agg_tab_data)) cat('Tabular data saved as: \" + getValue('agg_save_tab') + \"\\\\n')\\n\");
    echo(\"if (!is.null(agg_shp_data)) cat('Spatial data (sf) saved as: \" + getValue('agg_save_shp') + \"\\\\n')\\n\");
  ")

  cmp_agg_dl <- rk.plugin.component(
    "Download IPUMS Aggregate / GIS",
    xml = list(dialog = dialog_agg, logic = logic_agg),
    js = list(require = c("ipumsr", "dplyr"), results.header = FALSE, calculate = js_calc_agg, printout = js_print_agg),
    hierarchy = list("data", "Official Statistics", "IPUMS")
  )

  # =========================================================================================
  # COMPONENTE 7: Browse Aggregate Metadata (get_metadata_catalog & get_metadata)
  # =========================================================================================
  agbr_api  <- rk.XML.input("IPUMS API Key (leave empty if stored in .Renviron)", id.name = "agbr_inp_apikey")
  agbr_col  <- rk.XML.dropdown("Aggregate Collection", id.name = "agbr_col", options = list(
    "IPUMS NHGIS (nhgis)" = list(val = "nhgis", chk = TRUE),
    "IPUMS IHGIS (ihgis)" = list(val = "ihgis")
  ))
  agbr_mode <- rk.XML.dropdown("Query Mode", id.name = "agbr_mode", options = list(
    "Browse Catalog (get_metadata_catalog)"      = list(val = "catalog", chk = TRUE),
    "Inspect Dataset Details (get_metadata)"     = list(val = "dataset")
  ))
  agbr_type <- rk.XML.dropdown("Catalog Type (Catalog Mode)", id.name = "agbr_type", options = list(
    "Datasets (NHGIS & IHGIS)"                   = list(val = "datasets", chk = TRUE),
    "Data Tables (NHGIS & IHGIS)"                = list(val = "data_tables"),
    "Time Series Tables (NHGIS only)"            = list(val = "time_series_tables"),
    "Shapefiles (NHGIS only)"                    = list(val = "shapefiles"),
    "Tabulation Geographies (IHGIS only)"        = list(val = "tabulation_geographies")
  ))
  agbr_ds   <- rk.XML.input("Dataset Code (Dataset Mode, e.g. 2018_2022_ACS5a, KZ2009pop)", id.name = "agbr_inp_ds")
  agbr_flt  <- rk.XML.input("Filter text (optional, e.g. Population, Mexico, county)", id.name = "agbr_inp_filter")
  agbr_save <- rk.XML.saveobj("Save metadata table to workspace (optional)", initial = "ipums_agg_meta", chk = FALSE, id.name = "agbr_save_result")

  dialog_agbr <- rk.XML.dialog(
    rk.XML.col(agbr_api, agbr_col, agbr_mode, agbr_type, agbr_ds, agbr_flt, agbr_save),
    label = "Browse Aggregate Metadata"
  )

  conv_agbr_cat <- rk.XML.convert(sources = list(string = agbr_mode), mode = c(equals = "catalog"), id.name = "conv_agbr_cat")
  conv_agbr_ds  <- rk.XML.convert(sources = list(string = agbr_mode), mode = c(equals = "dataset"), id.name = "conv_agbr_ds")
  logic_agbr <- rk.XML.logic(
    conv_agbr_cat,
    conv_agbr_ds,
    rk.XML.connect(governor = conv_agbr_cat, client = agbr_type, set = "enabled"),
    rk.XML.connect(governor = conv_agbr_ds, client = agbr_ds, set = "enabled")
  )

  js_calc_agbr <- rk.paste.JS("
    var api = getValue('agbr_inp_apikey');
    var col = getValue('agbr_col');
    var mode = getValue('agbr_mode');
    var mtype = getValue('agbr_type');
    var ds_id = getValue('agbr_inp_ds').trim().replace(/'/g, \"\\\\'\");
    var flt = getValue('agbr_inp_filter').trim().replace(/'/g, \"\\\\'\");

    if (api !== '') {
      echo(\"set_ipums_api_key('\" + api + \"', save = TRUE)\\n\\n\");
    }

    echo(\"flatten_df <- function(df) {\\n\");
    echo(\"  df <- as.data.frame(df)\\n\");
    echo(\"  for (nm in names(df)) {\\n\");
    echo(\"    if (is.list(df[[nm]])) df[[nm]] <- sapply(df[[nm]], function(x) paste(unlist(x), collapse = ', '))\\n\");
    echo(\"  }\\n\");
    echo(\"  df\\n\");
    echo(\"}\\n\\n\");

    echo(\"ipums_agg_geogs <- NULL\\n\");

    if (mode === 'catalog') {
      echo(\"if (!('\" + mtype + \"' %in% ipumsr::catalog_types('\" + col + \"'))) stop('Catalog type \" + mtype + \" is not supported for \" + col + \".')\\n\");
      echo(\"ipums_agg_meta <- flatten_df(ipumsr::get_metadata_catalog('\" + col + \"', '\" + mtype + \"'))\\n\");
    } else {
      echo(\"if ('\" + ds_id + \"' == '') stop('Please provide a Dataset Code for Dataset Mode.')\\n\");
      echo(\"meta_raw <- ipumsr::get_metadata('\" + col + \"', dataset = '\" + ds_id + \"')\\n\");
      echo(\"ipums_agg_meta <- flatten_df(meta_raw$data_tables)\\n\");
      if (col === 'nhgis') {
        echo(\"if (!is.null(meta_raw$geog_levels)) ipums_agg_geogs <- flatten_df(meta_raw$geog_levels)\\n\");
      } else {
        echo(\"if (!is.null(meta_raw$tabulation_geographies)) ipums_agg_geogs <- flatten_df(meta_raw$tabulation_geographies)\\n\");
      }
    }

    if (flt !== '') {
      echo(\"if (nrow(ipums_agg_meta) > 0) {\\n\");
      echo(\"  keep_idx <- Reduce('|', lapply(ipums_agg_meta, function(v) grepl('\" + flt + \"', as.character(v), ignore.case = TRUE)))\\n\");
      echo(\"  ipums_agg_meta <- ipums_agg_meta[keep_idx, , drop = FALSE]\\n\");
      echo(\"}\\n\");
    }
  ")

  js_print_agbr <- rk.paste.JS("
    var col = getValue('agbr_col').toUpperCase();
    var mode = getValue('agbr_mode');
    var mtype = getValue('agbr_type');
    var ds_id = getValue('agbr_inp_ds').trim();

    if (mode === 'catalog') {
      echo(\"rk.header('IPUMS \" + col + \" Catalog: \" + mtype + \"', level = 3)\\n\");
    } else {
      echo(\"rk.header('IPUMS \" + col + \" Dataset Tables: \" + ds_id + \"', level = 3)\\n\");
    }
    echo(\"if (nrow(ipums_agg_meta) == 0) {\\n\");
    echo(\"  rk.print('No matching records found.')\\n\");
    echo(\"} else {\\n\");
    echo(\"  rk.results(utils::head(ipums_agg_meta, 200))\\n\");
    echo(\"  if (nrow(ipums_agg_meta) > 200) rk.print(paste('Showing first 200 of', nrow(ipums_agg_meta), 'rows. Use Filter text or Save to workspace to inspect all.'))\\n\");
    echo(\"}\\n\");
    echo(\"if (!is.null(ipums_agg_geogs)) {\\n\");
    echo(\"  rk.header('Available Geographic Levels / Tabulation Geographies', level = 4)\\n\");
    echo(\"  rk.results(ipums_agg_geogs)\\n\");
    echo(\"}\\n\");
  ")

  cmp_agg_browse <- rk.plugin.component(
    "Browse Aggregate Metadata",
    xml = list(dialog = dialog_agbr, logic = logic_agbr),
    js = list(require = c("ipumsr"), results.header = FALSE, calculate = js_calc_agbr, printout = js_print_agbr),
    hierarchy = list("data", "Official Statistics", "IPUMS")
  )

  # =========================================================================================
  # COMPONENTE 8: Extract History & Re-download (All API Collections)
  # =========================================================================================
  hist_api  <- rk.XML.input("IPUMS API Key (leave empty if stored in .Renviron)", id.name = "hist_inp_apikey")
  hist_col  <- rk.XML.dropdown("IPUMS Collection", id.name = "hist_col", options = list(
    "IPUMS USA (usa)"                     = list(val = "usa", chk = TRUE),
    "IPUMS CPS (cps)"                     = list(val = "cps"),
    "IPUMS International (ipumsi)"        = list(val = "ipumsi"),
    "IPUMS NHGIS (nhgis)"                 = list(val = "nhgis"),
    "IPUMS IHGIS (ihgis)"                 = list(val = "ihgis"),
    "IPUMS ATUS (atus)"                   = list(val = "atus"),
    "IPUMS AHTUS (ahtus)"                 = list(val = "ahtus"),
    "IPUMS MTUS (mtus)"                   = list(val = "mtus"),
    "IPUMS NHIS (nhis)"                   = list(val = "nhis"),
    "IPUMS MEPS (meps)"                   = list(val = "meps"),
    "IPUMS DHS (dhs)"                     = list(val = "dhs")
  ))
  hist_mode <- rk.XML.dropdown("Action", id.name = "hist_mode", options = list(
    "Browse Recent Extract History"         = list(val = "list", chk = TRUE),
    "Download / Resume Extract by Number"   = list(val = "download")
  ))
  hist_n     <- rk.XML.spinbox("How many recent extracts to show", min = 1, max = 50, initial = 10, id.name = "hist_spin_n")
  hist_num   <- rk.XML.spinbox("Extract Number", min = 1, max = 999999, initial = 1, id.name = "hist_spin_num")
  hist_fidx  <- rk.XML.spinbox("Aggregate File Index (NHGIS/IHGIS)", min = 1, max = 50, initial = 1, id.name = "hist_spin_fidx")
  hist_resub <- rk.XML.cbox("Automatically resubmit if expired (creates a new extract number)", value = "TRUE", chk = FALSE, id.name = "hist_chk_resub")

  hist_fac      <- rk.XML.cbox("Convert value labels to factors (Microdata)", value = "TRUE", chk = TRUE, id.name = "hist_chk_factors")
  hist_lbl      <- rk.XML.cbox("Apply variable labels for RKWard Data Viewer", value = "TRUE", chk = TRUE, id.name = "hist_chk_varlbl")
  hist_join     <- rk.XML.cbox("Auto-join Shapefile by GISJOIN (NHGIS, requires sf)", value = "TRUE", chk = FALSE, id.name = "hist_chk_join")
  # REGLA #3: Nombres fijos en calculate -> 'hist_data' y 'hist_shp_data'
  hist_save_tab <- rk.XML.saveobj("Save History Table or Downloaded Data as", initial = "hist_data", chk = TRUE, id.name = "hist_save_tab")
  hist_save_shp <- rk.XML.saveobj("Save Spatial / Joined Data (sf) as (NHGIS shapefiles only)", initial = "hist_shp_data", chk = FALSE, id.name = "hist_save_shp")

  dialog_hist <- rk.XML.dialog(
    rk.XML.tabbook(tabs = list(
      "Setup & Action" = rk.XML.col(
        hist_api, hist_col, hist_mode, hist_n,
        rk.XML.row(hist_num, hist_fidx),
        hist_resub
      ),
      "Output" = rk.XML.col(
        hist_fac, hist_lbl, hist_join, hist_save_tab, hist_save_shp,
        rk.XML.stretch()
      )
    )),
    label = "Extract History & Re-download"
  )

  conv_hist_list <- rk.XML.convert(sources = list(string = hist_mode), mode = c(equals = "list"), id.name = "conv_hist_list")
  conv_hist_dl   <- rk.XML.convert(sources = list(string = hist_mode), mode = c(equals = "download"), id.name = "conv_hist_dl")
  logic_hist <- rk.XML.logic(
    conv_hist_list,
    conv_hist_dl,
    rk.XML.connect(governor = conv_hist_list, client = hist_n, set = "enabled"),
    rk.XML.connect(governor = conv_hist_dl, client = hist_num, set = "enabled"),
    rk.XML.connect(governor = conv_hist_dl, client = hist_fidx, set = "enabled"),
    rk.XML.connect(governor = conv_hist_dl, client = hist_resub, set = "enabled"),
    rk.XML.connect(governor = conv_hist_dl, client = hist_fac, set = "enabled"),
    rk.XML.connect(governor = conv_hist_dl, client = hist_lbl, set = "enabled"),
    rk.XML.connect(governor = conv_hist_dl, client = hist_join, set = "enabled")
  )

  js_calc_hist <- rk.paste.JS("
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
      echo(\"set_ipums_api_key('\" + api + \"', save = TRUE)\\n\\n\");
    }

    echo(\"hist_data <- NULL\\nhist_shp_data <- NULL\\n\\n\");

    if (mode === 'list') {
      echo(\"hist_list <- ipumsr::get_extract_history('\" + col + \"', how_many = \" + how_many + \")\\n\");
      echo(\"if (length(hist_list) == 0) {\\n\");
      echo(\"  hist_data <- data.frame(extract_id = character(0), number = integer(0), status = character(0), downloadable = logical(0), description = character(0))\\n\");
      echo(\"} else {\\n\");
      echo(\"  hist_data <- data.frame(\\n\");
      echo(\"    extract_id   = sapply(hist_list, function(x) paste0(x$collection, ':', x$number)),\\n\");
      echo(\"    number       = sapply(hist_list, function(x) x$number),\\n\");
      echo(\"    status       = sapply(hist_list, function(x) x$status),\\n\");
      echo(\"    downloadable = sapply(hist_list, function(x) identical(x$status, 'completed') && length(x$download_links) > 0),\\n\");
      echo(\"    description  = sapply(hist_list, function(x) if (is.null(x$description) || length(x$description) == 0) '' else as.character(x$description)),\\n\");
      echo(\"    stringsAsFactors = FALSE\\n\");
      echo(\"  )\\n\");
      echo(\"}\\n\");
    } else {
      echo(\"ext_id <- paste0('\" + col + \"', ':', \" + ext_num + \")\\n\");
      echo(\"chk <- ipumsr::get_extract_info(ext_id)\\n\");
      echo(\"has_links <- identical(chk$status, 'completed') && length(chk$download_links) > 0\\n\\n\");

      echo(\"if (!has_links) {\\n\");
      echo(\"  if (chk$status %in% c('queued', 'started', 'produced')) {\\n\");
      echo(\"    cat('Extract', ext_id, 'is currently', chk$status, '- waiting for completion...\\\\n')\\n\");
      echo(\"    flush.console()\\n\");
      echo(\"    sub_ext <- chk\\n\");
      echo(\"  } else {\\n\");
      if (do_resub) {
        echo(\"    cat('Extract', ext_id, 'is', chk$status, '(expired or unavailable). Resubmitting definition...\\\\n')\\n\");
        echo(\"    flush.console()\\n\");
        echo(\"    sub_ext <- ipumsr::submit_extract(chk)\\n\");
        echo(\"    cat('New extract number:', sub_ext$number, '\\\\n')\\n\");
        echo(\"    flush.console()\\n\");
      } else {
        echo(\"    stop('Extract ', ext_id, ' is not downloadable (status: ', chk$status, ', expired or failed). Enable Automatically resubmit if expired.')\\n\");
      }
      echo(\"  }\\n\");
      echo(\"  wait_sec <- 5\\n\");
      echo(\"  repeat {\\n\");
      echo(\"    Sys.sleep(wait_sec)\\n\");
      echo(\"    chk <- tryCatch(ipumsr::get_extract_info(sub_ext), error = function(e) {\\n\");
      echo(\"      cat('Transient network error while checking status, retrying...\\\\n')\\n\");
      echo(\"      flush.console()\\n\");
      echo(\"      NULL\\n\");
      echo(\"    })\\n\");
      echo(\"    if (!is.null(chk)) {\\n\");
      echo(\"      cat('Extract status:', chk$status, '\\\\n')\\n\");
      echo(\"      flush.console()\\n\");
      echo(\"      if (chk$status == 'completed' && length(chk$download_links) > 0) break\\n\");
      echo(\"      if (chk$status %in% c('failed', 'canceled', 'cancelled')) stop('IPUMS extract ', chk$status)\\n\");
      echo(\"    }\\n\");
      echo(\"    wait_sec <- min(wait_sec + 10, 60)\\n\");
      echo(\"  }\\n\");
      echo(\"}\\n\\n\");

      echo(\"dl_files <- tryCatch(ipumsr::download_extract(chk), error = function(e) {\\n\");
      echo(\"  cat('Download interrupted, retrying in 5 seconds...\\\\n')\\n\");
      echo(\"  Sys.sleep(5)\\n\");
      echo(\"  ipumsr::download_extract(chk)\\n\");
      echo(\"})\\n\\n\");

      if (col === 'nhgis' || col === 'ihgis') {
        echo(\"shp_files <- dl_files[grepl('_shape', basename(dl_files), ignore.case = TRUE)]\\n\");
        echo(\"tab_files <- setdiff(dl_files, shp_files)\\n\");
        echo(\"if (length(tab_files) > 0) {\\n\");
        echo(\"  cat('Files inside tabular archive:\\\\n')\\n\");
        echo(\"  print(ipumsr::ipums_list_files(tab_files[1]))\\n\");
        echo(\"  agg_raw <- ipumsr::read_ipums_agg(tab_files[1], file_select = \" + fidx + \")\\n\");
        echo(\"  hist_data <- as.data.frame(agg_raw)\\n\");
        echo(\"}\\n\");
        echo(\"if (length(shp_files) > 0) {\\n\");
        echo(\"  if (!requireNamespace('sf', quietly = TRUE)) stop('Package sf is required to read IPUMS shapefiles.')\\n\");
        echo(\"  shp_raw <- ipumsr::read_ipums_sf(shp_files[1])\\n\");
        if (do_join) {
          echo(\"  if (exists('agg_raw')) {\\n\");
          echo(\"    hist_shp_data <- ipumsr::ipums_shape_left_join(agg_raw, shp_raw, by = 'GISJOIN')\\n\");
          echo(\"  } else {\\n\");
          echo(\"    hist_shp_data <- shp_raw\\n\");
          echo(\"  }\\n\");
        } else {
          echo(\"  hist_shp_data <- shp_raw\\n\");
        }
        echo(\"}\\n\");
      } else {
        echo(\"hist_raw <- ipumsr::read_ipums_micro(dl_files[1])\\n\");
        if (do_fac) {
          echo(\"hist_raw <- hist_raw %>% dplyr::mutate(dplyr::across(where(haven::is.labelled), ipumsr::as_factor))\\n\");
        }
        echo(\"hist_data <- as.data.frame(hist_raw)\\n\");
      }

      if (do_lbl) {
        echo(\"if (!is.null(hist_data)) {\\n\");
        echo(\"  for (col_name in names(hist_data)) {\\n\");
        echo(\"    lbl <- attr(hist_data[[col_name]], 'label')\\n\");
        echo(\"    if (!is.null(lbl)) {\\n\");
        echo(\"      attr(hist_data[[col_name]], 'variable.label') <- lbl\\n\");
        echo(\"      attr(hist_data[[col_name]], '.rk.meta') <- list(label = lbl)\\n\");
        echo(\"    }\\n\");
        echo(\"  }\\n\");
        echo(\"}\\n\");
      }
    }
  ")

  js_print_hist <- rk.paste.JS("
    var col = getValue('hist_col').toUpperCase();
    var mode = getValue('hist_mode');

    if (mode === 'list') {
      echo(\"rk.header('IPUMS Extract History: \" + col + \"', level = 3)\\n\");
      echo(\"if (nrow(hist_data) == 0) {\\n\");
      echo(\"  rk.print('No extracts found for this collection.')\\n\");
      echo(\"} else {\\n\");
      echo(\"  rk.results(hist_data)\\n\");
      echo(\"}\\n\");
    } else {
      echo(\"cat('========================================\\\\n')\\n\");
      echo(\"cat(' IPUMS EXTRACT RE-DOWNLOAD SUCCESSFUL\\\\n')\\n\");
      echo(\"cat('========================================\\\\n')\\n\");
      echo(\"if (!is.null(hist_data)) cat('Data saved as: \" + getValue('hist_save_tab') + \"\\\\n')\\n\");
      echo(\"if (!is.null(hist_shp_data)) cat('Spatial data (sf) saved as: \" + getValue('hist_save_shp') + \"\\\\n')\\n\");
    }
  ")

  cmp_history <- rk.plugin.component(
    "Extract History & Re-download",
    xml = list(dialog = dialog_hist, logic = logic_hist),
    js = list(require = c("ipumsr", "dplyr"), results.header = FALSE, calculate = js_calc_hist, printout = js_print_hist),
    hierarchy = list("data", "Official Statistics", "IPUMS")
  )

   # =========================================================================================
  # Final Skeleton Assembly
  # =========================================================================================

  unlink("rk.ipumsr", recursive = TRUE)

  rk.plugin.skeleton(
    about = about_info,
    path = ".",
    xml = list(dialog = dialog_cps),
    js = list(require = c("ipumsr", "dplyr"), results.header = FALSE, calculate = js_calc_cps, printout = js_print_cps),
    pluginmap = list(name = "Download IPUMS CPS", hierarchy = list("data", "Official Statistics", "IPUMS")),
    components = list(
      cmp_pool,
      cmp_usa,
      cmp_ipumsi,
      cmp_timeuse,
      cmp_health,
      cmp_dhs,
      cmp_browse,
      cmp_agg_dl,
      cmp_agg_browse,
      cmp_history
    ),
    dependencies = dependencies_node,
    create = c("pmap", "xml", "js", "desc", "rkh"),
    overwrite = TRUE,
    load = TRUE
  )
})
