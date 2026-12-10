#' Make a dataframe of all primary keys and primary and secondary foreign keys to compare across data sets
#' Definitions: 
#' primary key - is an id for that row that is unique to that dataframe and not compareable across dataframes
#' primary foreign id - is the most specific foreign id found in the data sets that will be integrated. This will often be an individual id (e.g., sample id or participant id) All data sets that have this foreign id should be included in the comparison tool to ensure the IDs are cleaned the same way and at the same time.
#' secondary foreign id - if there is any clustering (e.g., at a site) this is the foreign id that is used across data sets to refer to this cluster level. There may not be a second id, then this would be given as NULL. This will often be an site id. All data sets that have this foreign id should be included in the comparison tool to ensure the IDs are cleaned the same way and at the same time.
#'
#'#' A data frame and id parameter is expected for each individual id dataframe, the function will automatically adjust to the number of dataframes indicated
#' if the user continues use the correct formatting for each additional dataframe added beyond the first two.
#'


####################################################################

#' @param num_dfs        The number of data frames that have either a primary or secondary foreign key.#' 
#' @param vec_df_abbrev  A vector of abbreviations to indicate what dataset the ID column comes from. This is added to the end of the ID column after integration to ensure columns that have the same name (e.g., id and id) are linked to the data set by the name (e.g., id_lab and id_field). This must be in the same order the dataframes are joined
#' @param df_ind_1       Data set 1, with at least the primary foreign id
#' @param df_id_1        Column name holding the primary foreign id in data set 1 to be matched across all other data that have the same primary identifier
#' @param df_key_1       Column name holding the primary key in data set 1 that is unique to that data set
#' @param df_second_id_1 Column name holding the secondary foreign id in data set 1 to be matched across all other data that have the same secondary identifier
#' @param df_ind_2       Data set 1, with at least the primary foreign id
#' @param df_id_2        Column name holding the primary foreign id in data set 2 to be matched across all other data that have the same primary identifier
#' @param df_key_2       Column name holding the primary key in data set 2 that is unique to that data set 
#' @param df_second_id_2 Column name holding the secondary foreign id in data set 2 to be matched across all other data that have the same secondary identifier
#' Continue with more dfs and IDs for any additional dataframes (if any parameter is not present in the data, then set these parameters to "NA", e.g., if there 
#' is no secondary or site identifier for data set 1, then set df_second_id_1 = "NA")
#'
#' @returns int_fin     A data frame that contains all of the appropiate primary foreign ids, secondary foreign ids and primary keys from the data sets provided, matched by the primary or secondary ids. 
#' NOTE: If data frames that have the same secondary foreign ID but an unrelated primary foreign ID, such that there is more than one row per secondary foreign ID, then those data frames should be run through the sec_for_id_list in a previous target. If not the number of rows in the output will likely be multiplied by the number of rows in each of the data frames with different primary foreign keys
#' @export
#'
#' @examples
combine_ids <- function(num_dfs, vec_df_abbrev, df_ind_1, df_id_1, df_key_1, df_second_id_1, df_ind_2, df_id_2, df_key_2, df_second_id_2, ...){
  #Make a list of all agruments supplied in the function, including any beyond combining the two dataframes for which arguments are provided
  nms <- setdiff(names(formals()), "...") #This allows us to include more than the two dataframes provided as parameters for the function
  supplied <- intersect(nms, names(match.call())[-1]) 
  arg_list <- c(mget(supplied), list(...))             #This gets a list of each argument from both the function's environment and the targets space
  
  arg_vec   <- names(arg_list)                        #This gets a vector of the name of each argument from both the function's environment and the targets space
  # If needed to test function  
  #    return(arg_vec)
  #  } 
  
  
  #Confirm the number of dfs they intended is equal to the number of dfs that were inputted as arguments using the specific naming system given in the description above
  if(!num_dfs == sum(stringr::str_detect(arg_vec, "ind") == TRUE)){
    stop("num_dfs does not equal the number of data frames submitted as arguments. Check naming convention if needed")
  }
  
  #Get lists/vectors for each data set that was be included
  list_dfs      <- arg_list[stringr::str_detect(arg_vec, "df_ind")]                               #List of data frames
  id_vec        <- unlist(arg_list[stringr::str_detect(arg_vec, "df_id")], use.names = FALSE)     #vector of primary foreign ids
  key_vec       <- unlist(arg_list[stringr::str_detect(arg_vec, "df_key")], use.names = FALSE)    #vector of primary keys
  second_id_vec <- unlist(arg_list[stringr::str_detect(arg_vec, "df_second")], use.names = FALSE) #vector of secondary foreign ids
  
  #Combine all of the vectors to list all the columns of interest
  all_cols_vec <- c(id_vec, key_vec, second_id_vec) 
  
  #Identify index of the last df
  last_df <- num_dfs
  
  #Integrate data set 1 with dataset 2 and so one for as many dfs as are supplied
  for(dfi in 1:num_dfs){
    
    #For the first set of dfs
    if(dfi == 1){
      #Get dfs from the list and combine
      df1 <- list_dfs[[dfi]]
      df_add <- list_dfs[[dfi + 1]]
      
      #Get the primary foreign ids from the vector and combine
      id1 <- id_vec[dfi]
      id1_add <- id_vec[dfi+1]
      
      #Get the primary keys from the vector and combine
      key1 <- key_vec[dfi]
      key_add <- key_vec[dfi+1]
      
      #Get the secondary foreign ids from the vector and combine
      secID1 <- second_id_vec[dfi]
      secID_add <- second_id_vec[dfi+1]
      
      #integrate first two dfs 
      integrated1 <- full_join(
        x = df1,
        y = df_add,
        by =  c(setNames(id1_add, id1)),#c(id1 = id_add),#
        keep = TRUE
      )
      
      #get the column names right because any duplicates will result in .x and .y being added
      cols_change1_list <- select_correct_columns(df = integrated1, id_name = id1, 
                                                  id_add_name = id1_add, key_name = key1, 
                                                  key_add_name = key_add, second_id_name = secID1,
                                                  second_id_add_name = secID_add, col_change_id = NULL, 
                                                  col_change_key = NULL,
                                                  col_change_sec = NULL)
      
      
      #Identify the columns to remove
      remove_cols <- c(cols_change1_list[["remove_id_col"]], cols_change1_list[["remove_key_col"]], cols_change1_list[["remove_sec_col"]]) #c(remove_id_col, remove_key_col)
      remove_cols_ind <- c(which(all_cols_vec %in% remove_cols), which(!all_cols_vec %in%  cols_change1_list[["int_col_names"]]), which(all_cols_vec == "NA"))
      
      #Identify the columns to add
      add_cols <- c(cols_change1_list[["add_id_col"]], cols_change1_list[["add_key_col"]], cols_change1_list[["remove_sec_col"]])
      all_cols_vec_no_dup <- c(add_cols, unique(all_cols_vec[-remove_cols_ind]))
      
      
      changed1_id_add <-  cols_change1_list[["id_add_dup"]]   #Primary foreign id from df_add
      changed1_id1d   <-  cols_change1_list[["id_dup"]]       #Primary foreign id from df1
      changed1_sec_add <- cols_change1_list[["sec_add_dup"]]  #Secondary foreign id from df_add
      changed1_sec1d   <- cols_change1_list[["sec_dup"]]      #Secondary foreign id from df1
      
      #Now keep only the columns of interest
      if(changed1_sec1d == "NA"){ #If df1 didn't have a secondary foreign id, only join by the primary foreign id
        int1_sh <- integrated1%>%
          mutate(join_IND_id_key = if_else(is.na(.data[[changed1_id1d]]), .data[[changed1_id_add]], .data[[changed1_id1d]]))%>%
          select(all_of(c(all_cols_vec_no_dup, "join_IND_id_key")))
      }else{
        int1_sh <- integrated1%>% # Or else join by the primary foreign id and secondary foreign id
          mutate(join_IND_id_key = if_else(is.na(.data[[changed1_id1d]]), .data[[changed1_id_add]], .data[[changed1_id1d]]),
                 join_SEC_id_key = if_else(is.na(.data[[changed1_sec1d]]), .data[[changed1_sec_add]], .data[[changed1_sec1d]]))%>%
          select(all_of(c(all_cols_vec_no_dup, "join_IND_id_key", "join_SEC_id_key")))
      }
      #Rename df to match other integrations    
      int_all <- int1_sh
      
    }else{
      
      ########################################
      ########################################
      #For any number of additional dataframes in the list (except the last, because we are always adding the next data frame to the rest)
      if(dfi != last_df){ 
        #Get next df and combine
        dfb <- list_dfs[[dfi + 1]]
        
        #Figure out which ids may be duplicates to columns already added to int_all (excluding NA)
        id_duplicated <- which(id_vec %in% id_vec[id_vec != "NA" & duplicated(id_vec)])
        key_duplicated <- which(key_vec %in% key_vec[key_vec != "NA" & duplicated(key_vec)])
        sec_duplicated <- which(second_id_vec %in% second_id_vec[second_id_vec != "NA" & duplicated(second_id_vec)])
        
        #Get the values for this df
        id_add <- id_vec[dfi+1]           #Primary foreign id from df_add
        key_b  <- key_vec[dfi+1]          #Primary key from df1 from df_add
        secID2 <- second_id_vec[dfi]      #Secondary foreign key from df
        secID_add <- second_id_vec[dfi+1] #Secondary foreign key from df_add
        
        
        #We may need to change a column name with .x or .y etc if two of the same column names have been used.
        check_change_id <- id_duplicated[which(id_duplicated < dfi + 1)]
        check_change_key <- key_duplicated[which(key_duplicated < dfi + 1)]
        check_change_sec <- sec_duplicated[which(sec_duplicated < dfi + 1)]
        
        #For primary foreign id
        if(length(check_change_id) > 0){ #Need to confirm that check_change_id is not zero so can compare it to id_add
          if(unique(id_vec[check_change_id])  == id_add){ #if the id value that has duplicates in the vector is the same as the new primary foreign id from the data set
            need_change_id <- length(check_change_id) #Then indicate the number of times this column name has been used so far
          }else{
            need_change_id <- NULL
          }
        }else{
          need_change_id <- NULL
        }
        
        #For primary key
        if(length(check_change_key) > 0){ #Need to confirm that check_change_key is not zero so can compare it to key_add
          if(unique(key_vec[check_change_key])  == key_b){ #if the key value that has duplicates in the vector is the same as the new key from the dataset
            need_change_key <- length(check_change_key) #Then indicate the number of times this column name has been used so far
          }else{
            need_change_key <- NULL
          }}else{
            need_change_key <- NULL
          }
        
        #For secondary foreign id
        if(length(check_change_sec) > 0){ #Need to confirm that check_change_sec is not zero so can compare it to sed_add
          if(unique(second_id_vec[check_change_sec])  == secID_add){ #if the sec_id value that has duplicates in the vector is the same as the new sec_id from the dataset
            need_change_sec <- length(check_change_sec) #Then indicate the number of times this column name has been used so far
          }else{
            need_change_sec <- NULL
          }}else{
            need_change_sec <- NULL
          }
        
        #A check to see if a secondary key has been joined to int_all yet. We only care if there are values or it is null
        check_SEC_key <- int_all$join_SEC_id_key
        
        #If no join_SEC_id_key column has previously been created and there's no secondary foreign ID being added, use only join_IND_id_key, which must have been created during the first round
        if(is.null(check_SEC_key) & secID_add == "NA" & id_add != "NA"){
          #integrate dfs 
          int_all2 <- full_join(
            x = int_all,
            y = dfb,
            by =  c("join_IND_id_key" = id_add),
            keep = TRUE
          )
          
          #get the column names right because any duplicates will result in .x and .y being added
          cols_change_list <- select_correct_columns(df = int_all2, id_name = "join_IND_id_key", 
                                                     id_add_name = id_add, key_name = NULL, key_add_name = key_b,
                                                     second_id_name = NULL, second_id_add_name = secID_add,
                                                     col_change_id = need_change_id, col_change_key = need_change_key,
                                                     col_change_sec = need_change_sec)
          
        }else{
          #If no join_SEC_id_key column has previously been created and there is a secondary foreign ID being added and the primary foreign ID was combined in a previous loop
          if(is.null(check_SEC_key) & secID_add != "NA" & id_add != "NA"){
            #integrate dfs - join on only the primary foreign ID
            int_all2 <- full_join(
              x = int_all,
              y = dfb,
              by =  c("join_IND_id_key" = id_add),
              keep = TRUE
            )
            
            #get the column names right because any duplicates will result in .x and .y being added
            cols_change_list <- select_correct_columns(df = int_all2, id_name = "join_IND_id_key", 
                                                       id_add_name = id_add, key_name = NULL, key_add_name = key_b,
                                                       second_id_name = secID_add, second_id_add_name = secID_add,
                                                       col_change_id = need_change_id, col_change_key = need_change_key,
                                                       col_change_sec = need_change_sec)
          }else{
            #If no join_SEC_id_key column has previously been created and there's a secondary foreign ID being added, but no primary_foreign key, use only join_IND_id_key, which must have been created during the first round
            if(is.null(check_SEC_key) & secID_add != "NA" & id_add == "NA"){
              #integrate dfs 
              int_all2 <- dplyr::full_join(
                x = int_all,
                y = dfb,
                by =  stats::setNames(secID_add, secID2),
                keep = TRUE
              )
              
              #get the column names right because any duplicates will result in .x and .y being added
              cols_change_list <- select_correct_columns(df = int_all2, id_name = "join_IND_id_key", 
                                                         id_add_name = NULL, key_name = NULL, key_add_name = key_b,
                                                         second_id_name = secID2, second_id_add_name = secID_add,
                                                         col_change_id = need_change_id, col_change_key = need_change_key,
                                                         col_change_sec = need_change_sec)
              
            }else{
             #If the join_SEC_id_key column has previously been created and there is a primary and secondary foreign ID being added
            if(id_add != "NA" & secID_add != "NA"){
              #integrate dfs 
              int_all2 <- full_join(
                x = int_all,
                y = dfb,
                by =  c("join_IND_id_key" = id_add, "join_SEC_id_key" = secID_add),
                keep = TRUE
              )
              
              #get the column names right because any duplicates will result in .x and .y being added
              cols_change_list <- select_correct_columns(df = int_all2, id_name = "join_IND_id_key", 
                                                         id_add_name = id_add, key_name = NULL, key_add_name = key_b,
                                                         second_id_name = "join_SEC_id_key", second_id_add_name = secID_add,
                                                         col_change_id = need_change_id, col_change_key = need_change_key,
                                                         col_change_sec = need_change_sec)
            }else{
              #If the join_SEC_id_key column has previously been created and only a secondary foreign ID is being added
              if(id_add == "NA" & secID_add != "NA"){
                #integrate dfs 
                int_all2 <- full_join(
                  x = int_all,
                  y = dfb,
                  by =  c("join_SEC_id_key" = secID_add),
                  keep = TRUE
                )
                
                #get the column names right because any duplicates will result in .x and .y being added
                cols_change_list <- select_correct_columns(df = int_all2, id_name = "join_IND_id_key", 
                                                           id_add_name = NULL, key_name = NULL, key_add_name = key_b,
                                                           second_id_name = "join_SEC_id_key", second_id_add_name = secID_add,
                                                           col_change_id = need_change_id, col_change_key = need_change_key,
                                                           col_change_sec = need_change_sec)
              }
            }
          }
          }
        }
        
        
        #Identify columns to remove
        remove_cols <- c(cols_change_list[["remove_id_col"]], cols_change_list[["remove_key_col"]], cols_change_list[["remove_sec_col"]]) #c(remove_id_col, remove_key_col)
        remove_cols_unused_ind <- which(!all_cols_vec %in%  cols_change_list[["int_col_names"]])
        remove_cols_ind <- which(colnames(int_all) %in% remove_cols)
        
        #Identify the columns to keep
        if(length(remove_cols_ind) == 0){
          cols_to_keep <- unique(c(colnames(int_all), all_cols_vec[-remove_cols_unused_ind]))
        }else{
          cols_to_keep <- unique(c(colnames(int_all)[-remove_cols_ind],all_cols_vec[-remove_cols_unused_ind]))
        }
        
        #Identify columns to add
        add_cols <- c(cols_change_list[["add_id_col"]], cols_change_list[["add_key_col"]], cols_change_list[["add_sec_col"]])
        #Must keep columns in order or it could add the .x and .y to the wrong column
        all_cols_vec_no_dup <- c(cols_to_keep, add_cols)
        
        #Identify the columns that need to be use for the join id keys
        changed_id_add  <- cols_change_list[["id_add_dup"]]  #Primary foreign id from df_add
        changed_id      <- cols_change_list[["id_dup"]]      #Primary foreign id from df1
        changed_sec_add <- cols_change_list[["sec_add_dup"]] #Secondary foreign id from df_add
        changed_sec     <- cols_change_list[["sec_dup"]]     #Secondary foreign id from df1
        
        #Create the join_id_keys and select correct columns
        #Now keep only the columns of interest
        if(is.null(changed_sec) & is.null(check_SEC_key) & !is.null(changed_id_add)){ #these are null not NAs as above because it's coming back from the list
          int2_sh <- int_all2%>%
            mutate(join_IND_id_key = if_else(is.na(.data[[changed_id]]), .data[[changed_id_add]], .data[[changed_id]]))%>%
            select(all_of(c(all_cols_vec_no_dup, "join_IND_id_key")))
        }else{
          if(!is.null(changed_sec) & is.null(check_SEC_key) & !is.null(changed_id_add)){
            int2_sh <- int_all2%>%
              mutate(join_IND_id_key = if_else(is.na(.data[[changed_id]]), .data[[changed_id_add]], .data[[changed_id]]))%>%
              mutate(join_SEC_id_key = if_else(is.na(.data[[changed_sec]]), .data[[changed_sec_add]], .data[[changed_sec]]))%>%
              select(all_of(c(all_cols_vec_no_dup, "join_IND_id_key", "join_SEC_id_key")))
          }else{
            if(!is.null(changed_sec) & is.null(check_SEC_key) & is.null(changed_id_add)){
              int2_sh <- int_all2%>%
                mutate(join_SEC_id_key = if_else(is.na(.data[[changed_sec]]), .data[[changed_sec_add]], .data[[changed_sec]]))%>%
                select(all_of(c(all_cols_vec_no_dup, "join_IND_id_key", "join_SEC_id_key")))
            }else{
            if(!is.null(changed_sec) & !is.null(check_SEC_key) & !is.null(changed_id_add)){
              int2_sh <- int_all2%>%
                mutate(join_IND_id_key = if_else(is.na(.data[[changed_id]]), .data[[changed_id_add]], .data[[changed_id]]))%>%
                mutate(join_SEC_id_key = if_else(is.na(.data[[changed_sec]]), .data[[changed_sec_add]], .data[[changed_sec]]))%>%
                select(all_of(c(all_cols_vec_no_dup, "join_IND_id_key", "join_SEC_id_key")))
            }else{
              if(!is.null(changed_sec) & !is.null(check_SEC_key) & is.null(changed_id_add)){
                #Wait until we have a value for both changed_sec and changed_sec_add so there are no NAs  in join_SEC_id_key
                int2_sh <- int_all2%>%
                  mutate(join_SEC_id_key = if_else(is.na(.data[[changed_sec]]), .data[[changed_sec_add]], .data[[changed_sec]]))%>%
                  select(all_of(c(all_cols_vec_no_dup, "join_IND_id_key", "join_SEC_id_key")))
              }
            }
          }
          }
        }
        
        int_all <- int2_sh
      }else{
        if(dfi == last_df){
          #Do nothing because there is no further df to add.
        }
      }
    }
  }
  
  #rename cols and order so primary foreign IDs are first, followed by secondary foreign IDs and primary key ids, then the join columns
  int_fin <- lab_df(df = int_all, vec_abbrev = vec_df_abbrev, vec_id_dup = id_duplicated, 
                    vec_id = id_vec, vec_key = key_vec, vec_sec = second_id_vec,
                    vec_key_dup = key_duplicated, vec_sec_dup = sec_duplicated, num_vec = 3)
  
  
  return(int_fin)
  
}


##########################################################


#' Select the right column names as any duplicates will have and added .x and .y and we need to keep those in the columns that are kept during the integrations. 
#' But we don't want to keep all the additional columns added by each dataframe integration. This is run within the combine_ids function
#'
#' @param df                 The most recently integrated dataframe
#' @param id_name            The primary foreign id column name from the first data frame that was integrated, after the first loop, this will always be "join_IND_id_key"
#' @param id_add_name        The primary foreign id column name from the second data frame that was integrated. This may be NULL if the data sets were only joined on the secondary foreign ids
#' @param key_name           The primary key column name from the first data frame that was integrated. This is always NULL after the first loop of the combine_ids function.
#' @param key_add_name       The primary key column name from the second data frame that was integrated. This should never by NULL
#' @param second_id_name     The secondary foreign id column name from the first data frame that was integrated, after the first loop in which the both data frames have a secondary foreign key, this will always be "join_SEC_id_key"
#' @param second_id_add_name The secondary foreign id column name from the second data frame that was integrated. This may be NULL if the data sets were only joined on the primary foreign ids 
#' @param col_change_id      This is either NULL or need_change_id. It is need_change_id if the primary foreign id value for the current loop duplicates one of the primary foreign ids already used in the integrated data set. The parameter indicates the number of times this column name has been used so far
#' @param col_change_key     This is either NULL or need_change_key It is need_change_key if the key value for the current loop duplicates one of the primary keys already used in the integrated data set. The parameter indicates the number of times this column name has been used so far 
#' @param col_change_sec     This is either NULL or need_change_sec It is need_change_sec if the secondary foreign id value for the current loop duplicates one of the secondary foreign ids already used in the integrated data set. The parameter indicates the number of times this column name has been used so far 

#' @returns output_list      This is a list that contains primary foreign ids, secondary foreign ids and primary keys that need to be removed (remove_id_col, remove_key_col, remove_sec_col) or added (add_id_col, add_key_col, add_sec_col) to the data set. It also contains the primary foreign id, primary key and secondary foreign ids from the first (id_dup, key_dup, sec_dup) and second (id_add_dup, key_add_dup, sec_add_dup) data sets that were integrated in the step before this function is called. It also contains a list of the column names in the df taken into the function (without any columns that have "_orig" to them) 
#' @export
#'
#' @examples
select_correct_columns <- function(df, id_name, id_add_name, key_name, key_add_name, second_id_name, second_id_add_name, col_change_id, col_change_key, col_change_sec ){
  
  #Remove _orig names as they will flag as duplicates
  df_no_orig <- select(df, -contains("orig"))
  #Get the columns in this dataset
  int_col_names <- colnames(df_no_orig)#c(colnames(df1), colnames(df_add))
  
  
  #if the neither primary foreign ID is NULL
  if(!is.null(id_name) & !is.null(id_add_name)){
    #ID columns have the same name, then one is .x and one is .y and the comparison column was created during this loop so we know it's x and y
    #This only can happen if it's the first time through, otherwise id_name will = join_IND_id_key
    if(id_name == id_add_name){ #If the primary foreign ID of the first (id_name) and second (id_add_name) are the same (e.g. id and id), add the .x and .y (id.x and id.y), and put these new names in the add_id_col vector and remove the original foreign primary id (id)
      id_dup        <- paste0(id_name, ".x")
      id_add_dup    <- paste0(id_add_name, ".y")
      add_id_col    <- c(id_dup, id_add_dup)
      remove_id_col <- id_name
      
    }else{
      #This will be overwritten below if other conditions exist
      id_dup        <- id_name#(keep primary_id_name)
      id_add_dup    <- id_add_name   #(keep primary_id_add_name)
      add_id_col    <- NULL    #Don't add any column names
      remove_id_col <- NULL   #(don't remove any column names)
    }
  }
  
  
  #If the column name is used more than once and the loop has already passed the first one, then col_change_id will not be NULL
  #Use id_add_name because id_name will often be "join_IND_id_key"
  if(!is.null(col_change_id) & !is.null(id_add_name)){
    #If the column name has only been included once before
    if(col_change_id == 1){ #Then both the previously included primary foreign id and the joined primary foreign id are the same and were changed to .x and .y during this loop
      id_dup        <- paste0(id_add_name, ".x")
      id_add_dup    <- paste0(id_add_name, ".y")
      add_id_col    <- c(id_dup, id_add_dup)
      remove_id_col <- NULL
    }else{
      #If the number of columns with this name (col_change_id) is even, then we need to add a letter to both the previously used primary foreign id and the primary foreign id for this loop
      if(col_change_id %% 2 != 0){
        #r will keep adding .x and .y after the duplicated columns id.x, id.y, id.x.x, id.y.y and so on
        #Need to figure out how many letters to use
        let_add_ind    <- floor((col_change_id + 1)/2)  #Add 1 to get it to the dfi number to get the total number of columns that have the same id, including the sec_add. Divide by 2 to know how many times .x and .y should be added
        add_x      <- paste0(rep(".x", let_add_ind), collapse = "")
        add_y      <- paste0(rep(".y", let_add_ind), collapse = "")
        
        id_dup         <- paste0(id_add_name, add_x)
        id_add_dup     <- paste0(id_add_name, add_y)
        add_id_col     <- c(id_dup, id_add_dup)
        remove_id_col  <- id_add_name
        
        
      }else{
        #if the number of columns with this name (col_change_id) is odd, then during this loop it keeps it doesn't get a letter added to it because the first two have been changed to columns primary_id.x and primary_id.y 
        id_dup        <- id_name     #(keep primary_foreign_id_name)
        id_add_dup    <- id_add_name #(keep primary_foreign_id_add_name)
        add_id_col    <- NULL        #Don't add any column names
        remove_id_col <- NULL        #(don't remove any column names)
      }
    }
  }
  
  if(!is.null(id_name) & is.null(id_add_name) & is.null(col_change_id)){
    #If there are no other columns with the same name
    id_dup        <- id_name     #(keep primary_id_name)
    id_add_dup    <- id_add_name #(keep primary_id_add_name)
    add_id_col    <- NULL        #Don't add any column names
    remove_id_col <- NULL        #(don't remove any column names)
  }
  
  if(is.null(id_name) & is.null(id_add_name)){
    #If there are no other columns with the same name
    id_dup        <- id_name     #(keep primary_id_name)
    id_add_dup    <- id_add_name #(keep primary_id_add_name)
    add_id_col    <- NULL        #Don't add any column names
    remove_id_col <- NULL        #(don't remove any column names)
  }
  
  
  ########
  #Repeat for the primary key column
  #if the neither primary key column name is NULL
  if(!is.null(key_name) & !is.null(key_add_name)){
    #primary key columns have the same name, then one is x and one is y and the comparison column was created during this loop so we know it's x and y
    if(key_name == key_add_name){
      key_dup        <- paste0(key_name, ".x")
      key_add_dup    <- paste0(key_add_name, ".y")
      add_key_col    <- c(key_dup, key_add_dup)
      remove_key_col <- key_name
      
    }else{
      key_dup        <- key_name#(keep primary_id_name)
      key_add_dup    <- key_add_name   #(keep primary_id_add_name)
      add_key_col    <- NULL    #Don't add any column names
      remove_key_col <- NULL   #(don't remove any column names)
      
    }
  }
  
  #If the column name is used more than once and the loop has already passed the first one, then col_change_id will not be NULL
  #Use key_add_name because key_name is often NULL
  if(!is.null(col_change_key) & !is.null(key_add_name)){
    #If the column name has only been included once before
    if(col_change_key == 1){ #Then both the previously included primary ID and the joined primary ID are the same and were changed to .x and .y during this loop
      key_dup        <- paste0(key_add_name, ".x")
      key_add_dup    <- paste0(key_add_name, ".y")
      add_key_col    <- c(key_dup, key_add_dup)
      remove_key_col <- key_add_name
    }else{
      #If the number of columns with this name (col_change_key) is odd, then we need to add a letter to both the previously used primary key id and the primary id key for this loop
      if(col_change_key %% 2 != 0){
        #r will keep adding .x and .y after the duplicated columns id.x, id.y, id.x.x, id.y.y and so on
        #Need to figure out what letters to use
        let_add_ind    <- floor((col_change_key + 1)/2)  #Add 1 to get it to the dfi number to get the total number of columns that have the same id, including the sec_add. Divide by 2 to know how many times .x and .y should be added
        add_x      <- paste0(rep(".x", let_add_ind), collapse = "")
        add_y      <- paste0(rep(".y", let_add_ind), collapse = "")
        
        key_dup         <- paste0(key_add_name, add_x)
        key_add_dup     <- paste0(key_add_name, add_y)
        add_key_col     <- c(key_dup, key_add_dup)
        remove_key_col  <- key_add_name
      }else{
        #if the number of columns with this name (col_change_key) is even, then during this loop it keeps it doesn't get a letter added to it because the first two have been changed to columns primary key_id.x and primary key_id.y 
        key_dup        <- key_name     #(keep primary key_name)
        key_add_dup    <- key_add_name #(keep primary key_add_name)
        add_key_col    <- NULL        #Don't add any column names
        remove_key_col <- NULL        #(don't remove any column names)
      }
    }
  }
  
  if(is.null(key_name) & !is.null(key_add_name) & is.null(col_change_key)){
    #If there are no other columns with the same name
    key_dup        <- key_name     #(keep primary key_name)
    key_add_dup    <- key_add_name #(keep primary key_add_name)
    add_key_col    <- NULL        #Don't add any column names
    remove_key_col <- NULL        #(don't remove any column names)
  }
  if(is.null(key_name) & is.null(key_add_name)){
    #If there are no other columns with the same name
    key_dup        <- key_name     #(keep primary key_name)
    key_add_dup    <- key_add_name #(keep primary key_add_name)
    add_key_col    <- NULL        #Don't add any column names
    remove_key_col <- NULL        #(don't remove any column names)
  }
  

  ##########################
  #Do the same for the secondary foreign id column
  #if the neither secondary foreign id name is NULL and this is the first loop that is true so col_change_key is null
  if(!is.null(second_id_name) & !is.null(second_id_add_name) & is.null(col_change_sec)){
    #primary key columns have the same name, then one is x and one is y and the comparison column was created during this loop so we know it's x and y
    if(second_id_name == second_id_add_name){
      sec_dup        <- paste0(second_id_name, ".x")
      sec_add_dup    <- paste0(second_id_add_name, ".y")
      add_sec_col    <- c(sec_dup, sec_add_dup)
      remove_sec_col <- second_id_name
    }else{
      sec_dup        <- second_id_name#(keep primary_id_name)
      sec_add_dup    <- second_id_add_name   #(keep primary_id_add_name)
      add_sec_col    <- NULL    #Don't add any column names
      remove_sec_col <- NULL   #(don't remove any column names)
    }
  }
  
  #If the column name is used more than once and the loop has already passed the first one, then col_change_key will not be NULL
  #Use second_id_add_name because second_id_name will often be "join_SEC_id_key"
  if(!is.null(col_change_sec) & !is.null(second_id_add_name)){
    #If the column name has only been included once before
    if(col_change_sec == 1){ #Then both the previously included primary key ids and the joined primary key ID are the same and were changed to .x and .y during this loop
      sec_dup     <-  paste0(second_id_add_name, ".x")
      sec_add_dup <- paste0(second_id_add_name, ".y")
      remove_sec_col  <- second_id_add_name
      add_sec_col <- c(sec_dup, sec_add_dup)
    }else{
      #If the number of columns with this name (col_change_sec) is odd, then we need to add a letter to both the previously used secondary foreign id and the primary foreign id for this loop
      #r will keep adding .x and .y after the duplicated columns sec_id.x, sec_id.y, sec_id.x.x, sec_id.y.y and so on
      if(col_change_sec %% 2 != 0){
        #Need to figure out what letters to use
        let_add_ind <- floor((col_change_sec + 1)/2)  #Add 1 to get it to the dfi number to get the total number of columns that have the same id, including the sec_add. Divide by 2 to know how many times .x and .y should be added
        add_x      <- paste0(rep(".x", let_add_ind), collapse = "")
        add_y      <- paste0(rep(".y", let_add_ind), collapse = "")
        
        sec_dup_let    <- paste0(second_id_add_name, add_x) #New term because we need sec_dup to still be the initial secondary foreign ID      
        sec_dup        <- second_id_name
        sec_add_dup    <- paste0(second_id_add_name, add_y)
        add_sec_col    <- c(sec_dup_let, sec_add_dup)
        remove_sec_col <- second_id_add_name
      }else{
        #if the number of columns with this name (col_change_key) is odd, then during this loop it keeps it doesn't get a letter added to it because the first two have been changed to columns primary key_id.x and primary key_id.y 
        sec_dup        <- second_id_name     #(keep second_id_name)
        sec_add_dup    <- second_id_add_name #(keep second_id_add_name)
        add_sec_col    <- NULL        #Don't add any column names
        remove_sec_col <- NULL        #(don't remove any column names)
      }
    }
  }
  
  if(!is.null(second_id_name) & is.null(second_id_add_name) & is.null(col_change_sec)){
    #If there are no other columns with the same name
    sec_dup        <- second_id_name     #(keep second_id_name)
    sec_add_dup    <- second_id_add_name #(keep second_id_add_name)
    add_sec_col    <- NULL        #Don't add any column names
    remove_sec_col <- NULL        #(don't remove any column names)
  }
  
  
  
  if(is.null(second_id_name) & is.null(second_id_add_name)){
    #If there are no other columns with the same name
    sec_dup        <- second_id_name     #(keep second_id_name)
    sec_add_dup    <- second_id_add_name #(keep second_id_add_name)
    add_sec_col    <- NULL        #Don't add any column names
    remove_sec_col <- NULL        #(don't remove any column names)
  }
  
  ###########################
  #Put everything in a list for named output
  output_list <- list(remove_id_col = remove_id_col, id_dup = id_dup, id_add_dup = id_add_dup,
                      add_id_col = add_id_col, remove_key_col = remove_key_col,
                      key_dup = key_dup, key_add_dup = key_add_dup, add_key_col = add_key_col,
                      remove_sec_col = remove_sec_col, sec_dup = sec_dup,  
                      sec_add_dup = sec_add_dup, add_sec_col= add_sec_col, int_col_names = int_col_names)
  
  return(output_list)
}


##########################################################

#' Label the dataframe output of the combine_ids function so that each ID is correctly labeled and duplicates do not have the standard .x or .y added to them
#' When data sets are joined and they have same id column names in them but have different values, then dplyr automatically labels one as id.x and the other as id.y, 
#' if a third (or fifth or other odd number) is joined then it keeps it's original name until another column with the same name is joined. 
#' At that point the data frame will have the original id.x, id.y and id.x.x and id.y.y and on it goes. 
#' It follows a standard pattern and the id column can be modified to indicate the data set it comes from by modifying the names in the order in which the the data sets were joined in the combine_ids function
#'
#' @param df          A dataframe that is made within the combine_ids function 
#' @param vec_abbrev  The same vector that was passed through the combine_ids function (vec_df_abbrev).  A vector of abbreviations to indicate what dataset the ID column comes from. This is added to the end of the ID column after integration to ensure columns that have the same name (e.g., id and id) are linked to the data set by the name (e.g., id_lab and id_field). This must be in the same order the dataframes are joined
#' @param vec_id      A vector created at the top of the combine_ids function (id_vec) that contains all of the primary foreign ids in order
#' @param vec_key     A vector created at the top of the combine_ids function (key_vec) that contains all of the primary keys in order 
#' @param vec_sec     A vector created at the top of the combine_ids function (second_id_vec) that contains all of the secondary foreign ids in order
#' @param vec_id_dup  A vector created at the top of the for loop in the combine_ids function (id_duplicated) that indicates the index location  within the vec_id of all of the primary foreign ids that have duplicated names
#' @param vec_key_dup A vector created at the top of the for loop in the combine_ids function (key_duplicated) that indicates the index location  within the vec_key of all of the primary keys that have duplicated names
#' @param vec_sec_dup A vector created at the top of the for loop in the combine_ids function (sec_duplicated) that indicates the index location  within the vec_sec of all of the secondary foreign ids that have duplicated names
#' @param num_vec     A number that indicates how many vectors of ids that are being combined. It is automatically set to 3 assuming a primary foreign id, secondary foreign id and primary key, but if one is not used, then can change it to 2
#'
#' @returns final_df The same dataframe as df, but will all duplicated column names renamed to provide an intuitive understanding of the data contained in that column
#' @export
#'
#' @examples
lab_df <- function(df, vec_abbrev, vec_id, vec_key, vec_sec, vec_id_dup, vec_key_dup, vec_sec_dup, num_vec = 3){
  
  #colnames
  #Make sure the join cols are at the end
  df <- df%>%
    dplyr::relocate(join_IND_id_key, join_SEC_id_key, .after = last_col())
  
  #a vector of the col names (excluding the join columns)
  coln_df <- colnames(df)
  coln_df_less <- coln_df[coln_df!="join_IND_id_key"]
  coln_df_less <- coln_df_less[coln_df_less!="join_SEC_id_key"]
  
  
  #If there are duplicate id columns in the primary foreign id vector, then use the vec_replace function to get the r created column names (with .x or .y etc.) in the order where they belong in the original vector
  if(length(vec_id_dup) !=0){
    new_vec_id <- vec_replace(vec = vec_id, vec_dup = vec_id_dup)
  }else{
    new_vec_id <- vec_id
  }
  
  #If there are duplicate id columns in the secondary foreign id vector, then use the vec_replace function to get the r created column names (with .x or .y etc.) in the order where they belong in the original vector
  if(length(vec_sec_dup) !=0){
    new_vec_sec <- vec_replace(vec = vec_sec, vec_dup = vec_sec_dup)
  }else{
    new_vec_sec <- vec_sec
  }
  
  #If there are duplicate id columns in the primary key vector, then use the vec_replace function to get the r created column names (with .x or .y etc.) in the order where they belong in the original vector
  if(length(vec_key_dup) !=0){
    new_vec_key <- vec_replace(vec = vec_key, vec_dup = vec_key_dup)
  }else{
    new_vec_key <- vec_key
  }
  
  #Combine the new vector columns
  full_new_vec <- c(new_vec_id, new_vec_sec, new_vec_key)
  #Combine the original vector columns
  full_vec <- c(vec_id, vec_sec, vec_key)
  #Make a vector of the abbreviations based on the number of vectors being combined (max 3)
  full_type_vec <- rep(vec_abbrev, num_vec)
  
  #Make vector columns into a df
  vec_df <- data.frame(cbind(full_vec, full_new_vec, full_type_vec))
  
  #Make a new colum that replaces the .x and .ys with "" and then pastes the id to the vector abbreviation suffixes
  vec_df1 <- vec_df%>%
    dplyr::mutate(update_vec = str_replace_all(full_new_vec, ".x", ""),
                  update_vec = str_replace_all(update_vec,   ".y", ""),
                  update_vec = paste0(update_vec, full_type_vec))%>%
    dplyr::filter(!full_vec == "NA")
 
 #Reorder the rows of vec_df1 so they follow the order of the values in coln_df_less  
  vec_df2 <- vec_df1 %>% 
    slice(order(match(full_new_vec, coln_df_less)))
  
 #Pull out the new nameing column and add the join keys
  vec_nm <- c(vec_df2$update_vec, "join_IND_id_key", "join_SEC_id_key")
  
  #Name the dataframe with the new labels
  df2 <- df
  names(df2) <- vec_nm
  
  #Sort into the order with primary foreign ID first, secondary foreign ID second and then the key IDs
  final_sort <- c(vec_df1$update_vec, "join_IND_id_key", "join_SEC_id_key")
  
  final_df <- df2 %>% 
    select(all_of(final_sort))
  
  return(final_df)
  
}


##########################################################
#' Replace the names in the original vector with the names r creates when there are duplicates (e.g. id.x and id.y)
#' This function is used within the lab_df function.
#'
#' @param vec     A vector that contains all of the ids in order
#' @param vec_dup A vector that indicates the index location  within the vec_sec of all of ids that have duplicated names
#'
#' @returns vec_2 A vector that has replaced any duplicates in vec with their names that r created during integration (e.g. if there were two id columns, now one is id.x and the other is id.y)
#' @export
#'
#' @examples
vec_replace <- function(vec, vec_dup){
  
  #Set counters
  j <- 1
  p <- 1
  #rename vec
  vec_2 <- vec
  #For each duplicate id we need to add a .x to the odd ones and a .y to the even ones but if there are an odd number of columns with the same names, the last id will not be changes. E.g. if 5 ids were named the same, the first 4 will be changed, but the 5th won't be until a 6th is added to vec_dup during that loop
  if(length(vec_dup) %%2 !=0){ #If the length of the duplicate index vector is odd
    last_id <- length(vec_dup)
    vec_dup2 <- vec_dup[1:last_id-1] #Remove the last index in the vec_dup index because that one isn't changed
  }else{
    vec_dup2 <- vec_dup #if the vector is even, then all of the duplicates are renamed
  }
  
  #Use the modified length duplicate index
  for(id in 1:length(vec_dup2)){
    if(id %% 2 != 0){#If the id is in an odd position in the index, then we add .x
      ind <- vec_dup2[id]
      val_odd <- vec[ind]
      add_x     <- paste0(rep(".x", j), collapse = "") #rep by j because if there are, for example, 4 duplicate id column names, then we need id.x and id.x.x
      val_odd_x <- paste0(val_odd, add_x)
      
      vec_2[ind] <- val_odd_x #Replace the id with the id.x
      j <- j+1
    }else{
      if(id %% 2 == 0){#If the id is in an even position in the index, then we add .y
        ind            <- vec_dup2[id]
        val_even       <- vec[ind]
        add_y          <- paste0(rep(".y", p), collapse = "") #rep by p because if there are, for example, 4 duplicate id column names, then we need id.y and id.y.y
        val_even_y     <- paste0(val_even, add_y)
        vec_2[ind] <- val_even_y
        p <- p +1
      }
    }
  }
  
  if(length(vec_dup) %%2 !=0){ #if the duplicate index was even, then add the last column with the same unchanged (eg id remains id)
    ind            <- vec_dup[last_id]
    vec_2[ind] <- vec[ind]
    
  }
  
  #Return the updated vector of ids with the appropriate .x and .ys added
  return(vec_2)
}

##########################################################

#' Prepare data frames with linked secondary foreign id, but have a different type of primary foreign id
#' To use this tool most efficiently, all data sets that have the same type of secondary foreign id should be compared across the board so all can be corrected at the same time.
#' For instance, if the first primary foreign id being compared has a participant_id (primary foreign id) with a site_id (secondary foreign id), then all data sets with that same type of primary foreign id and secondary foreign id should be included.
#' Some of the data sets that have a site_id have a different type of primary foreign id (e.g. animal_id) that was sampled at the same site_id (secondary foreign id). To integrate these data with the data using the participant_id, we need to ensure there is only one row per given secondary foreign id, even though multiple animals may have been sampled at that site_id.
#' This function is only used to prepare data sets for the id comparison tool and likely has no other uses.
#'
#' @param df_list         List of data frames that have the same type of secondary foreign id but different primary foreign id
#' @param df_sec_id_vec   Vector of the column names that contain the secondary foreign id that will be integrated.
#' @param df_sec_key_vec  Vector of the column names that contain the primary key for each row in the data frame.
#'
#' @returns df_small_list A List of the same data frames as df_list, but each data frame only has one row per secondary foreign id
#' @export
#'
#' @examples
shrink_dfs_with_dif_pfid <- function(df_list , df_sec_id_vec, df_sec_key_vec ){
  #Get the number of data frames in the list
  num_dfs <- length(df_list)

  #Make a blank list to add modified data frames to
  df_small_list <- list()
  
  
  for(j in 1:num_dfs){
    #Pull out the relevant data frame
    df_big <- df_list[[j]]
    
    #Get the column names of the 
    var1 <- df_sec_id_vec[j]  #Secondary foreign id
    var2 <- df_sec_key_vec[j] #Primary key
    
    df_small <- df_big %>%
      dplyr::select(dplyr::all_of(c(var1, var2))) %>%         #Select only the secondary foreign id column and primary key column
      dplyr::group_by(dplyr::across(dplyr::all_of(var1))) %>% #Group by the secondary foreign ids
      dplyr::summarise(!!var2 := paste(.data[[var2]], collapse = ", "), .groups = "drop" # paste all of the primary keys from this data frame that is associated with that secondary foreign id and separate by a column
      )
  
    #Add the new data frame to the list
    df_small_list <- c(df_small_list, list(df_small))
    }
  
    return(df_small_list)
  
}

##########################################################

#' Update the comparison id tool to keep notes on id mismatches that have not yet been resolved. 
#' If a validator confirms that a certain data set is missing (e.g. a participant survey wasn't given and that's why it's missing the primary and secondary foreign ids) it will be added to the confirmed_missing tab in the excel tool
#' If a validator has corrected an id (by correcting the validation log for the data set in question), these will no longer be retained if that correction resolves all the mismatches across all of the data sets compared.
#' Ideally, eventually sheet 1 (id_issues) will no longer have any rows in it.
#'
#' @param existing_id_tool If an id tool has previously been created, this is a dataframe of sheet 1 of the Excel file (id_issues), we want to keep any notes there for ongoing issues. If this is the first time, put NULL
#' @param confirm_id_tool  If an id tool has previously been created, this is a dataframe of sheet 2 of the Excel file (confirmed_missing), we want to keep all notes there for data confirmed to be missing. If this is the first time, put NULL
#' @param new_id_tool      This is the data frame of the id tool that was created from the current run of these targets
#' @param sort_order       A vector that contains the column names the user would like to sort by once the tool has been finished
#' @param col_order        A vector that contains the desired order for al of the columns in the data frame, may also call colnames(x), where x is the target that represents the new_id_tool defined above
#'
#' @returns id_tool_list   A list of sheet 1 and sheet 2 of the updated id tool
#' @export
#'
#' @examples
make_id_tool_list <- function(existing_id_tool, confirm_id_tool, new_id_tool, sort_order, col_order){
  
  #Ensure integers are numeric so there's no issue if binding to the confirm_id_tool
  newtool_num <- new_id_tool%>%
    type.convert(as.is = TRUE) %>% 
    mutate(across(where(is.integer), as.numeric))
  
  #update sheet 2 (confirmed_missing)
  #If there is an existing id_tool, updated the confirmed_missing sheet
  if(!is.null(existing_id_tool)){ #relocate the joining keys as the last columns
    existing_id_tool <- existing_id_tool%>%
      dplyr::relocate(join_IND_id_key,  .after = dplyr::last_col())%>%
      dplyr::relocate(join_SEC_id_key, .after = dplyr::last_col())
    
    #update types as needed
    existing_id_tool[existing_id_tool == "NA"] <- NA
    confirm_id_tool [confirm_id_tool == "NA"]  <- NA
    
    #Ensure integers are numeric so there's no issue when binding to the confirm_id_tool
    existing_tool_num <- existing_id_tool%>%
      type.convert(as.is = TRUE) %>% 
      mutate(across(where(is.integer), as.numeric))
    
    confirm_tool_num <- confirm_id_tool%>%
      type.convert(as.is = TRUE) %>% 
      mutate(across(where(is.integer), as.numeric))
    
    #Pull out the items that have been validated within the existing tool - to be added to the confirmed missing on Sheet2
    updated_ex_confirmed <- existing_tool_num%>%
      dplyr::filter(confirmed_missing == "T" | confirmed_missing == "TRUE")
    
    #Combine the newly confirmed (from listed on Sheet1 of the existing_id_tool) with existing confirmed missing tool
    #This will be the data put on Sheet2 (confirmed_missing)
    if(!is.null(confirm_id_tool)){ #If there is already a confirmed_missing sheet rbind it with the confirmed rows that were on page 1 of the existing_id_tool
      all_confirmed <- rbind(confirm_tool_num, updated_ex_confirmed)
    }else{
      all_confirmed <- updated_ex_confirmed
    }
    
    #Sheet2 is the new confirmed_missing sheet that will be output from this function within the id_tool_list 
    sheet2 <- all_confirmed%>%
      dplyr::distinct()%>%
      dplyr::arrange( pick(all_of(sort_order)))
    
  }
  #################################  
  #Update sheet 1 (id_issues)
  
  #If there is already an existing_id_tool
  if(!is.null(existing_id_tool)){
  #1. Remove the items on the confirmed_missing sheet
    
  #To compare to the new id tool we need to remove the comments, no_change and confirmed_missing from the existing_id_tool entries that are on the confirmed_missing sheet. Note this is just to remove these rows from the new_id_tool and the original comments will be kept in sheet2.
  all_confirmed_check <- all_confirmed%>%
    dplyr::mutate(comments = NA,
                  no_change = NA,
                  confirmed_missing = NA)%>%
    dplyr::arrange(pick(all_of(sort_order)))
  
  #Create a code to use as an index in new_id_tool to identify the row numbers in new_id_tool of the rows that are already in the confirmed_missing sheet and should be removed from the new_id_tool
  exclude_confirm_miss <- newtool_num%>%
    dplyr::mutate(df_code = seq(1, nrow(newtool_num), 1))%>%
    dplyr::inner_join(all_confirmed_check)#, by = c("sample_id_lab", "human_id_q", "HumanID_con", 
                                          #        "HHID_q", "HHID_con", "HHID_farmq", "HHID_gps", "HHID_cattle", "farm_id_ticks",
                                          #        "sm3_hhid_mammals"))
  
  #Make an index based on the df_code
  exclude_confirm_miss_ind <- exclude_confirm_miss$df_code
  
  #Remove the rows that are already in the confirmed_missing sheet and keep only the new rows
  new_id_only_new <- newtool_num[-exclude_confirm_miss_ind,]
  
  #Remove the comments, no_change and confirmed_missing columns from the new tool - this is now ready to rbind to the existing tool
  new_id_tool_no_coms <- new_id_only_new%>%
    dplyr::select(-comments, -no_change, -confirmed_missing)
  
  #Remove the rows from the existing_id_tool that were moved to the confirmed_missing sheet.
  updated_ex_NOTconfirmed <- existing_tool_num%>%
    dplyr::mutate(confirmed_missing = replace(confirmed_missing, is.na(confirmed_missing), "NA"))%>%
    dplyr::filter(confirmed_missing != "T",
                  confirmed_missing != "TRUE")
  
 #2. Combine the remaining new_id_tool rows with the remaining existing_id_tool rows 
  
  #Keep the old rows that are still in the new_id_tool (if it's not in the new id tool, then it's been fixed in the respective validation log for that data set and doesn't need to be included here any more)
  updated_id_tool <- updated_ex_NOTconfirmed%>%
    dplyr::inner_join(new_id_tool_no_coms)%>%
    dplyr::select(all_of(col_order))%>%
    dplyr::arrange(pick(all_of(sort_order)))
  
  #Now remove the rows staying in the updated_id_tool and just get a df of completely new rules
  #Remove data from the existing id tool to allow anti_join with new_id_tool_no_coms
  existing_id_num_antij <- updated_id_tool%>%
    dplyr::mutate(comments = NA,
                  no_change = NA,
                  confirmed_missing = NA)
  
  #Anti_join to get only the truly new rows
  new_rows_id_tool <- new_id_tool_no_coms%>%
    dplyr::anti_join(existing_id_num_antij)%>%
    dplyr::distinct()%>%
    #Add columns back in 
    dplyr::mutate(comments = "",
                  no_change = NA,
                  confirmed_missing = NA)%>%
    dplyr::select(all_of(col_order))%>%
    dplyr::arrange(pick(all_of(sort_order)))
  
  #Combine the two dataframes to make a new sheet 1, cols may be in a different order so use full join
  final_new_id_tool <- rbind(updated_id_tool, new_rows_id_tool )
  
  }else{
    #If there was no existing_id_tool
    final_new_id_tool <- newtool_num%>%
      dplyr::select(all_of(col_order))%>%
      #Add columns back in 
      dplyr::mutate(comments = "",
                    no_change = NA,
                    confirmed_missing = NA)%>%
      dplyr::arrange(pick(all_of(sort_order)))
      
  }
  
  
  #Add rowid and log_response_id to front so we can use the ohcleandat::get_dropbox_val_logs to pull it down. These aren't used for anything else
  final_new_id_tool <- final_new_id_tool%>%
    dplyr::mutate(rowid = 1,
                  log_response_id = 2)%>%
    dplyr::select(rowid, log_response_id, everything())%>%
    dplyr::arrange(pick(all_of(sort_order)))
  
  
  #Return list of sheet 1 and sheet 2
  if(!is.null(existing_id_tool)){
  id_tool_list <- c(list(final_new_id_tool), list(sheet2))
  
  }else{
    id_tool_list <- list(final_new_id_tool)
    
  }
  
  return(id_tool_list)
  
}

##########################################################

#' Make comparison tool in excel format with colors to indicate issues
#'
#' @param xlsx_list     A list of two dataframes, one for sheet1, id_issues, and, if present, one for sheet2, confirmed_missing
#' @param vec_check     A vector of prefixes that were added to the check columns
#' @param definitions   A vector of definitions for the sheet legend. Defines the issue found as a problem (1) in each of the colunms identfied by a prefix from the vec_check
#' @param col_order     A vector of the column names that are in the order we want the returned xlsx file to have
#' @param filename      A string that contains the output path whether the xlsx file should be written
#' @param vec_color_all A vector of colors that r can recognize. This is set to NULL as default and only needed if more than 20 check columns are used.
#'
#' @returns wb         It writes the wb as an xlsx file to the filename location
#' @export
#'
#' @examples
make_id_tool_xlsx <- function(xlsx_list, vec_check, definitions, col_order, filename, vec_color_all = NULL){
  
  #Get the df we want in Sheet1 of the excel file
  df_1 <- xlsx_list[[1]]
  
  #Put the columns in order
  df_1 <- df_1%>%
    dplyr::select(all_of(col_order))
  
  #create a workbook and write df_1 as the sheet "id_issues"
  wb <- openxlsx::createWorkbook()
  openxlsx::addWorksheet(wb, "id_issues")
  openxlsx::writeData(wb, "id_issues", df_1, rowNames = FALSE)
  
  #Create row styles 
  #Vector of the column names of the check columns
  check_cols <- colnames(select(df_1, all_of(contains(vec_check))))
  ind_check <- length(check_cols)
  
  #Create a vector of colors
  if(is.null(vec_color_all)){ #If no vec_color_all is provided
    if(ind_check <21){ #And 20 or fewer columns are being checked
      vec_color_all <- c("#bbd8ea", "#85b3a4", "#ffe4e1", "#fec56c", "#efefef", "#d7c6cf", 
                         "#fdf5c9", "#e1f7d5", "#CDC0B0", "#66CDAA", "#EE6A50", "lightpink3",
                         "#1C86EE", "#7A67EE", "#FFE1FF", "#CD919E", "#BF3EFF", "#8B6508",
                         "#7AC5CD", "#A2CD5A")
      
      #Limit the vec_color by the total number of rows being checked
      vec_color <- vec_color_all[1:ind_check]
    }else{
      stop("Please supply a vec_color_all (vector of colors) as the number of checks in check_cols is greater than the number of colors used by ohcleandat (12)")
    }
  }else{
    #Check that the number of colors listed in vec_color_all is greater or equal to the number of columns being checked
    if(ind_check >= length(vec_color_all)){
      stop("Please supply additional colors to vec_color_all (vector of colors) as the number of checks in check_cols is greater than the number of colors in vec_color_all")
    }else{
      #Limit the vec_color by the total number of rows being checked
      vec_color <- vec_color_all[1:ind_check]
    }
  }
  
  
  #Create a list of styles and a list of rows that should be styled with that style
  styles <- lapply(vec_color, function(col) createStyle(fgFill = col))
  names(styles) <- paste0("style_", seq_along(vec_color))
  
  rows <- lapply(check_cols, function(check) which(df_1[check] == 1))
  names(rows) <- paste0("check_", seq_along(check_cols))
  
  
  #Apply the colors with apply styles function to sheet 1
  for(i in 1:ind_check){
    style_ind   <- styles[[i]]
    row_ind <- rows[[i]]
    
    apply_styles(wb_name = wb, style = style_ind, rows = row_ind, sheet_name = "id_issues", dat = df_1)
  }
#############
  #Confirmed missing sheet
  
  #Add confirmed_missing tab
  openxlsx::addWorksheet(wb, "confirmed_missing")
  
  #If a Sheet2 (xlsx_list[[2]]) list is present add that as the the second sheet
  if(length(xlsx_list) >1){
    openxlsx::writeData(wb, "confirmed_missing", xlsx_list[[2]], rowNames = FALSE)
  }else{
    #There are no rows that have been confirmed missing yet
    #Create an empty data frame with the same names as sheet 1 and write as sheet 2
    df_missing <- data.frame(matrix(ncol = length(col_order), nrow = 0))
    colnames(df_missing) <- col_order
    openxlsx::writeData(wb, "confirmed_missing", df_missing, rowNames = FALSE)
  }

################
  #Legend sheet
  #Make df for legend to add as the 3rd sheet
  #Make a column of NAs that will be colored
  Color <- rep(NA, ind_check)
  
  #Combine the colors and the definitions to make the legend
  legend_df <- as.data.frame(cbind(Color, definitions))
  #Add legend  
  openxlsx::addWorksheet(wb, "legend")
  
  openxlsx::writeData(wb, "legend", legend_df)
  
  #add styles to legend sheet
  
  #Apply the colors to legend with function defined below
  for(i in 1:ind_check){
    style_ind <- styles[[i]]
    row_ind   <- i+1
    
    openxlsx::addStyle(wb, sheet = "legend", style = style_ind, rows = row_ind, cols = 1, gridExpand = TRUE)
    
  }
  
  #Save the Excel file and overwrite the current one
  openxlsx::saveWorkbook(wb, filename, overwrite = TRUE)
  
}

##########################################################

#' A function to apply an openxls::addStyle to an index of rows. If there are multiple styles, this is meant to be used inside of a for loop
#'
#' @param wb_name     A string with the name of openxlsx Workbook
#' @param style       A string with a style that is an openxlsx::createStyle object
#' @param rows        A vector of numbers that is an index of the rows this style should be applied to in the workbook
#' @param sheet_name  A string with the name of the sheet that is being styled
#' @param dat         A data frame with the data on the sheet
#'
#' @returns          The openxlsx workbook (wb_name) now has the styles applied to it
#' @export
#'
#' @examples
apply_styles <- function(wb_name, style, rows, sheet_name, dat) {
  if (length(rows) > 0) {
    for (row in rows) {
      openxlsx::addStyle(wb_name, sheet = sheet_name, style = style, rows = row + 1, cols = 1:ncol(dat), gridExpand = TRUE, stack = TRUE)
    }
  }
}



##########################################################
#' A one-by-one comparison of whether an id is missing or not meant to be present based on a column that is present in a different data frame 
#' This function creates columns to indicate an id is missing (with the prefix "miss_") or has an extra response (with the prefix "extra"). 
#' It will add three columns per check, the column to check against (which should be a 1 if it is meant to be present and a 0 if it is not), the "miss_" column and the "extra_" column. 
#' A 1 in the "miss_" or "extra_" columns means this id needs to be checked to see if it is approriate for it to be missing or extra, a 0 means it matches the column against which it was checked.
#' For example, if a site_id is present from a data set that indicates animals were sampled and there is another data set where notes were kept as to whether animal sampling was completed, the function will use the column from the second data set that stated if animals were sampled (give as 1 or 0) to check if they should have a site_id from the animal sampling data.
#'
#' @param df_tool               # A data frame that consists of the new id tool that has been created and is ready for a one-by-one comparison
#' @param list_dfs_to_check_ag  # A list of data frames that have a column that can be check against. Note this column must be preprocessed to contain only 0 and 1. If for example, the site inventory listed 4 animals were sampled, that should have already been converted to a 1 for animals having been sampled before being put into this function
#' @param id_tool_cols_vec      # A vector of column names from the df_tool that will be checked, should be one per df contained in list_dfs_to_check_ag
#' @param id_tool_join_vec      # A vector of column names from the df_tool that have the id name to be joined to the df contained in list_dfs_to_check_ag
#' @param df_comp_cols_vec      # A vector of column names from the df contained in list_dfs_to_check_ag that have the columns to compare to the presenece of an id in the to the df_tool
#' @param id_df_join_vec        # A vector of column names from the dfs contained in list_dfs_to_check_ag that have the id name to be joined to the df_tool
#'
#' @returns
#' @export
#'
#' @examples
custom_id_checks <- function(df_tool, list_dfs_to_check_ag, id_tool_cols_vec, id_tool_join_vec, df_comp_cols_vec, id_df_join_vec ){
  
  #join comparison columns
  for(n in 1:length(list_dfs_to_check_ag)){

    #Get df and column names
    comparison_df        <- list_dfs_to_check_ag[[n]]  #comparison data frame
    id_tool_join_col     <- id_tool_join_vec[n]        # id column name from the id tool
    id_df_join_col       <- id_df_join_vec[n]          # id column name from the comparison data frame
    df_comp_col_for_join <- df_comp_cols_vec[n]        # comparison column name from the comparison data frame
    
    #Select the columns of interest from comparison data frame
    comparison_df_dist <- comparison_df%>%
      dplyr::select(all_of(c(id_df_join_col, df_comp_col_for_join)))%>%
      dplyr::distinct()
    
    #join to the id tool
    if(n == 1){
      dat <- dplyr::left_join(df_tool, comparison_df_dist, by = stats::setNames(id_df_join_col, id_tool_join_col))
    }else{
      dat <- dplyr::left_join(dat,     comparison_df_dist, by = stats::setNames(id_df_join_col, id_tool_join_col))
    }
  }
  
  
  dat2 <- dat
  #Mutate according to whether the id tool column has an id when the comparison column indicates it should
  for(i in 1:length(list_dfs_to_check_ag)){
    #Get column names
    id_tool_col   <- id_tool_cols_vec[i]
    df_comp_col    <- df_comp_cols_vec[i]
    
    #Name the missing and extra columns
    miss_col  <- paste0("miss_",  id_tool_col, df_comp_col)
    extra_col <- paste0("extra_", id_tool_col, df_comp_col)
    
    
    dat2 <- dat2%>%
      mutate(!!miss_col := dplyr::case_when(is.na(.data[[id_tool_col]]) & .data[[df_comp_col]] %in% 1 ~ 1, #use %in% so it can handle NAs
                                            .data[[id_tool_col]] %in% 0 & .data[[df_comp_col]] %in% 1 ~ 1,
                                            .default = 0),
             !!extra_col := dplyr::case_when(!is.na(.data[[id_tool_col]]) & is.na(.data[[df_comp_col]]) ~ 1,
                                             .data[[id_tool_col]] %in% 1 & .data[[df_comp_col]] %in% 0 ~ 1,
                                             .default = 0
             )
      )
  }
  
  #Rearrange the columns
  dat3 <- dat2%>%
    relocate(all_of(df_comp_cols_vec), .after = last_col())%>%
    relocate(join_IND_id_key, join_SEC_id_key, .after = last_col() )
  
  return(dat3)
  
}
