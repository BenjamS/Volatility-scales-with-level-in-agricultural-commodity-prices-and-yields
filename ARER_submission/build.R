# Rscript --vanilla ARER_submission/build.R NEW_DIRECTORY [--recompute]
# Every render takes place in its own new directory, including Quarto intermediates.
args <- commandArgs(trailingOnly = TRUE)
if (!(length(args) %in% 1:2) || !nzchar(args[1]) ||
    (length(args) == 2 && args[2] != "--recompute"))
  stop("Supply a new output directory and optionally --recompute.")
script <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1])
src <- dirname(normalizePath(script, mustWork = TRUE))
out <- args[1]
if (file.exists(out) || !dir.create(out, showWarnings = FALSE))
  stop("Choose a new directory with an existing parent. No files replaced.")
out <- normalizePath(out)
source_files <- c("arer.qmd", "references.bib", "title.tex", "arer.csl")
stopifnot(all(file.copy(file.path(src, source_files), out, overwrite = FALSE)))
assets <- file.path(out, "figures")
if (length(args) == 2) {
  source(file.path(src, "analysis.R"))
  source(file.path(src, "figures.R"))
  analyse(file.path(dirname(src), "Data"), assets)
  make_figures(assets)
  writeLines(capture.output(sessionInfo()), file.path(assets, "session.txt"))
}
# Stage the PDFs actually referenced by the working manuscript.
lines <- readLines(file.path(out,"arer.qmd"),warn=FALSE)
figures <- sub("^.*\\]\\(([^)]+\\.pdf)\\).*", "\\1", grep("^!\\[.*\\]\\([^)]+\\.pdf\\)",lines,value=TRUE))
for(folder in unique(dirname(figures))) dir.create(file.path(out,folder),recursive=TRUE,showWarnings=FALSE)
stopifnot(all(file.copy(file.path(src,figures),file.path(out,figures),overwrite=FALSE)))

# On Linux the tools bundled with RStudio and TinyTeX may be outside PATH.
if (.Platform$OS.type == "unix") {
  extra <- c("/usr/lib/rstudio/resources/app/bin/quarto/bin",
             Sys.glob(path.expand("~/.TinyTeX/bin/*")))
  Sys.setenv(PATH = paste(c(Sys.getenv("PATH"), extra[dir.exists(extra)]), collapse = ":"))
}
if (!nzchar(Sys.which("quarto")) || !nzchar(Sys.which("pdflatex")))
  stop("Quarto and pdfLaTeX are needed on PATH.")
setwd(out)
Sys.setenv(XDG_CACHE_HOME = file.path(tempdir(), "cache"),
           TEXMFVAR = file.path(tempdir(), "tex-cache"))
status <- system2("quarto", c("render", "arer.qmd", "--to", "pdf"))
if (status != 0 || !file.exists("arer.pdf")) stop("PDF render failed.")
message("Created ", file.path(out, "arer.pdf"))
