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
      desc = "IPUMS API Data Downloader (CPS ASEC Multi-year) and Survey Weight Tools",
      version = "0.0.2",
      date = format(Sys.Date(), "%Y-%m-%d"),
      url = "https://github.com/AlfCano/rk.ipumsr",
      license = "GPL (>= 3)"
    )
  )

  dependencies_node <- rk.XML.dependencies(
    dependencies = list(R.min = "3.5.0"),
    package = list(c(name = "ipumsr"), c(name = "dplyr"))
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
      var ev = \"c('\" + extra_vars.split('\\n').join(\"', '\") + \"')\";
      echo(\"var_list <- c(var_list, \" + ev + \")\\n\");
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
    echo(\"cps_asec_data <- read_ipums_micro(download_extract(wait_for_extract(submit_extract(cps_extract))))\\n\\n\");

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
  col_weight <- rk.XML.varslot("Weight variable (e.g. EARNWT, ASECWT)", source=var_sel, required=TRUE, id.name="slot_wt")
  new_wt_name <- rk.XML.input("Name for the new adjusted weight variable", initial="WEIGHT_POOLED", id.name="inp_new_wt")

  dialog_pool <- rk.XML.dialog(rk.XML.row(var_sel, rk.XML.col(var_data, col_year, col_weight, new_wt_name)), label="Adjust Pooled Weights")

  js_calc_pool <- rk.paste.JS("
    var data = getValue('slot_data');
    var yr_col = getValue('slot_year.shortname');
    var wt_col = getValue('slot_wt.shortname');
    var new_wt = getValue('inp_new_wt');

    echo(\"n_years <- length(unique(na.omit(\" + data + \"[['\" + yr_col + \"']])))\\n\");
    echo(\"cat('========================================\\\\n')\\n\");
    echo(\"cat(' Adjusting weights for', n_years, 'distinct years.\\\\n')\\n\");
    echo(\"cat(' Original Weight:', '\" + wt_col + \"', '\\\\n')\\n\");
    echo(\"cat(' New Weight:', '\" + new_wt + \"', '\\\\n')\\n\");
    echo(\"cat('========================================\\\\n')\\n\");

    echo(\".GlobalEnv$\" + data + \"[['\" + new_wt + \"']] <- .GlobalEnv$\" + data + \"[['\" + wt_col + \"']] / n_years\\n\");
  ")

  cmp_pool <- rk.plugin.component("Adjust Pooled Weights", xml = list(dialog = dialog_pool), js = list(calculate = js_calc_pool), hierarchy = list("data", "Official Statistics", "IPUMS"))


  # =========================================================================================
  # 4. Final Skeleton Assembly
  # =========================================================================================

  # LIMPIEZA PREVIA: Para evitar el error de "File already exists" en rkwarddev
  unlink("rk.ipumsr", recursive = TRUE)

  rk.plugin.skeleton(
    about = about_info,
    path = ".",
    xml = list(dialog = dialog_cps),
    js = list(require = c("ipumsr", "dplyr"), results.header = FALSE, calculate = js_calc_cps, printout = js_print_cps),
    pluginmap = list(name = "Download IPUMS CPS", hierarchy = list("data", "Official Statistics", "IPUMS")),
    components = list(cmp_pool),
    dependencies = dependencies_node,
    create = c("pmap", "xml", "js", "desc", "rkh"),
    overwrite = TRUE,
    load = TRUE
  )
})
