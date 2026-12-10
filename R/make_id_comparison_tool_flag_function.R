#' Make id comparison flag columns based as ids are compared
#' The final data frame will have rows added to identify duplicate primary or secondary foreign ids, missing primary or secondary foreign ids, ids that are duplicates because there a multiple unique primary keys for a given id, there is a mismatch to aid in the determination as to why an ID row is flagged
#'
#' @param df_keys        A data frame that has all of the ids that are being compared (as made by the combine_ids function)
#' @param prim_f_key_vec A vector of the primary foreign ids in order that matches the corresponding df_keys (put NAs as placeholders for dfs that do not have a primary foreign id) 
#' @param sec_f_key_vec  A vector of the secondary foreign ids in order that matches the corresponding df_keys (put NAs as placeholders for dfs that do not have a secondary foreign id). Put NULL if there is no secondary foreign id
#' @param unique_key_vec A vector of the primary key in order that matches the corresponding df_keys (put NAs as placeholders for dfs that do not have a primary key) 
#'
#' @returns df_keys7     A data frame that has all of the matched primary foreign ids, secondary foreign ids and primary keys along with the checks for missing, duplicated, mismatched or mulitple ids
#' @export
#'
#' @examples
identify_problem_ids <- function(df_keys, prim_f_key_vec, sec_f_key_vec, unique_key_vec){
  #Identify which rows are good across the board and can be filtered out
  
  #Remove all the NAs so we have a vector with NAs and one without
    unique_key_vec_no_na <- unique_key_vec[unique_key_vec != "NA"]
    prim_f_key_vec_no_na <- prim_f_key_vec[prim_f_key_vec != "NA"]
  if(!is.null(sec_f_key_vec)){
    sec_f_key_vec_no_na  <- sec_f_key_vec[sec_f_key_vec   != "NA"]
  }
  
  
  #1. Identify missing or extra primary foreign IDs
  df_keys1 <- df_keys%>%
    dplyr::mutate(row_id = row_number())%>% #Add a row_id
    dplyr::mutate(miss_pfid = if_else(if_any(all_of(prim_f_key_vec_no_na), is.na), 1, 0))
  
  #2. Identify missing or extra secondary foreign IDs (if secondary IDs are included)
  if(!is.null(sec_f_key_vec)){
    df_keys1 <- df_keys1%>%
      dplyr::mutate(miss_sfid = if_else(if_any(all_of(sec_f_key_vec_no_na), is.na), 1, 0))
  }
  
  #3. Identify duplicates caused by multiple primary keys for a given foreign ID
  
  #Identfy all the primary keys that are duplicated (excluding NAs)
  all_pfid_dups_ind <- which(duplicated(df_keys1[prim_f_key_vec_no_na]))
  all_pfid_dups     <- df_keys1[all_pfid_dups_ind,prim_f_key_vec_no_na]
  uni_pfid_dups     <- unique(unlist(all_pfid_dups))
  
  uni_pfid_dups <- uni_pfid_dups[!is.na(uni_pfid_dups)]
  
  #New dataframe to add to
  df_no_pfid_dup_multi_key <- data.frame(prim_fid = character(), multi_keys = character())
  
  #Counter
  p <- 1
  
  for(pfid in uni_pfid_dups){
    #filter for the primary foreign id in any of the primary foreign id columns
    filt1 <- dplyr::filter(df_keys1, if_any(all_of(prim_f_key_vec_no_na), ~ .x == pfid))
    
    # Logical per column: TRUE if the column has no duplicated values
    col_is_unique <- sapply(filt1[unique_key_vec_no_na], function(x) !anyDuplicated(x))
    
    # Names of the columns with no duplicates
    not_dup_cols <- names(col_is_unique)[col_is_unique]
    
    #record primary id and which columns have unique_keys causing the duplication
    df_no_pfid_dup_multi_key[p, "prim_fid"] <- pfid
    df_no_pfid_dup_multi_key[p, "multi_keys"] <- paste(not_dup_cols, collapse = ",")
    
    #Add 1 to counter
    p <- p + 1
  }
  
  #Filter blanks and NAs
  multi_key_df_pfid <- df_no_pfid_dup_multi_key%>%
    dplyr::filter(!is.na(multi_keys),
           !multi_keys == "")
  
  #Identify the rows in df_keys1 that match the pfid
  matches_pfid <- df_keys1 %>%
    dplyr::select(row_id, all_of(prim_f_key_vec_no_na)) %>%
    tidyr::pivot_longer(cols = -row_id, names_to = "matched_col", values_to = "prim_fid") %>% #Get all the primary foreign ids in a single column for the inner join
    dplyr::filter(!is.na(prim_fid)) %>%
    dplyr::inner_join(multi_key_df_pfid, by = "prim_fid")%>%
    dplyr::select(-matched_col)%>%
    dplyr::distinct()
  
  #### It's expected that there will be multiple secondary foreign ids if there is more than one primary foreign id per secondary foreign ID.
  #Therefore we only need to check the primary keys associated with duplicates of the primary foreign id
  #Get a column for each flag
  key_flags_pfid <- matches_pfid %>%
    tidyr::separate_rows(multi_keys, sep = ",")%>% #This makes a new row if there is more than one column that has multiple keys
    dplyr::mutate(present = 1L) %>%
    tidyr::pivot_wider(names_from = multi_keys, #Make a column for each key type and add "multi_" to them to indicate there are multiple IDs for this column name
                values_from = present,
                values_fill = 0L,
                names_prefix = "multi_")
  
  #Now join back to df_keys1
  df_keys3 <- df_keys1 %>%
    dplyr::left_join(key_flags_pfid, by = "row_id")%>%
    dplyr::mutate(across(starts_with("multi_"), ~ replace_na(.x, 0L)))%>%
    dplyr::select(-prim_fid)
  
  #4. Now identify duplicate foreign IDs (cannot distinguish whether they are duplicated due to either the a primary or secondary foreign ID was included in the df)
  df_keys4 <- df_keys3%>%
    dplyr::mutate(dup_pfid_or_sfid = as.integer(dplyr::if_any(dplyr::all_of(prim_f_key_vec_no_na), \(x) x %in% uni_pfid_dups) &
                                     dplyr::if_all(dplyr::starts_with("multi"), \(x) x == 0)))
  #Note \(x) is the new ~.x which is a shorthand for (in this case) if_any(cols, function(x) x %in% uni_pfid_dups)
        
  #5. Identify mismatching primary foreign IDs
  df_keys5 <- df_keys4%>%
    rowwise() %>%
    mutate(mismatch_pfid = as.integer(n_distinct(c_across(all_of(prim_f_key_vec_no_na)), na.rm = TRUE) > 1)) %>%
    ungroup()
  
  #6. Identify mismatching secondary foreign IDs
  df_keys6 <- df_keys5%>%
    rowwise() %>%
    mutate(mismatch_sfid = as.integer(n_distinct(c_across(all_of(sec_f_key_vec_no_na)), na.rm = TRUE) > 1)) %>%
    ungroup()
  
  #7
  #Now identify the rows that need to be checked and filter out the ones that don't (that have all 0s)
  move_to_ind <- length(unique_key_vec)
  col_to_move_after <- unique_key_vec[move_to_ind]
  
  
  df_keys7 <- df_keys6%>%
    filter(if_any(starts_with(c("miss", "multi", "dup", "mismatch")), \(x) x == 1))%>%
    mutate(comments = "",
           no_change = "NA",
           confirmed_missing = "NA",
           rowid = 1,
           log_response_id = 2)%>%
    dplyr::select(rowid, log_response_id, everything())%>%
    dplyr::select(-row_id)%>%
    dplyr::relocate(comments, no_change, confirmed_missing, .after = all_of(col_to_move_after))%>%
    dplyr::relocate(join_IND_id_key, .after = last_col())
  
  if(!is.null(sec_f_key_vec)){
    df_keys7 <- df_keys7%>%
      dplyr::relocate(join_SEC_id_key, .after = last_col())
  }
  
  
  
  return(df_keys7)
}
