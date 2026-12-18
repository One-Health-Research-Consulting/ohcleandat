## recreate dm object so that you can have implicit tables
## should probably make it an s3 class

ocd_new_data_package<- function(datasets = NULL, pks = NULL, fks = NULL){


  if(is.null(pks)){
    pks = data.frame(dataset = character(), # name of dataset
                     col_name = character(),  # name of pk col
                     universal_name = character()) # an alias for generic primary key names like "id"
  }


  if(is.null(fks)){
    fks = data.frame(dataset = character(),
                     col_name = character(),  # where is it coming from
                     # dataset_target = "",name_target = "",   # where do we expect it to go to -- may be unnecessary, just need to build implied tables
                     universal_name = character()) # required so we can build out implicit tables and map back to pks
  }

  if(is.null(datasets)){
    datasets = list()
  }

  out <- list(
    # primary keys for all datasets in the package
    pks = pks,
    # foreign keys for all datasets in the package
    fks = fks,
    datasets = datasets

  )

  class(out) <- "ocd_data_package"
  return(out)
}

## do this once things are up and running
ocd_valite_data_pacakge <- function(){
 NULL
}

## datasets are added one at a time (sorry)
## consider allowing addtion of pk and fks


ocd_add_dataset<- function(ocd_data_package, dataset_name,  semiclean_data = NULL, inferred_table = FALSE){
  # check that ocd_data_package is a data package
  # check that the data are not already there
  #
  ## look for repeated name
  if(dataset_name %in% names(ocd_data_package$datasets)){
    rlang::abort(message = "dataset_name is already in the data package")
  }
  ## look for repeated semiclean data (rlang::hash) if data is not null
  ## if null
  if(is.null(semiclean_data)){
    semiclean_data <- data.frame()
  }

  dataset_list <-  list(dataset_name = list(
    data = semiclean_data,
    data_hash = rlang::hash(semiclean_data),
    inferred_table = inferred_table,
    pk = character(),
    fks = list())
  )

  names(dataset_list) <- dataset_name

  ocd_data_package$datasets <- append(ocd_data_package$datasets,dataset_list)

  return(ocd_data_package)
}

# may need to make this an r6 object so that certain tables become immutable by users?
#' Add a primary key to a to a dataset in the ocd_data_package
#'
#' @param ocd_data_package
#' @param dataset_name
#' @param col_name
#' @param universal_name
#' @param overwrite
#'
#' @returns
#' @export
#'
#' @examples
ocd_add_pk <- function(ocd_data_package,dataset_name, col_name, universal_name, overwrite = FALSE){

  # add item to pk dataframe
  if(is.null(universal_name)){
    universal_name <- col_name
  }

  # check for universal name in pks
  if(universal_name %in% ocd_data_package$pks$univeral_name & !overwrite){
    rlang::abort("universal_name already listed in primary key table")
  }


  # add column to dataset item
  ocd_data_package$datasets[dataset_name][[1]] <- purrr::list_modify(ocd_data_package$datasets[dataset_name][[1]],
                                                                pk = col_name )

  ocd_data_package$datasets[dataset_name][[1]] <- purrr::list_modify(ocd_data_package$datasets[dataset_name][[1]],
                                                                pk_universal_name = universal_name )


  # check for pk in pks data frame
  pks <- ocd_data_package$pks
  pk <- data.frame(dataset = dataset_name, # name of dataset
                   col_name = col_name,  # name of pk col
                   universal_name = universal_name)

  # does it have a match in pks?
  check_pks <- dplyr::semi_join(ocd_data_package$pks, pk, by = c("dataset","col_name","universal_name"))

  if(nrow(check_pks) != 0 & !overwrite){
    rlang::abort("primary key has already been set")
  }

  # add back to into the package
  ocd_data_package$pks <- rbind(pk,pks) |> # pk has to come first so that distinct works as expected
    dplyr::distinct() # removes any duplicate rows


  return(ocd_data_package)
}

ocd_add_fk <- function(ocd_data_package,dataset_name, col_name, universal_name, overwrite = FALSE){
  # assert that ocd_data_package is right class

  # get fks list for dataset
  fks_local <- ocd_data_package$datasets[dataset_name][[1]]$fks

  # check if exists
  check_fks_local <- col_name %in% names(fks_local)

  if(check_fks_local & !overwrite){
    rlang::abort("this foreign key was already added for this dataset")
  }

  # set universal name to col_name if NULL
  if(is.null(universal_name)){
    universal_name <- col_name
  }

  # add universal name to that slot in the list
  fks_local[col_name] <- list(univeral_name = universal_name)

  ocd_data_package$datasets[dataset_name][[1]]$fks <- fks_local

  # add fk to data package foreign keys
  fk <- data.frame("dataset" = dataset_name, # name of dataset
                   "col_name" = col_name,  # name of pk col
                   "universal_name" = universal_name)

  fks_dp <- ocd_data_package$fks |>
    dplyr::distinct() # removes any duplicate rows allowing for overwrite


  # does it have a match in pks?
  check_fks_dp <- dplyr::semi_join(fks_dp, fk, by = c("dataset","col_name","universal_name"))

  if(nrow(check_fks_dp) != 0 & !overwrite){
    rlang::abort("foreign key has already been set. user overwrite = TRUE to replace
                 current value.")
  }

  # add back to into the package
  ocd_data_package$fks <- dplyr::bind_rows(fk,fks_dp) |>
    dplyr::distinct() # removes any duplicate rows

  return(ocd_data_package)
}

# make a matrix that is Dataset + Primary Key ~ Universal Name...
"# Dataset Name | Primary Key | Human ID | House Hold ID| fk100
   asdlfkj.        id.          HID
   'klj'           id          human_id
   '138'           odk_url.      NA     | hhid
"

ocd_make_key_matrix<- function(ocdat_package){
  # check class
  # check pk and fk tables have rows
  # pivot fk wider
  fks_wide <- ocdat_package$fks |>
    tidyr::pivot_wider(names_from = universal_name,values_from = col_name)

  pks_renamed <- ocdat_package$pks |>
    dplyr::select(dataset = dataset,
                  primary_key = col_name,
                  pk_universal_name = universal_name)

  ocdat_package$key_matrix  <- dplyr::left_join(fks_wide, pks_renamed, by = "dataset") |>
    dplyr::relocate(primary_key, pk_universal_name, .after = dataset)
}


