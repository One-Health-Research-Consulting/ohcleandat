#'#####################
#'## Generate data frames to test the id_comparison_tool
#'#####################
#' Definitions:
#' primary key - is an id for that row that is unique to that dataframe and not compareable across dataframes
#' primary foreign id - is the most specific foreign id found in the data sets that will be integrated. This will often be an individual id (e.g., sample id or participant id) All data sets that have this foreign id should be included in the comparison tool to ensure the IDs are cleaned the same way and at the same time.
#' secondary foreign id - if there is any clustering (e.g., at a site) this is the foreign id that is used across data sets to refer to this cluster level. There may not be a second id, then this would be given as NULL. This will often be an site id. All data sets that have this foreign id should be included in the comparison tool to ensure the IDs are cleaned the same way and at the same time.



# Testing goal (12 data frames):
#'  - 2 data frames with only primary foreign id (in this example human_ids) (data sets 1 & 2 below)
#'  - 2 data frames that have both a primary and foreign id that join to the human_id files (data sets 3 & 4 below)
#'  - 1 data frame  with only a primary foreign id that doesn't match the first two (e.g., animal_id) (data set 5)
#'  - 1 data frame  that have both a primary and foreign id that joins to the animal_id files (data set 6)
#'  - 4 data frames that have only secondary foreign ids (in this example site_ids) (data sets 7-10)
#'  *Note some data frames will not have the same column names for equivalent primary or foreign IDs


set.seed(42)  # remove for different results each run

#We will have 10 ids in each human primary foreign id df, 20 in the animal primary foreign id and 15 in each secondary foreign id df, and add another 10 extra unique ids
n_dfs <- 10
n_hum <- 10
n_anim <- 20
n_site <- 15
n_extra <- 10
n_keys <- n_dfs * sum(n_hum, n_anim, n_site, n_extra)

chars <- c(LETTERS, 0:9)

# 8-character alphanumeric keys, regenerated until all are unique
keys <- character(0)
while (length(keys) < n_keys) {
  keys <- unique(c(keys, paste(sample(chars, 8, replace = TRUE), collapse = "")))
}

#Make list of site IDs
all_sites <- with(expand.grid(a = 0:1, b = 1:9, c = 1:9),
                  paste0("SST_", a, b, c))
site_pool <- sample(all_sites, n_site)

# Draw sites from the pool in random order, each with 1-3 humans,
# until all n humans are assigned (the last site is trimmed to fit)
site_order <- sample(site_pool)
site_vec <- character(0)
i <- 0
#Sites where people were sampled
while (length(site_vec) < n_hum) { #The number of sites selected is less than the number of households available
  i <- i + 1
  r <- min(sample(1:3, 1), n_hum - length(site_vec))
  site_vec <- c(site_vec, rep(site_order[i], r))
}

#Sites where rodents were sampled
site_vec_anim <- character(0)
j <- 0
#Sites where people were sampled
while (length(site_vec_anim) < n_anim) { #The number of sites selected is less than the number of households available
  j <- j + 1
  r <- min(sample(1:2, 1), n_anim - length(site_vec_anim))
  site_vec_anim <- c(site_vec_anim, rep(site_order[j], r))
}

################## Make data frames
#####
#Only a primary foreign ID
# Data frame 1
# Example - Human ELISA results

df1_h_elisa <- data.frame(
  human_id = sprintf("H15-%03d", 1:n_hum),
  igm_elisa_result = sample(c("Pos", "Neg"), n_hum, replace = TRUE, prob = c(0.4, 0.6)),
  unique_key = keys[1:n_hum]
)

# Data frame 2
# Example - Human PCR results
ind_start2 <- n_hum+1
ind_end2    <- n_hum+n_hum
pcr_pos_ind <- which(df1_h_elisa$igm_elisa_result == "Pos")

df2_h_pcr <- data.frame(
  sample_id = sprintf("H15-%03d", 1:n_hum),
  unique_key = keys[ind_start2:ind_end2]
)

#PCR test is only run if ELISA is positive
df2_h_pcr$pcr_result <- "Neg"
df2_h_pcr$pcr_result[pcr_pos_ind] <- sample(c("Pos", "Neg"), length(pcr_pos_ind), replace = TRUE, prob = c(0.5, 0.5))

#####
#Primary and secondary foreign IDs
# Data frame 3
#Human questionnaire
ind_start3 <- n_hum+n_hum+1
ind_end3    <- n_hum+n_hum +n_hum


df3_h_q <- data.frame(
  participant_id = sprintf("H15-%03d", 1:n_hum),
  unique_key = keys[ind_start3:ind_end3],
  site_id = site_vec,
  gender = sample(c("M", "F"), n_hum, replace = TRUE, prob = c(0.5, 0.5)),
  age = sample(18:65, n_hum, replace = TRUE),
  ed = sample(c("primary", "secondary", "certificate", "university"), n_hum, replace = TRUE)

)


# Data frame 4 - essentially the same as df3, will introduce mistakes later
#Human consent log sheet
ind_start4 <- n_hum + n_hum + n_hum + 1
ind_end4   <- n_hum + n_hum + n_hum + n_hum


df4_h_con <- data.frame(
  participant_id = sprintf("H15-%03d", 1:n_hum),
  unique_key = keys[ind_start4:ind_end4],
  site_id = site_vec,
  own_anim = sample(c("Yes", "No"), n_hum, replace = TRUE, prob = c(0.6, 0.4))

)

######
# Primary and secondary foreign IDs, but primary ID set is a different type than in data frames 1-4
# Data frame 5
#Rodent sampling data
ind_start5 <- n_hum + n_hum + n_hum + n_hum + 1
ind_end5   <- n_hum + n_hum + n_hum + n_hum + n_anim

df5_anim <- data.frame(
  animal_id = sprintf("Rod15-%03d", 1:n_anim),
  unique_key = keys[ind_start5:ind_end5],
  site_id = site_vec_anim,
  sex = sample(c("M", "F"), n_anim, replace = TRUE, prob = c(0.5, 0.5)),
  weight = sample(10:1000, n_anim, replace = TRUE),
  blood_sample_collected = sample(c("Yes", "No"), n_anim, replace = TRUE, prob = c(0.90, 0.10))
)

#Check for consistency in site_ids
site_hum1  <- df3_h_q$site_id
site_hum2  <- df4_h_con$site_id
site_anim5 <- df5_anim$site_id

##Checks
if(length(site_hum1) == length(which(site_hum1 %in% site_anim5))){
}else{
  stop("site_id was present in df1, but not in df5")
}

if(length(site_hum2) == length(which(site_hum1 %in% site_anim5))){
}else{
  stop("site_id was present in df2, but not in df5")
}

########
#Data frame  that have both a primary and secondary foreign id that joins to the animal_id files
#Data frame 6
#Rodent trap data
n_site_assigned <- length(unique(site_vec_anim))
ind_start6 <- n_hum + n_hum + n_hum + n_hum + n_anim + 1
ind_end6   <- n_hum + n_hum + n_hum + n_hum + n_anim + n_site_assigned

df6_anim <- data.frame(
  unique_key = keys[ind_start6:ind_end6],
  site_id = sort(unique(site_vec_anim)),
  n_traps = 100,
  n_disturbed = sample(1:100, n_site_assigned, replace = TRUE),
  n_nights_trapped = sample(1:3, n_site_assigned, replace = TRUE)
)

site_anim6 <- df6_anim$site_id
if(length(site_anim6) == length(which(site_anim6 %in% site_anim5))){
}else{
  stop("site_id was present in df5, but not in df6")
}

########
#Data frame that have both a secondary foreign id only
#Data frame 7
#Climate data
#
ind_start7 <- n_hum + n_hum + n_hum + n_hum + n_anim + n_anim + 1
ind_end7   <- n_hum + n_hum + n_hum + n_hum + n_anim + n_anim + n_site_assigned
weights_precip <- 1/(1:100)

df7_clim <- data.frame(
  unique_key = keys[ind_start7:ind_end7],
  site_id = sort(unique(site_vec_anim)),
  precipitation = sample(1:100, n_site_assigned, replace = TRUE, prob = weights_precip),
  TempC = sample(-4:40, n_site_assigned, replace = TRUE)
)

########
#Data frame that have both a secondary foreign id only
#Data frame 8
#Soil data
#
ind_start8 <- n_hum + n_hum + n_hum + n_hum + n_anim + n_anim + n_site_assigned + 1
ind_end8   <- n_hum + n_hum + n_hum + n_hum + n_anim + n_anim + n_site_assigned + n_site_assigned


df8_soil <- data.frame(
  unique_key = keys[ind_start8:ind_end8],
  site_id = sort(unique(site_vec_anim)),
  Texture = sample(c( "Coarse / Sandy", "Moderately Coarse / Loamy", "Medium / Silty",
                      "Moderately Fine", "Clay Loam"), n_site_assigned, replace = TRUE),
  PH = sample(1:9, n_site_assigned, replace = TRUE)
)

########
#Data frame that have both a secondary foreign id only
#Data frame 9
# Vector sampling
#
ind_start9 <- n_hum + n_hum + n_hum + n_hum + n_anim + n_anim + n_site_assigned + n_site_assigned + 1
ind_end9   <- n_hum + n_hum + n_hum + n_hum + n_anim + n_anim + n_site_assigned + n_site_assigned + n_site_assigned
weights_vect <- 1/(1:11)

df9_vectors <- data.frame(
  unique_key = keys[ind_start9:ind_end9],
  site_id = sort(unique(site_vec_anim)),
  n_vectors = sample(0:10, n_site_assigned, replace = TRUE, prob = weights_vect),
  PH = sample(1:9, n_site_assigned, replace = TRUE)
)

########
#Data frame that have both a secondary foreign id only
#Data frame 10
#household economic survey
#
ind_start10 <- n_hum + n_hum + n_hum + n_hum + n_anim + n_anim + n_site_assigned + n_site_assigned + n_site_assigned + 1
ind_end10   <- n_hum + n_hum + n_hum + n_hum + n_anim + n_anim + n_site_assigned + n_site_assigned + n_site_assigned + n_site_assigned


df10_econ <- data.frame(
  unique_key = keys[ind_start10:ind_end10],
  site_id = sort(unique(site_vec_anim)),
  monthly_wage = sample(2000:8000, n_site_assigned, replace = TRUE),
  do_you_own = sample(c("washing machine", "dishwasher", "tv", "radio", "computer"), n_site_assigned, replace = TRUE)
)


#Check join status no mulitple to multiple
int_hum <- dplyr::full_join(df1_h_elisa, df2_h_pcr, by = c("human_id" = "sample_id"))

int_site10 <- dplyr::full_join(df10_econ,  df9_vectors, by = c("site_id"))
int_site8  <- dplyr::full_join(int_site10, df8_soil,    by = c("site_id"))
int_site7  <- dplyr::full_join(int_site8,  df7_clim,    by = c("site_id"))
int_site6  <- dplyr::full_join(int_site7,  df6_anim,    by = c("site_id"))

int_hum_site  <- dplyr::full_join(df3_h_q,  df4_h_con, by = c("participant_id", "site_id"))
int_hum_site2 <- dplyr::full_join(int_hum,  int_hum_site, by = c("human_id" = "participant_id"))

#Now there will be multiple x to y
int_all1 <- dplyr::full_join(int_hum_site2,  int_site6, by = c("site_id"))# Humans are at 4 households so should be 10 rows + (13 rows - 4rows) = 19 rows
int_all2 <- dplyr::full_join(int_all1,  df5_anim, by = c("site_id"))#






