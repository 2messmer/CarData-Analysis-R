###############################################################################
#                                                                             #
#   ███████╗ ██████╗███████ ██╗███████╗████████╗                              #
#   ██╔════╝██╔════╝██╔══██╗██║██╔══██╗╚══██╔══╝                              #
#   ███████╗██║     ██████╔╝██║███████╔╝  ██║                                 #
#   ╚════██║██║     ██╔══██╗██║██╔═══╝    ██║                                 #
#   ███████║╚██████╗██║  ██║██║██║        ██║                                 #
#   ╚══════╝ ╚═════╝╚═╝  ╚═╝╚═╝╚═╝        ╚═╝                                 #
#                                                                             #
#   SCRIPT DE L'ETUDE STATISTIQUE DU GROUPE N°9                               #
#                                                                             #
###############################################################################

####################################################################################
## PROJET STATISTIQUE — EXPOSÉ DE GROUPE
## Dataset / Base_de_données : MplsDemo (carData) — Minneapolis neighborhoods (2015)
## Date    : 2025-12-14
## But v0.1: Reproductibilité + Audit (structure / qualité)
####################################################################################

## (0) HYGIÈNE : repartir de zéro
rm(list = ls())
graphics.off()

## (1) REPRODUCTIBILITÉ : mêmes résultats chez tout le monde
set.seed(20251214)
options(width = 120)

## (2) DOSSIERS DE SORTIE : on range tout (figures, tables, logs)
if (!dir.exists("outputs")) dir.create("outputs")
if (!dir.exists("outputs/figures")) dir.create("outputs/figures")
if (!dir.exists("outputs/tables"))  dir.create("outputs/tables")

out_fig <- "outputs/figures"
out_tab <- "outputs/tables"

## (3) PACKAGE + DONNÉES
if (!("carData" %in% rownames(installed.packages()))) install.packages("carData")
library(carData)

data("MplsDemo", package = "carData")

############################################################
## PARTIE 1 — AUDIT RAPIDE DE LA BASE
############################################################

cat("\n                     ===== DIMENSIONS =====\n")
print(dim(MplsDemo))

cat("\n                  ===== NOMS DES VARIABLES =====\n")
print(names(MplsDemo))

cat("\n                  ===== STRUCTURE (types) =====\n")
str(MplsDemo)

cat("\n                       ===== RÉSUMÉ =====\n")
print(summary(MplsDemo))

cat("\n              ===== VALEURS MANQUANTES PAR COLONNE =====\n")
print(colSums(is.na(MplsDemo)))

cat("\n                  ===== DOUBLONS 'neighborhood' ? =====\n")
print(anyDuplicated(MplsDemo$neighborhood))

## CONTRÔLES SPÉCIFIQUES À LA BASE DE DONNEE "MplsDemo"
num_vars  <- setdiff(names(MplsDemo), "neighborhood")
prop_vars <- intersect(c("black","white","foreignBorn","poverty","collegeGrad"), names(MplsDemo))

cat("\n ===== PLAGES (Valeurs minimales/maximales) DES VARIABLES NUMÉRIQUES =====\n")
range_tab <- t(sapply(MplsDemo[num_vars], function(x) c(min = min(x), max = max(x))))
print(range_tab)

cat("\n  ===== TEST : vérification que les proportions sont bien dans [0,1] . (nombre de valeurs hors bornes) =====\n")
if (length(prop_vars) > 0) {
  out_of_bounds <- sapply(MplsDemo[prop_vars], function(x) sum(x < 0 | x > 1))
  print(out_of_bounds)
}

cat("\n       ===== TEST : black + white (info composition) =====\n")
if (all(c("black","white") %in% names(MplsDemo))) {
  print(summary(MplsDemo$black + MplsDemo$white))
}

## SAUVEGARDE D'UN RAPPORT TEXTE
sink(file.path("outputs", "MplsDemo_data_audit.txt"))
cat("AUDIT — MplsDemo\n")
cat("Date:", as.character(Sys.Date()), "\n\n")

cat("Dimensions:\n"); print(dim(MplsDemo)); cat("\n")
cat("Variables:\n"); print(names(MplsDemo)); cat("\n")
cat("Structure:\n"); str(MplsDemo); cat("\n")
cat("Summary:\n"); print(summary(MplsDemo)); cat("\n")
cat("NA par colonne:\n"); print(colSums(is.na(MplsDemo))); cat("\n")
cat("Doublons neighborhood (index si >0):\n"); print(anyDuplicated(MplsDemo$neighborhood)); cat("\n")
cat("Plages min/max:\n"); print(range_tab); cat("\n")
if (length(prop_vars) > 0) {
  cat("Hors [0,1] (proportions):\n"); print(out_of_bounds); cat("\n")
}
sink()

cat("\n✅  PARTIE 1 terminée : Audit terminé. Fichier créé : outputs/MplsDemo_data_audit.txt\n")

########################################################################
## PARTIE 2 — EDA — STATISTIQUES DESCRIPTIVES & EXPORT DES TABLES EXCEL
########################################################################

df  <- MplsDemo
num <- df[, sapply(df, is.numeric)]

## Palette de couleurs sobres
COL_HIST  <- "#2B6CB0"   # bleu sobre
COL_BOX   <- "#CBD5E0"   # gris clair
COL_POINT <- "#2F855A"   # vert sobre
COL_LINE  <- "#2B6CB0"   # bleu sobre

###################################################################
## 2.1 — Table descriptive + export sous forme de fichier Excel-FR
###################################################################

desc <- data.frame(
  variable = names(num),
  n        = sapply(num, function(x) sum(!is.na(x))),
  mean     = round(sapply(num, mean), 3),
  sd       = round(sapply(num, sd), 3),
  min      = round(sapply(num, min), 3),
  q1       = round(sapply(num, quantile, probs = 0.25), 3),
  median   = round(sapply(num, median), 3),
  q3       = round(sapply(num, quantile, probs = 0.75), 3),
  max      = round(sapply(num, max), 3)
)

write.csv2(desc, file.path(out_tab, "01_descriptives.csv"), row.names = FALSE)

################################################################
## 2.2 — Corrélations + export (fichiers lisibles dans Excel FR)
################################################################

cor_mat <- round(cor(num), 3)
write.csv2(cor_mat, file.path(out_tab, "02_correlations.csv"), row.names = TRUE)

############################################################
## 2.3 — Histogrammes (un fichier par variable)
############################################################

for (v in names(num)) {
  png(file.path(out_fig, paste0("01_hist_", v, ".png")), width = 950, height = 650)
  par(mar = c(4.5, 4.5, 3, 1))
  hist(num[[v]],
       main = paste("Distribution :", v),
       xlab = v, ylab = "Effectif",
       col = COL_HIST, border = "white")
  dev.off()
}

###################################################################
## 2.4 — Boxplots ( repérage des valeurs atypiques(particulières) )
###################################################################

png(file.path(out_fig, "02_boxplots_numeric.png"), width = 1200, height = 750)
par(mar = c(8, 4.5, 3, 1))
boxplot(num,
        main = "Boxplots — variables numériques",
        las = 2,
        col = COL_BOX, border = "white")
dev.off()

############################################################
## 2.5 — Matrice de dispersion (pour une vue d’ensemble)
############################################################

png(file.path(out_fig, "03_pairs_numeric.png"), width = 1200, height = 1200)
pairs(num, main = "MplsDemo — matrice de dispersion")
dev.off()

###################################################################
## 2.6 — 3 relations clés (nuage de points  + droite de régréssion)
###################################################################

png(file.path(out_fig, "04_hhIncome_vs_poverty.png"), width = 950, height = 650)
par(mar = c(4.5, 4.5, 3, 1))
plot(df$poverty, df$hhIncome, pch = 16, col = COL_POINT,
     xlab = "poverty", ylab = "hhIncome",
     main = "Revenu médian vs pauvreté")
abline(lm(hhIncome ~ poverty, data = df), col = COL_LINE, lwd = 2)
dev.off()

png(file.path(out_fig, "05_hhIncome_vs_collegeGrad.png"), width = 950, height = 650)
par(mar = c(4.5, 4.5, 3, 1))
plot(df$collegeGrad, df$hhIncome, pch = 16, col = COL_POINT,
     xlab = "collegeGrad", ylab = "hhIncome",
     main = "Revenu médian vs diplômés")
abline(lm(hhIncome ~ collegeGrad, data = df), col = COL_LINE, lwd = 2)
dev.off()

png(file.path(out_fig, "06_poverty_vs_collegeGrad.png"), width = 950, height = 650)
par(mar = c(4.5, 4.5, 3, 1))
plot(df$collegeGrad, df$poverty, pch = 16, col = COL_POINT,
     xlab = "collegeGrad", ylab = "poverty",
     main = "Pauvreté vs diplômés")
abline(lm(poverty ~ collegeGrad, data = df), col = COL_LINE, lwd = 2)
dev.off()

###################################################################
## 2.7 — TOP 10 POUR CHAQUE VARIABLE + exportation dans un FICHIER
###################################################################

top_income <- df[order(-df$hhIncome),
                 c("neighborhood","hhIncome","poverty","collegeGrad","foreignBorn","white","black")]
top_poverty <- df[order(-df$poverty),
                  c("neighborhood","poverty","hhIncome","collegeGrad","foreignBorn","white","black")]

write.csv2(head(top_income, 10),  file.path(out_tab, "03_top10_hhIncome.csv"), row.names = FALSE)
write.csv2(head(top_poverty, 10), file.path(out_tab, "04_top10_poverty.csv"),  row.names = FALSE)

cat("\n✅  PARTIE 2 terminée : EDA (base R) terminée : outputs/figures et outputs/tables\n")

############################################################
## 2.8 — Graphiques complémentaires
############################################################

## (A) Heatmap des corrélations (plus lisible qu’un tableau)
png(file.path(out_fig, "08_heatmap_correlations.png"), width = 1100, height = 900)
par(mar = c(9, 9, 3, 2))

M <- cor_mat
ord <- order(colnames(M))
M <- M[ord, ord]

pal <- colorRampPalette(c("#2B6CB0", "white", "#C53030"))(100)  # bleu -> blanc -> rouge
image(1:ncol(M), 1:nrow(M), t(M)[, nrow(M):1], col = pal, axes = FALSE,
      main = "Heatmap — corrélations (variables numériques)")
axis(1, at = 1:ncol(M), labels = colnames(M), las = 2, cex.axis = 0.9)
axis(2, at = 1:nrow(M), labels = rev(rownames(M)), las = 2, cex.axis = 0.9)
box()
dev.off()

## (B) Barplot horizontal : Top 10 quartiers (revenu médian)
top10_inc <- head(df[order(-df$hhIncome), c("neighborhood", "hhIncome")], 10)
png(file.path(out_fig, "09_top10_hhIncome_barplot.png"), width = 1100, height = 750)
par(mar = c(5, 14, 3, 1))
barplot(rev(top10_inc$hhIncome),
        names.arg = rev(top10_inc$neighborhood),
        horiz = TRUE, las = 1,
        col = COL_HIST, border = "white",
        main = "Top 10 quartiers — hhIncome",
        xlab = "hhIncome")
dev.off()

## (C) Barplot horizontal : Top 10 quartiers (pauvreté)
top10_pov <- head(df[order(-df$poverty), c("neighborhood", "poverty")], 10)
png(file.path(out_fig, "10_top10_poverty_barplot.png"), width = 1100, height = 750)
par(mar = c(5, 14, 3, 1))
barplot(rev(100 * top10_pov$poverty),
        names.arg = rev(top10_pov$neighborhood),
        horiz = TRUE, las = 1,
        col = COL_POINT, border = "white",
        main = "Top 10 quartiers — poverty",
        xlab = "poverty (%)")
dev.off()

## (D) Camembert : composition globale (pondérée par population)
## (white / black / other) — plus parlant à l’oral
w_white <- sum(df$population * df$white) / sum(df$population)
w_black <- sum(df$population * df$black) / sum(df$population)
w_other <- max(0, 1 - w_white - w_black)

shares <- c(white = w_white, black = w_black, other = w_other)
labs <- paste0(names(shares), " (", round(100 * shares, 1), "%)")

png(file.path(out_fig, "11_pie_composition_weighted.png"), width = 950, height = 650)
par(mar = c(2, 2, 3, 2))
pie(shares,
    labels = labs,
    col = c("#CBD5E0", "#2F855A", "#2B6CB0"),  # harmonisé
    border = "white",
    main = "Composition globale (pondérée par population)")
dev.off()

## (E) Camembert : répartition des quartiers par niveau de pauvreté (quartiles)
q <- quantile(df$poverty, probs = c(0, .25, .5, .75, 1))
grp <- cut(df$poverty, breaks = q, include.lowest = TRUE,
           labels = c("Q1 (faible)", "Q2", "Q3", "Q4 (élevé)"))
tab_grp <- table(grp)
cols_q <- c("#CBD5E0", "#A0AEC0", "#4A90E2", "#2B6CB0")

png(file.path(out_fig, "12_pie_poverty_quartiles.png"), width = 950, height = 650)
par(mar = c(2, 2, 3, 2))
pie(tab_grp,
    labels = paste0(names(tab_grp), " (", tab_grp, ")"),
    col = cols_q, border = "white",
    main = "Quartiers par niveau de pauvreté (quartiles)")
dev.off()

################################################################
## PARTIE 3 — ANALYSE DES RELATIONS (corrélations & régressions)
################################################################

## Versions en pourcentages pour meilleur lisibilité
df$white_pct       <- 100 * df$white
df$black_pct       <- 100 * df$black
df$foreignBorn_pct <- 100 * df$foreignBorn
df$poverty_pct     <- 100 * df$poverty
df$collegeGrad_pct <- 100 * df$collegeGrad

## Corrélations ciblées avec hhIncome (table “classement”)
vars_pct <- c("population", "white_pct", "black_pct", "foreignBorn_pct",
              "poverty_pct", "collegeGrad_pct")

cor_hh  <- sapply(vars_pct, function(v) cor(df$hhIncome, df[[v]]))
rank_hh <- sort(cor_hh, decreasing = TRUE)

rank_tab <- data.frame(
  variable = names(rank_hh),
  correlation_with_hhIncome = round(as.numeric(rank_hh), 3)
)

write.csv2(rank_tab, file.path(out_tab, "05_rank_cor_hhIncome.csv"), row.names = FALSE)

## Modèles simples (1 variable à la fois)
m_inc_college <- lm(hhIncome ~ collegeGrad_pct, data = df)
m_inc_poverty <- lm(hhIncome ~ poverty_pct,     data = df)
m_inc_foreign <- lm(hhIncome ~ foreignBorn_pct, data = df)
m_inc_black   <- lm(hhIncome ~ black_pct,       data = df)

sink(file.path(out_tab, "06_models_simple_hhIncome.txt"))
cat("MODELES SIMPLES — hhIncome\n\n")
cat("1) hhIncome ~ collegeGrad_pct\n"); print(summary(m_inc_college)); cat("\n\n")
cat("2) hhIncome ~ poverty_pct\n");     print(summary(m_inc_poverty)); cat("\n\n")
cat("3) hhIncome ~ foreignBorn_pct\n"); print(summary(m_inc_foreign)); cat("\n\n")
cat("4) hhIncome ~ black_pct\n");       print(summary(m_inc_black));   cat("\n\n")
sink()

## Modèle multiple (évite d’utiliser white ET black ensemble)
m_inc_multi <- lm(hhIncome ~ collegeGrad_pct + poverty_pct + foreignBorn_pct + black_pct, data = df)

sink(file.path(out_tab, "07_model_multiple_hhIncome.txt"))
cat("MODELE MULTIPLE — hhIncome\n\n")
print(summary(m_inc_multi))
sink()

## Diagnostics du modèle multiple (très utile pour le rapport)
png(file.path(out_fig, "07_diagnostics_hhIncome_multiple.png"), width = 1200, height = 900)
par(mfrow = c(2,2))
plot(m_inc_multi)
dev.off()
par(mfrow = c(1,1))

## Option “si besoin” : revenu en log
m_inc_multi_log <- lm(log10(hhIncome) ~ collegeGrad_pct + poverty_pct + foreignBorn_pct + black_pct, data = df)

sink(file.path(out_tab, "08_model_multiple_log10_hhIncome.txt"))
cat("MODELE MULTIPLE — log10(hhIncome)\n\n")
print(summary(m_inc_multi_log))
sink()

cat("\n✅ PARTIE 3 terminée : tables (05 à 08) + diagnostic figure (07)\n")

######################################################################
## PARTIE 4 — SYNTHESE (choix modèle + table coefficients + influence)
######################################################################

## Comparatif simple des deux modèles (qualité d’ajustement) — version “sans fonction”
pred_lin  <- predict(m_inc_multi)
resid_lin <- df$hhIncome - pred_lin
rmse_lin  <- sqrt(mean(resid_lin^2))
r2_lin    <- summary(m_inc_multi)$r.squared
ar2_lin   <- summary(m_inc_multi)$adj.r.squared
aic_lin   <- AIC(m_inc_multi)
met_lin   <- data.frame(R2 = r2_lin, Adj_R2 = ar2_lin, RMSE = rmse_lin, AIC = aic_lin)

pred_log  <- predict(m_inc_multi_log)
resid_log <- log10(df$hhIncome) - pred_log
rmse_log  <- sqrt(mean(resid_log^2))
r2_log    <- summary(m_inc_multi_log)$r.squared
ar2_log   <- summary(m_inc_multi_log)$adj.r.squared
aic_log   <- AIC(m_inc_multi_log)
met_log   <- data.frame(R2 = r2_log, Adj_R2 = ar2_log, RMSE = rmse_log, AIC = aic_log)

metrics <- rbind(
  hhIncome_linear    = met_lin,
  log10_hhIncome_log = met_log
)

write.csv2(round(metrics, 4), file.path(out_tab, "09_model_metrics.csv"), row.names = TRUE)

## Table propre des coefficients (modèle linéaire)
coef_lin <- summary(m_inc_multi)$coefficients
tab_lin <- data.frame(
  term     = rownames(coef_lin),
  estimate = round(coef_lin[,1], 3),
  se       = round(coef_lin[,2], 3),
  t        = round(coef_lin[,3], 3),
  p_value  = signif(coef_lin[,4], 3)
)
write.csv2(tab_lin, file.path(out_tab, "10_coef_hhIncome_linear.csv"), row.names = FALSE)

## Effets “par +10 points de pourcentage”
eff10 <- tab_lin
eff10$effect_for_10pp <- ifelse(grepl("_pct$", eff10$term), round(eff10$estimate * 10, 1), NA)
write.csv2(eff10, file.path(out_tab, "11_effects_10pp_linear.csv"), row.names = FALSE)

## Points influents (Cook’s distance) sur le modèle linéaire
cook <- cooks.distance(m_inc_multi)
idx  <- order(cook, decreasing = TRUE)[1:8]

infl <- data.frame(
  neighborhood = df$neighborhood[idx],
  cooksD       = round(cook[idx], 4),
  hhIncome     = df$hhIncome[idx],
  poverty_pct  = round(100*df$poverty[idx], 2),
  collegeGrad_pct = round(100*df$collegeGrad[idx], 2),
  foreignBorn_pct = round(100*df$foreignBorn[idx], 2),
  black_pct       = round(100*df$black[idx], 2)
)

write.csv2(infl, file.path(out_tab, "12_influential_points.csv"), row.names = FALSE)

## Graphique “observé vs ajusté”
png(file.path(out_fig, "08_observed_vs_fitted_hhIncome.png"), width = 950, height = 650)
par(mar = c(4.5, 4.5, 3, 1))
plot(df$hhIncome, fitted(m_inc_multi),
     pch = 16, col = "#2F855A",
     xlab = "hhIncome observé",
     ylab = "hhIncome ajusté (modèle multiple)",
     main = "Observé vs ajusté — modèle multiple (hhIncome)")
abline(0, 1, col = "#2B6CB0", lwd = 2)
dev.off()

cat("\n✅ PARTIE 4 terminée : tables (09 à 12) + figure (08)\n")

############################################################
## PARTIE 5 — CONTROLES (colinéarité, influence, sensibilité)
############################################################

## VIF (colinéarité) — version “sans fonction”
X <- model.matrix(m_inc_multi)
X <- X[, colnames(X) != "(Intercept)", drop = FALSE]

vif_values <- numeric(ncol(X))
for (j in 1:ncol(X)) {
  xj <- X[, j]
  others <- X[, -j, drop = FALSE]
  r2 <- summary(lm(xj ~ others))$r.squared
  vif_values[j] <- 1 / (1 - r2)
}

vif_tab <- data.frame(term = colnames(X), VIF = round(vif_values, 3))
write.csv2(vif_tab, file.path(out_tab, "13_vif.csv"), row.names = FALSE)

## Résidus / leverage / Cook (table des points “à surveiller”)
std_res  <- rstandard(m_inc_multi)
stud_res <- rstudent(m_inc_multi)
lev      <- hatvalues(m_inc_multi)
cook     <- cooks.distance(m_inc_multi)

diag_tab <- data.frame(
  neighborhood = df$neighborhood,
  hhIncome     = df$hhIncome,
  std_resid    = round(std_res, 3),
  stud_resid   = round(stud_res, 3),
  leverage     = round(lev, 4),
  cooksD       = round(cook, 4)
)

top_cook <- diag_tab[order(-diag_tab$cooksD), ][1:10, ]
write.csv2(top_cook, file.path(out_tab, "14_top10_cooksD.csv"), row.names = FALSE)

top_res <- diag_tab[order(-abs(diag_tab$stud_resid)), ][1:10, ]
write.csv2(top_res, file.path(out_tab, "15_top10_studentized_resid.csv"), row.names = FALSE)

## Graphique Cook + seuil simple
png(file.path(out_fig, "09_cooks_distance.png"), width = 950, height = 650)
par(mar = c(4.5, 4.5, 3, 1))
plot(cook, type = "h", lwd = 2, col = "#2B6CB0",
     main = "Cook's distance — modèle multiple (hhIncome)",
     xlab = "Index (quartiers)", ylab = "Cook's distance")
abline(h = 4/length(cook), col = "#C53030", lwd = 2, lty = 2)
dev.off()

## Sensibilité : modèle sans les 3 quartiers les plus influents
idx3 <- order(cook, decreasing = TRUE)[1:3]
df_sens <- df[-idx3, ]

m_sens <- lm(hhIncome ~ collegeGrad_pct + poverty_pct + foreignBorn_pct + black_pct, data = df_sens)

coef_main <- summary(m_inc_multi)$coefficients
coef_sens <- summary(m_sens)$coefficients

common <- intersect(rownames(coef_main), rownames(coef_sens))
cmp <- data.frame(
  term = common,
  estimate_main = round(coef_main[common, 1], 3),
  estimate_sens = round(coef_sens[common, 1], 3),
  diff          = round(coef_sens[common, 1] - coef_main[common, 1], 3),
  p_main        = signif(coef_main[common, 4], 3),
  p_sens        = signif(coef_sens[common, 4], 3)
)

write.csv2(cmp, file.path(out_tab, "16_sensitivity_coeff_compare.csv"), row.names = FALSE)

sink(file.path(out_tab, "17_sensitivity_summary.txt"))
cat("ANALYSE DE SENSIBILITE (on enlève 3 quartiers les plus influents selon Cook)\n\n")
cat("Quartiers retirés :\n")
print(df$neighborhood[idx3])
cat("\n\nMODELE PRINCIPAL :\n")
print(summary(m_inc_multi))
cat("\n\nMODELE SANS 3 INFLUENTS :\n")
print(summary(m_sens))
sink()

cat("\n✅ PARTIE 5 terminée : VIF (13), tables influence (14-15), sensibilité (16-17), figure Cook (09)\n")

############################################################
## RÉSUMÉ FINAL DU SCRIPT + LISTE DES FICHIERS GÉNÉRÉS
############################################################

sink("outputs/RESUME_PROJET_GROUPE9.txt")

cat("\n================= RÉSUMÉ (GROUPE N°9) =================\n")

cat("\n1) Initialisation\n")
cat("   - Nettoyage de la session, création des dossiers outputs/\n")

cat("\n2) Chargement des données\n")
cat("   - Base utilisée : MplsDemo (carData)\n")

cat("\n3) Audit qualité\n")
cat("   - Vérification : dimensions, types, résumé, NA, doublons, plages, proportions\n")
cat("   - Sortie : outputs/MplsDemo_data_audit.txt\n")

cat("\n4) EDA (analyse descriptive)\n")
cat("   - Tables : descriptifs, corrélations, top 10\n")
cat("   - Figures : histogrammes, boxplots, scatterplots + droites\n")

cat("\n5) Modélisation\n")
cat("   - Régressions simples + modèle multiple (hhIncome)\n")
cat("   - Diagnostics du modèle\n")

cat("\n6) Contrôles (si présents dans le script)\n")
cat("   - Points influents, VIF, sensibilité du modèle\n")

cat("\n================= STRUCTURE DU PROJET =================\n")
cat("projet/\n")
cat("  ├─ scripts/   (scripts .R)\n")
cat("  ├─ data/      (données si besoin)\n")
cat("  ├─ rapport/   (rédaction)\n")
cat("  └─ outputs/\n")
cat("      ├─ figures/ (images .png générées)\n")
cat("      └─ tables/  (csv/txt générés)\n")

cat("\n================= FICHIERS GÉNÉRÉS =================\n")

if (dir.exists("outputs/figures")) {
  figs <- list.files("outputs/figures")
  cat("\n- outputs/figures/ : ", length(figs), " fichier(s)\n", sep = "")
  if (length(figs) > 0) print(figs)
} else {
  cat("\n- outputs/figures/ : dossier introuvable\n")
}

if (dir.exists("outputs/tables")) {
  tabs <- list.files("outputs/tables")
  cat("\n- outputs/tables/ : ", length(tabs), " fichier(s)\n", sep = "")
  if (length(tabs) > 0) print(tabs)
} else {
  cat("\n- outputs/tables/ : dossier introuvable\n")
}

if (file.exists("outputs/MplsDemo_data_audit.txt")) {
  cat("\n- Audit : outputs/MplsDemo_data_audit.txt (OK)\n")
} else {
  cat("\n- Audit : outputs/MplsDemo_data_audit.txt (non trouvé)\n")
}

cat("\n✅ Fin du script : résumé généré.\n")
sink()

cat("\n✅ Résumé enregistré dans : outputs/RESUME_PROJET_GROUPE9.txt\n")

# ---------------------------------------------------------------------------
# Note to the reader (Instructor):
# Most of the outputs produced by this script are saved automatically in the
# "outputs/" folder to keep the console clean. If you are short on time, the
# key results can be viewed quickly here:
#   • outputs/figures/  → all generated graphs (.png)
#   • outputs/tables/   → exported tables and model summaries (.csv / .txt)
# In particular, the file "outputs/RESUME_PROJET_GROUPE9.txt" provides a short
# overview of what was done and lists the main generated files.
# Thank you for taking a quick look.
# ---------------------------------------------------------------------------
