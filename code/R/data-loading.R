# Data loading and cleaning for all 4 datasets
# Produces: P1, P2, Study1, Study2, plus core analysis data frames

# --- Source labels (18 sources) ---
SOURCES <- c(
  "Social Media", "Legacy Media", "Family", "Friends",
  "Colleagues and Coworkers", "Praying or Meditation",
  "Religious Texts", "Religious Leaders", "Influencers",
  "Public Figures", "Internet Search", "Community Leaders",
  "Educators", "Books", "Historical Figures", "Online Forums",
  "Chatbots/AI Assistants", "Yourself"
)

# Sources excluded from composite disposition scores.
# "Chatbots/AI Assistants" is excluded because it is the outcome variable;
# "Yourself" is excluded because internal deliberation is not external guidance;
# the three religious sources are excluded to avoid criterion contamination with the religiosity predictor.
RELIGIOUS_SOURCES <- c("Praying or Meditation", "Religious Texts", "Religious Leaders")
EXCLUDED_SOURCES  <- c("Chatbots/AI Assistants", "Yourself", RELIGIOUS_SOURCES)

# --- Race / Faith label maps ---
RACE_MAP <- c(
  "Black or African American", "East Asian", "Hispanic or Latina/o/x/e",
  "Indigenous American, American Indian, or Alaska Native",
  "Middle Eastern or North African", "Native Hawaiian or other Pacific Islander",
  "South Asian", "Southeast Asian", "White", "Other", "Prefer not to disclose"
)

FAITH_MAP <- c(
  "Agnostic", "Atheist", "Buddhist", "Christian", "Hindu",
  "Jewish", "Muslim", "Sikh", "Other"
)

# --- Helper: recode gender ---
recode_demographics <- function(df) {
  df %>%
    mutate(
      across(any_of("Gender"), ~ case_when(
        . == 1 ~ "Man",
        . == 2 ~ "Woman",
        . %in% c(3, 4) ~ "Other",
        . == 5 ~ "Prefer not to disclose",
        TRUE ~ as.character(.)
      ))
    )
}

# --- Helper: extract survey date range string ---
get_date_range <- function(dataset) {
  date_col <- as.Date(dataset[[1]])  # truncate timestamps → calendar dates
  d_min <- min(date_col, na.rm = TRUE)
  d_max <- max(date_col, na.rm = TRUE)
  if (d_min == d_max) return(format(d_min, "%B %d, %Y"))
  # Same month & year → "September 19–20, 2025"
  if (format(d_min, "%B %Y") == format(d_max, "%B %Y")) {
    return(paste0(format(d_min, "%B %d"), "\u2013", format(d_max, "%d, %Y")))
  }
  # Same year → "March 27–September 20, 2025"
  if (format(d_min, "%Y") == format(d_max, "%Y")) {
    return(paste0(format(d_min, "%B %d"), "\u2013", format(d_max, "%B %d, %Y")))
  }
  # Different years → "December 30, 2024–January 2, 2025"
  paste0(format(d_min, "%B %d, %Y"), "\u2013", format(d_max, "%B %d, %Y"))
}

# --- Helper: sample description reported in the Participants subsection ---
describe_sample <- function(df) {
  genders <- c("Woman", "Man", "Other", "Prefer not to disclose")
  gender_n <- sapply(genders, function(g) sum(df$Gender %in% g))

  # Religious affiliation: one category per participant; more than one selection = "Multifaith"
  faith_cols <- grep("^Faith_[0-9]+$", names(df), value = TRUE)
  faith_n <- NULL
  if (length(faith_cols) > 0) {
    picked <- as.matrix(df[, faith_cols]) == 1
    picked[is.na(picked)] <- FALSE
    n_picked <- rowSums(picked)
    faith <- ifelse(n_picked == 0, "Did not answer",
      ifelse(n_picked > 1, "Multifaith", FAITH_MAP[max.col(picked, ties.method = "first")])
    )
    faiths <- c(FAITH_MAP, "Multifaith", "Did not answer")
    faith_n <- sapply(faiths, function(f) sum(faith == f))
  }

  list(
    n          = nrow(df),
    age_m      = mean(df$Age, na.rm = TRUE),
    age_sd     = sd(df$Age, na.rm = TRUE),
    gender_n   = gender_n,
    gender_pct = 100 * gender_n / nrow(df),
    faith_n    = faith_n,
    faith_pct  = if (is.null(faith_n)) NULL else 100 * faith_n / nrow(df)
  )
}

# ============================================================
# PILOT STUDY 1
# ============================================================
P1 <- read.csv("./Data Collection/P1.csv")
P1 <- P1[-c(1, 2), ]
P1 <- P1 %>%
  mutate(across(where(is.character), ~ na_if(trimws(.), ""))) %>%
  type_convert() %>%
  filter(
    DistributionChannel == "anonymous",
    Q1 == 5, Finished == 1,
    X110.Rules_111 == 1, X110.Rules_112 == 3, X110.Rules_113 == 5,
    X110.Rules_114 == 6, X110.Rules_115 == 2, X110.Rules_116 == 4,
    X110.Rules_117 == 7
  ) %>%
  recode_demographics()

P1_date <- get_date_range(P1)

# ============================================================
# PILOT STUDY 2
# ============================================================
P2 <- read.csv("./Data Collection/P2.csv")
P2 <- P2[-c(1, 2), ]
P2 <- P2 %>%
  mutate(across(where(is.character), ~ na_if(trimws(.), ""))) %>%
  type_convert() %>%
  filter(DistributionChannel == "anonymous", Q1 == 5, Finished == 1) %>%
  recode_demographics()

P2_date <- get_date_range(P2)

# ============================================================
# STUDY 1
# ============================================================
Study1 <- read.csv("./Data Collection/Study1.csv")
Study1 <- Study1[-c(1, 2), ]
Study1 <- Study1 %>%
  mutate(across(where(is.character), ~ na_if(trimws(.), ""))) %>%
  type_convert() %>%
  filter(
    DistributionChannel == "anonymous",
    Q1 == 1, Finished == 1,
    Q_RecaptchaScore >= .5,
    factual_resp == 1
  ) %>%
  mutate(
    Religiosity = case_when(
      Religiosity == 1 ~ 1, Religiosity == 2 ~ 2, Religiosity == 3 ~ 3,
      Religiosity == 4 ~ 5, Religiosity == 6 ~ 4 # correcting error in Quatrics for Religiosity coding
    ),
    Spirituality = case_when(
      Spirituality == 1 ~ 1, Spirituality == 2 ~ 2, Spirituality == 3 ~ 3,
      Spirituality == 4 ~ 5, Spirituality == 6 ~ 4 # correcting error in Quatrics for Spirituality coding
    ),
    AI_Authority_Moral = AI_Authority_Moral - 1, # correcting error in Qualtrics for AI_Authority_Moral coding (recorded as 2-8 instead of 1-7)
    Service = Services # normalise field name to match Study 2
  ) %>%
  recode_demographics() %>%
  mutate(Rel_Behavior_Freq = (Service + Pray) / 2)

Study1_date <- get_date_range(Study1)
Study1_desc <- describe_sample(Study1)

# ============================================================
# STUDY 2
# ============================================================
Study2 <- read_csv("./Data Collection/Study2.csv")
Study2 <- Study2[-c(1, 2), ]
Study2 <- Study2 %>%
  mutate(across(where(is.character), ~ na_if(trimws(.), ""))) %>%
  type_convert() %>%
  filter(
    DistributionChannel == "anonymous",
    Q1 == 1, Q3 == 45, Finished == 1,
    Q_RecaptchaScore >= .5,
    factual_resp == 1,
    is.na(Q_DuplicateRespondent)
  ) %>%
  recode_demographics() %>%
  mutate(Rel_Behavior_Freq = (Service + Pray) / 2)

Study2_date <- get_date_range(Study2)
Study2_desc <- describe_sample(Study2)

# --- Helper: reliability of a multi-item score, reported in the Variables table of the supplement ---
# Two items: the correlation between them. Three or more items: Cronbach's alpha.
scale_reliability <- function(items) {
  items <- as.data.frame(lapply(items, function(x) as.numeric(as.character(x))))
  items <- items[complete.cases(items), ]
  k <- ncol(items)
  if (k == 2) return(cor(items[[1]], items[[2]]))
  k / (k - 1) * (1 - sum(apply(items, 2, var)) / var(rowSums(items)))
}

# ============================================================
# STUDY 1 - CORE ANALYSIS DATA
# ============================================================
s1_moral_freq <- Study1[, c(55:72)] %>%
  mutate(across(everything(), ~ as.numeric(as.character(.)))) %>%
  setNames(SOURCES)

s1_moral_interest <- Study1[, c(75:92)] %>%
  mutate(across(everything(), ~ as.numeric(as.character(.)))) %>%
  setNames(SOURCES)

# General (non-moral) advice seeking: collected in Study 1 with the same 18 sources and left out of the analyses.
# Used only for the correlations quoted in the pre-registration deviations table of the supplement.
s1_general_freq <- Study1[, c(14:31)] %>%
  mutate(across(everything(), ~ as.numeric(as.character(.)))) %>%
  setNames(SOURCES)

s1_general_interest <- Study1[, c(34:51)] %>%
  mutate(across(everything(), ~ as.numeric(as.character(.)))) %>%
  setNames(SOURCES)

s1_general <- data.frame(
  AI_Frequency = s1_general_freq$`Chatbots/AI Assistants`,
  AI_Interest = s1_general_interest$`Chatbots/AI Assistants`,
  Frequency = rowMeans(s1_general_freq[, setdiff(SOURCES, EXCLUDED_SOURCES)], na.rm = TRUE),
  Interest = rowMeans(s1_general_interest[, setdiff(SOURCES, EXCLUDED_SOURCES)], na.rm = TRUE)
)

# Items behind each multi-item score, with reverse-keyed items already recoded.
# The scores in s1_core and the reliabilities are both computed from this list.
s1_items <- list(
  Rel_Behavior_Freq = Study1[, c("Service", "Pray")],
  Moral_Frequency = s1_moral_freq[, setdiff(names(s1_moral_freq), EXCLUDED_SOURCES)],
  Moral_Interest = s1_moral_interest[, setdiff(names(s1_moral_interest), EXCLUDED_SOURCES)],
  General_Curiosity = Study1[, c(96:105)],
  Moral_Curiosity = Study1[, c(106:120)],
  CIHS = Study1[, c(121:142)] %>%
    mutate(across(everything(), ~ as.numeric(as.character(.)))) %>%
    mutate(across(ends_with("_R"), ~ 6 - .)),
  MMIH = Study1[, c(143:165)] %>%
    mutate(across(everything(), ~ as.numeric(as.character(.)))) %>%
    mutate(across(ends_with("_R"), ~ 8 - .))
)
s1_reliability <- sapply(s1_items, scale_reliability)
s1_n_items <- sapply(s1_items, ncol)

s1_core <- data.frame(
  AI_Moral_Frequency = s1_moral_freq$`Chatbots/AI Assistants`,
  AI_Moral_Interest = s1_moral_interest$`Chatbots/AI Assistants`,
  Moral_Frequency = rowMeans(s1_items$Moral_Frequency, na.rm = TRUE),
  Moral_Interest = rowMeans(s1_items$Moral_Interest, na.rm = TRUE),
  General_Curiosity = rowSums(s1_items$General_Curiosity),
  Moral_Curiosity = rowSums(s1_items$Moral_Curiosity),
  CIHS = rowSums(s1_items$CIHS),
  MMIH = rowSums(s1_items$MMIH),
  Moral_Objectivity = Study1 %>% dplyr::select(starts_with("Moral.Objectivity")) %>% dplyr::pull(1),
  AI_Valence_Moral = Study1$AI_Valence_moral,
  AI_Authority_Moral = Study1$AI_Authority_Moral,
  Religiosity = Study1$Religiosity,
  Rel_Behavior_Freq = Study1$Rel_Behavior_Freq,
  Age = Study1$Age,
  Education = Study1$Education,
  Income = Study1$Income,
  SES = Study1$SES,
  Political = Study1$Political_overall,
  check.names = FALSE
)

s1_mediators <- s1_core[, 3:11]
S1_MEDIATOR_NAMES <- c(
  "Overall Frequency of Seeking Moral Advice",
  "Overall Interest in Seeking Moral Advice",
  "General Open-Mindedness",
  "Open-Mindedness on Moral Issues",
  "Intellectual Humility (CIHS)",
  "Intellectual Humility (MMIH)",
  "Belief in Moral Objectivity",
  "Perceived Valence of AI Chatbots as Moral Advisors",
  "Perceived Authority of AI Chatbots as Moral Advisors"
)

S1_CORE_NAMES <- c(
  "Frequency of Seeking Moral Advice from AI Chatbots",
  "Interest in Seeking Moral Advice from AI Chatbots",
  "Overall Frequency of Seeking Moral Advice",
  "Overall Interest in Seeking Moral Advice",
  "General Open-Mindedness",
  "Open-Mindedness on Moral Issues",
  "Intellectual Humility (CIHS)",
  "Intellectual Humility (MMIH)",
  "Belief in Moral Objectivity",
  "Perceived Valence of AI Chatbots as Moral Advisors",
  "Perceived Authority of AI Chatbots as Moral Advisors",
  "Self-Identified Religiosity",
  "Religious Behavior Frequency",
  "Age", "Education", "Income", "Socioeconomic Status", "Political Orientation"
)

# ============================================================
# STUDY 2 - CORE ANALYSIS DATA
# ============================================================
s2_moral_freq <- Study2[, c(16:33)] %>%
  mutate(across(everything(), ~ as.numeric(as.character(.)))) %>%
  setNames(SOURCES)

s2_moral_interest <- Study2[, c(34:51)] %>%
  mutate(across(everything(), ~ as.numeric(as.character(.)))) %>%
  setNames(SOURCES)

s2_moral_access <- Study2[, c(52:69)] %>%
  mutate(across(everything(), ~ as.numeric(as.character(.)))) %>%
  setNames(SOURCES)

# Items behind each multi-item score, with reverse-keyed items already recoded.
# The scores in s2_core and the reliabilities are both computed from this list.
s2_items <- list(
  Rel_Behavior_Freq = Study2[, c("Service", "Pray")],
  Moral_Frequency = s2_moral_freq[, setdiff(names(s2_moral_freq), EXCLUDED_SOURCES)],
  Moral_Interest = s2_moral_interest[, setdiff(names(s2_moral_interest), EXCLUDED_SOURCES)],
  Moral_Access = s2_moral_access[, setdiff(names(s2_moral_access), EXCLUDED_SOURCES)],
  Moral_Curiosity = Study2 %>% dplyr::select(starts_with("MCS")),
  AI_Anthropomorphism = Study2 %>% dplyr::select(starts_with("Anthropomorphism")),
  FNES = Study2 %>%
    dplyr::select(starts_with("FNES")) %>%
    mutate(across(ends_with("_R"), ~ 6 - as.numeric(.))),
  SR = Study2 %>%
    dplyr::select(starts_with("SR")) %>%
    mutate(across(ends_with("_R"), ~ 7 - as.numeric(.))),
  Authority_MFQ_2 = Study2 %>% dplyr::select(starts_with("MFQ_2_Authority")),
  Authority_MAC = Study2[, c(192, 193, 194)]
)
s2_reliability <- sapply(s2_items, scale_reliability)
s2_n_items <- sapply(s2_items, ncol)

s2_core <- data.frame(
  AI_Moral_Frequency = s2_moral_freq$`Chatbots/AI Assistants`,
  AI_Moral_Interest = s2_moral_interest$`Chatbots/AI Assistants`,
  AI_Moral_Access = s2_moral_access$`Chatbots/AI Assistants`,
  Moral_Frequency = rowMeans(s2_items$Moral_Frequency, na.rm = TRUE),
  Moral_Interest = rowMeans(s2_items$Moral_Interest, na.rm = TRUE),
  Moral_Access = rowMeans(s2_items$Moral_Access, na.rm = TRUE),
  Moral_Curiosity = rowSums(s2_items$Moral_Curiosity),
  Moral_Objectivity = Study2 %>% dplyr::select(starts_with("Moral Objectivism")) %>% dplyr::pull(1),
  AI_Authority_Moral = Study2 %>% dplyr::select(starts_with("AI Authority")) %>% dplyr::pull(1),
  AI_Anthropomorphism = rowMeans(s2_items$AI_Anthropomorphism),
  FNES = rowSums(s2_items$FNES),
  SR = rowSums(s2_items$SR),
  Authority_MFQ_2 = rowSums(s2_items$Authority_MFQ_2),
  Authority_MAC = rowSums(s2_items$Authority_MAC),
  Religiosity = Study2$Religiosity,
  Rel_Behavior_Freq = rowMeans(s2_items$Rel_Behavior_Freq),
  Age = Study2$Age,
  Education = Study2$Education,
  Political = Study2$Political_overall,
  SES = Study2$SES,
  Income = Study2$Income
)

s2_mediators <- s2_core[, c(4:5, 7:14)]
S2_MEDIATOR_NAMES <- c(
  "Overall Frequency of Seeking Moral Advice",
  "Overall Interest in Seeking Moral Advice",
  "Open-Mindedness on Moral Issues",
  "Belief in Moral Objectivity",
  "Perceived Authority of AI Chatbots as Moral Advisors",
  "Tendency to Anthropomorphize AI Chatbots",
  "Fear of Negative Judgement",
  "Self-Reflective Tendencies",
  "Deference to Authority (MFQ-2)",
  "Deference to Authority (MAC-Q)"
)

S2_CORE_NAMES <- c(
  "Frequency of Seeking Moral Advice from AI Chatbots",
  "Interest in Seeking Moral Advice from AI Chatbots",
  "Access to AI Chatbots as Moral Advisors",
  "Overall Frequency of Seeking Moral Advice",
  "Overall Interest in Seeking Moral Advice",
  "Overall Access to Sources of Moral Advice",
  "Open-Mindedness on Moral Issues",
  "Belief in Moral Objectivity",
  "Perceived Authority of AI Chatbots as Moral Advisors",
  "Tendency to Anthropomorphize AI Chatbots",
  "Fear of Negative Judgement",
  "Self-Reflective Tendencies",
  "Deference to Authority (MFQ-2)",
  "Deference to Authority (MAC-Q)",
  "Self-Identified Religiosity",
  "Religious Behavior Frequency",
  "Age", "Education", "Political Orientation",
  "Socioeconomic Status", "Income"
)

# --- Mediator cluster membership ---
# Used by pick_cluster_reps() in supplementary.R to select one mediator per cluster.
# Cluster letters match the 8-cluster moral consultancy framework:
#   a = Moral Consultation Disposition (frequency / interest)
#   b = Moral Open-mindedness (general curiosity, moral curiosity, CIHS, MMIH)
#   c = Moral Meta-cognition (belief in moral objectivity)
#   d = AI Perception (perceived valence / authority of AI)
#   e = AI Social Cognition (tendency to anthropomorphize AI)
#   f = Other Personal Trait (FNE / SR / Authority)
MEDIATOR_CLUSTERS <- c(
  Moral_Frequency     = "a",
  Moral_Interest      = "a",
  General_Curiosity   = "b",
  Moral_Curiosity     = "b",
  CIHS                = "b",
  MMIH                = "b",
  Moral_Objectivity   = "c",
  AI_Valence_Moral    = "d",
  AI_Authority_Moral  = "d",
  AI_Anthropomorphism = "e",
  FNES                = "f",
  SR                  = "f",
  Authority_MFQ_2     = "f",
  Authority_MAC       = "f"
)
