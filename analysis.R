# WE CHECKED ANYWAY. | Case 001 | NLSY97, rounds 1-21
# In RStudio open this file, click Source, then select the original unextracted ZIP.
# No packages or working-directory changes required. No uploads or network calls.
# Outputs are written next to the ZIP. Keep the cache private.
zip_path <- normalizePath(if (nzchar(Sys.getenv("CASE001_ZIP"))) Sys.getenv("CASE001_ZIP") else file.choose(), winslash="/", mustWork=TRUE)
out <- file.path(dirname(zip_path), "Case001_results")
dir.create(out, showWarnings=FALSE)
stopifnot(dir.exists(out))
path <- function(x) file.path(out,x)
fields <- c(id="R0000100", sex="R0536300", year="R0536402",
            strata="R1489700", psu="R1489800", score="R9829600",
            ft09="T4494600", in09="T4494700", ft10="T6141700", in10="T6141800",
            ft11="T7635600", in11="T7635700", grade21="U4949600", grade="U6356300",
            wage="U7150400", job1="U6358000", wt="U6365400",
            setNames(sprintf("E00242%02d",1:53),paste0("week",1:53)))
# Stream numeric rows from this specific release. The CSV has quoted headers,
# no embedded commas in data rows and far too many columns to load in full.
extract <- function(z) {
  member <- "nlsy97_all_1997-2023.csv"
  con <- unz(z,member,open="rb")
  on.exit(close(con))
  # Buffer the compressed stream so Windows need not extract an 8 GB file.
  pending <- raw(0)
  next_lines <- function(){
    x <- c(pending, readBin(con,"raw",n=4194304L))
    ends <- which(x==as.raw(10))
    if(!length(ends)){
      # This release has no newline after the last respondent.
      if(!length(x)) return(character())
      pending <<- raw(0)
      return(rawToChar(x))
    }
    last <- tail(ends,1)
    pending <<- if(last<length(x)) x[(last+1L):length(x)] else raw(0)
    strsplit(rawToChar(x[seq_len(last)]),"\n",fixed=TRUE,useBytes=TRUE)[[1]]
  }
  batch <- next_lines()
  header <- strsplit(gsub('"','',batch[1]),",",fixed=TRUE)[[1]]
  j <- match(fields,header)
  if(anyNA(j)) stop("Missing columns: ",paste(fields[is.na(j)],collapse=", "))
  ans <- matrix(NA_real_,8984,length(j),dimnames=list(NULL,names(fields)))
  pos <- 2L
  for (i in seq_len(nrow(ans))) {
    if(pos>length(batch)) {batch <- next_lines(); pos <- 1L}
    s <- if(length(batch)) batch[pos] else character()
    pos <- pos+1L
    if(!length(s)) stop("ZIP stream ended early at row ",i,". Use the complete original archive.")
    Encoding(s) <- "bytes"
    delim <- c(0L,which(charToRaw(s)==as.raw(44)),nchar(s,type="bytes")+1L)
    if(length(delim)!=length(header)+1L) stop("Unexpected column count at row ",i)
    ans[i,] <- as.numeric(substring(s,delim[j]+1L,delim[j+1L]-1L))
    if(i %% 500 == 0 || i==1) message("Reading respondent ",i," / 8984")
  }
  stopifnot(pos>length(batch), !length(next_lines()), !length(pending), !anyNA(ans), !anyDuplicated(ans[,"id"]))
  as.data.frame(ans)
}
cache <- path("PRIVATE_extract.rds")
key <- list(fields=fields, size=file.info(zip_path)$size, modified=file.mtime(zip_path))
saved <- if(file.exists(cache)) readRDS(cache) else NULL
if(identical(saved$key,key)) {
  raw <- saved$data
} else {
  message("Reading the original archive. First run may take several minutes.")
  raw <- extract(zip_path)
  saveRDS(list(key=key,data=raw),cache)
}

# 1 | Clean. Each row is one respondent. Never turn negative codes into zeros.
inches <- function(f,i) ifelse(f>0 & i>=0 & i<12,12*f+i,NA_real_)
histories <- with(raw,cbind(h09=inches(ft09,in09),h10=inches(ft10,in10),h11=inches(ft11,in11)))
ht <- histories[,"h11"]
paid <- raw$wage>0
paired <- paid & !is.na(ht)
screen <- paired & ht>=48 & ht<=84
grade_num <- function(x) ifelse(x %in% 0:20,x,NA_real_) # 95 = ungraded
# Retain a sensitivity measure based on at least two reports.
med <- apply(histories,1,function(x) if(sum(!is.na(x))>=2) median(x,na.rm=TRUE) else NA_real_)
# This release contains 53 weekly civilian work records. Skips are ambiguous.
# Restrict the hours check to people with hours in every week. Never annualise these.
weeks <- as.matrix(raw[paste0("week",1:53)])
hours <- ifelse(rowSums(weeks>0 & weeks<=168)==53,rowMeans(weeks),NA_real_)
d <- data.frame(cm=ht*2.54,h=(ht*2.54-170)/5,sex=factor(raw$sex,1:2,c("Men","Women")),
                cohort=factor(raw$year),earn=raw$wage,grade=grade_num(raw$grade),
                prior_grade=grade_num(raw$grade21),asvab=ifelse(raw$score>=0,raw$score/1000,NA),
                hours=hours,job=ifelse(raw$job1>0,raw$job1/100,NA_real_),
                w=raw$wt/100,stratum=raw$strata,psu=raw$psu)
main <- d[screen,]
common <- subset(main,!is.na(grade))
test <- subset(common,!is.na(asvab))
steady <- subset(main,!is.na(hours))
job <- subset(main,!is.na(job))
audit <- data.frame(step=c("Original","Positive annual earnings","Height components available",
  "48 to 84 inches (primary)","Numeric education (0-20)","Education and ASVAB",
  "Primary with all weeks observed (parallel)","Primary with positive job 01 pay (parallel)"),
  n=c(nrow(d),sum(paid),sum(paired),nrow(main),nrow(common),nrow(test),nrow(steady),nrow(job)))
stopifnot(all(audit$n[1:5]==c(8984,5159,4726,4723,4674)),all(main$w>0),
          !anyNA(main[c("sex","cohort","earn","h")]))
csv <- function(x,name) write.csv(x,path(paste0(name,".csv")),row.names=FALSE,na="")
csv(audit,"01_sample")
csv(data.frame(name=names(fields),column=unname(fields)),"00_dictionary")
# The salary distribution is skewed. Show mean, median, spread and raw correlations.
describe <- function(x) data.frame(n=nrow(x),height_mean=mean(x$cm),height_sd=sd(x$cm),
  earnings_mean=mean(x$earn),earnings_median=median(x$earn),p25=unname(quantile(x$earn,.25)),
  p75=unname(quantile(x$earn,.75)),pearson=cor(x$cm,x$earn),
  spearman=cor(x$cm,x$earn,method="spearman"))
desc <- do.call(rbind,lapply(c(list(All=main),split(main,main$sex)),describe))
csv(data.frame(group=rownames(desc),desc),"02_descriptive")

# 2 | OLS. h measures five-centimetre steps centred at 170 cm.
# HC3 inflates each squared residual by 1/(1-leverage)^2 before the sandwich.
# For the weighted sensitivity use paired PSU totals within the survey strata.
fit <- function(dat,formula,weighted=FALSE){
  m <- if(weighted) lm(formula,dat,weights=w,na.action=na.fail) else lm(formula,dat,na.action=na.fail)
  X <- model.matrix(m)
  ww <- if(weighted) dat$w else rep(1,nrow(X))
  bread <- solve(crossprod(X,ww*X))
  if(weighted){
    stopifnot(all(dat$psu %in% 1:2))
    # With two PSUs per stratum the variance contribution is the outer
    # product of the difference in score totals. Off-domain scores are zero.
    S <- rowsum(X*(ww*resid(m)*ifelse(dat$psu==1,1,-1)),dat$stratum)
    df <- nrow(S)
  } else {
    S <- X*as.numeric(resid(m)/(1-hatvalues(m)))
    df <- df.residual(m)
  }
  list(m=m,V=bread%*%crossprod(S)%*%bread,df=df,weighted=weighted)
}
# A contrast may sum coefficients, e.g. women's slope = men's slope + interaction.
effect <- function(f,label,terms="h",scale="percent"){
  b <- coef(f$m)
  stopifnot(all(terms %in% names(b)))
  L <- as.numeric(names(b) %in% terms)
  est <- sum(b*L)
  se <- sqrt(drop(t(L)%*%f$V%*%L))
  v <- est+c(0,-1,1)*qt(.975,f$df)*se
  if(scale=="percent") v <- 100*expm1(v)
  data.frame(model=label,n=nobs(f$m),unit=scale,estimate=v[1],low95=v[2],high95=v[3],
    p=2*pt(-abs(est/se),f$df),coefficient=est,se=se,
    inference=if(f$weighted) "Strata + paired PSU" else "HC3",
    formula=paste(deparse(formula(f$m)),collapse=" "))
}
base <- log(earn) ~ h + sex + cohort
edu <- update(base,. ~ . + grade)
rawfit <- fit(main,log(earn) ~ h)
primary <- fit(main,base)
inter <- fit(main,log(earn) ~ h*sex + cohort)
quad <- fit(main,update(base,. ~ . + I(h^2)))
results <- rbind(
 effect(rawfit,"Raw"),
 effect(fit(main,log(earn) ~ h + sex),"Sex"),
 effect(primary,"Primary"),
 effect(fit(common,log(earn) ~ h),"Common raw"),
 effect(fit(common,base),"Common baseline"),
 effect(fit(common,edu),"Common plus education"),
 effect(fit(test,edu),"Score subset baseline"),
 effect(fit(test,update(edu,. ~ . + asvab)),"Score subset plus ASVAB"),
 effect(inter,"Men"),
 effect(inter,"Women",c("h","h:sexWomen")),
 effect(inter,"Women minus men (log slopes)","h:sexWomen","log points"),
 effect(quad,"Curvature","I(h^2)","log quadratic coefficient"))
csv(results,"03_models")
# 3 | Checks. Each pair uses identical respondents before and after the control.
prior <- subset(main,!is.na(prior_grade))
alt <- d[paired & !is.na(med),]
alt$h <- (med[paired & !is.na(med)]*2.54-170)/5
trim <- subset(main,earn>=quantile(main$earn,.01) & earn<=quantile(main$earn,.99))
checks <- rbind(
 effect(fit(d[paired,],base),"All reported heights"),
 effect(fit(alt,base),"Median of 2-3 adult reports"),
 effect(fit(trim,base),"Exclude outside earnings p1-p99"),
 effect(fit(main,base,TRUE),"Round 21 weighted"),
 effect(fit(prior,base),"Earlier grade subset baseline"),
 effect(fit(prior,update(base,. ~ . + prior_grade)),"With 2021-round grade"),
 effect(fit(steady,base),"Full weeks subset baseline"),
 effect(fit(steady,update(base,. ~ . + log(hours))),"Plus mean weekly hours"),
 effect(fit(job,base),"Job subset annual earnings"),
 effect(fit(job,log(job) ~ h + sex + cohort),"Job 01 hourly pay (different timing)"),
 effect(fit(main,earn ~ h + sex + cohort),"Arithmetic dollar model","h","USD"))
csv(checks,"04_checks")
print(audit,row.names=FALSE)
print(round(desc,3))
display <- function(x) print(data.frame(x[1:3],round(x[4:7],4)),row.names=FALSE)
display(results)
display(checks)

# 4 | Exploratory asymmetry. Compare slopes below and above the sex-specific
# mean. The knot is estimated from this sample and treated as fixed here.
piece <- main
piece$x <- with(piece,h-ave(h,sex,FUN=mean))
piece$above <- pmax(piece$x,0)
broken <- fit(piece,log(earn) ~ x + above + sex + cohort)
asym <- rbind(effect(broken,"Below group mean","x"),
              effect(broken,"Above group mean",c("x","above")),
              effect(broken,"Change above mean","above","log points"))
csv(asym,"05_asymmetry")
# Full coefficients for checking the models and replicating the main findings.
table_for <- function(f,label){
  m <- f$m
  data.frame(model=label,term=names(coef(m)),beta=unname(coef(m)),
             robust_se=sqrt(diag(f$V)),n=nobs(m),r_squared=summary(m)$r.squared)
}
full <- rbind(table_for(rawfit,"Raw"),table_for(primary,"Primary"),
              table_for(inter,"Interaction"),table_for(quad,"Quadratic"),
              table_for(broken,"Piecewise"),table_for(fit(common,edu),"Education"),
              table_for(fit(test,update(edu,. ~ . + asvab)),"ASVAB"))
csv(full,"06_coefficients")

# 5 | Figures. Only aggregate values are plotted.
ink <- "#172E42"
teal <- "#00796E"
orange <- "#B74627"
draw <- function(){
  pdf(path("07_figures.pdf"),width=10,height=6.4,useDingbats=FALSE)
  on.exit(dev.off())
  par(mar=c(6,11,4.5,6),col.axis=ink,col.main=ink,fg=ink,las=1)
  rows <- results[c(1,2,3,5,6,7,8,9,10),]
  labels <- c("Raw","Plus sex","Plus birth year","Grade sample","Plus grade",
              "Test sample + grade","Plus test score","Men","Women")
  y <- c(11,10,9,7.5,6.5,5,4,2.5,1.5)
  col <- c(orange,ink,teal,ink,teal,ink,teal,ink,ink)
  rg <- range(c(0,rows$low95,rows$high95))
  plot(NA,xlim=rg,ylim=c(.7,11.6),yaxt="n",ylab="",bty="n",
       xlab="Difference in geometric mean earnings per 5 cm (%)",
       main="Height and 2022 earnings  |  US NLSY97",cex.main=1.35)
  abline(v=0,lty=2,col="grey50")
  axis(2,y,labels,tick=FALSE,cex.axis=.86)
  segments(rows$low95,y,rows$high95,y,col=col,lwd=2)
  points(rows$estimate,y,pch=19,col=col,cex=1.25)
  text(par("usr")[2],y,sprintf("%+.1f%%",rows$estimate),pos=4,xpd=NA,col=col)
  mtext("95% HC3 intervals  /  Men and women come from one interaction model.",1,4.4,cex=.8)
  par(mar=c(5,5,4.5,2))
  groups <- c(list(All=main),split(main,main$sex))
  medians <- lapply(groups,function(z){
    bin <- 5*floor(z$cm/5)+2.5
    a <- aggregate(z$earn,list(cm=bin),median)
    a$n <- as.vector(table(bin))
    a[a$n>=30,]
  })
  cols <- c(ink,teal,orange)
  plot(NA,xlim=range(unlist(lapply(medians,"[[","cm"))),ylim=c(min(unlist(lapply(medians,"[[","x"))),1.1*max(unlist(lapply(medians,"[[","x"))))/1000,
       xlab="Height bin midpoint (cm)",ylab="",main="Median annual earnings by height",bty="l")
  mtext("USD (thousands)",2,3,las=0)
  for(i in 1:3) lines(medians[[i]]$cm,medians[[i]]$x/1000,type="b",col=cols[i],pch=15+i,lwd=2)
  legend("topleft",names(groups),pch=16:18,col=cols,lwd=2,bty="n",horiz=TRUE,cex=.85)
  mtext("Unadjusted medians in 5 cm bins with at least 30 respondents. These differ from the regression estimates.",1,3.4,cex=.79)
}
draw()
# 6 | Plain-language output. A non-significant estimate is not proof of no link.
line <- function(row) sprintf("%s (n = %s): %+.2f%% per 5 cm, 95%% CI [%+.2f%%, %+.2f%%].",
  row$model,row$n,row$estimate,row$low95,row$high95)
summary_text <- c("WE CHECKED ANYWAY.   /   CASE 001   /   US NLSY97",
  "Do taller people earn more?  |  2022 gross wages, salaries, commissions and tips",
  "",line(results[1,]),line(results[3,]),
  "The primary comparison holds sex and birth year fixed.",
  "Percentages describe fitted geometric means among positive earners.",
  "A 5 cm gap is about 1.97 inches. No causal interpretation is justified.",
  "", "SAME-SAMPLE COMPARISONS",line(results[5:8,]),
  "The score is an age-adjusted ASVAB math/verbal percentile, not an IQ measure.",
  "Grade is recorded in the 2023 round and may postdate earnings.",
  "", "EXPLORATORY",line(results[9:10,]),
  sprintf("Test of equal slopes by sex: p = %.4f. Curvature: p = %.4f. Change at group mean: p = %.4f.",
          results$p[11],results$p[12],asym$p[3]),
  "Compare slopes with the interaction test. Exploratory p-values are unadjusted for multiple testing.",
  "", "SENSITIVITY CHECKS",line(checks[1:10,]),
  "Hours analysis requires positive civilian hours <=168 in all 53 week fields.",
  "Job 01 pay can refer to the interview, job end or start. It is not necessarily 2022 pay.",
  "Round 21 weights do not fully correct for missing earlier heights.",
  "", "LIMITS",
  "US cohort born 1980-84. Unweighted main models. Height self-reported in the 2011 round.",
  "Selection, attrition, top-coding, reporting errors and unobserved background may affect results.",
  "These data cannot establish discrimination, a causal return to height or a worldwide relationship.",
  "Source: US Bureau of Labor Statistics, NLSY97 1997-2023 public release.",
  "https://www.nlsinfo.org/content/access-data-investigator/accessing-data-cohorts")
writeLines(summary_text,path("READ_ME_FIRST.txt"))
writeLines(capture.output(sessionInfo()),path("session.txt"))
cat("\n",paste(summary_text[1:7],collapse="\n"),"\nResults saved in ",out,"\n",sep="")

# 7 | Compare all four models on exactly the same people.
fixed <- rbind(effect(fit(test,log(earn) ~ h),"Raw"),
               effect(fit(test,base),"Sex and birth year"),
               effect(fit(test,edu),"Also education"),
               effect(fit(test,update(edu,. ~ . + asvab)),"Also ASVAB"))
csv(fixed,"08_fixed_sample")
# Post hoc checks. Keep the primary sex-specific means as reference points.
grid <- list()
for (offset in c(-2.54,0,2.54)) {
  z <- piece
  z$above <- pmax(0,z$x-offset/5)
  for (sample_type in c("available","fixed")) {
    for (form in list(log(earn)~x+above+sex+cohort,
                      log(earn)~x+above+sex+cohort+grade,
                      log(earn)~x+above+sex+cohort+grade+asvab)) {
      ok <- complete.cases(z[all.vars(form)])
      if(sample_type=="fixed") ok <- ok & complete.cases(z[c("grade","asvab")])
      model <- fit(z[ok,],form)
      rows <- rbind(effect(model,"Below","x"),effect(model,"Above",c("x","above")),
                    effect(model,"Slope difference","above","log points"))
      grid[[length(grid)+1]] <- data.frame(offset_cm=offset,sample_type,rows)
    }
  }
}
csv(do.call(rbind,grid),"09_thresholds")
stopifnot(all(fixed$n==3872),abs(results$estimate[3]-3.8611)<.0001,
          abs(asym$p[3]-.048814094)<1e-6,nrow(do.call(rbind,grid))==54)
message("Fixed-sample and threshold checks passed.")
