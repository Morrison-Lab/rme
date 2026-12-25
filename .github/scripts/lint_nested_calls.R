# Report nested function calls on the lines that a pull request adds.
# Run it on a merge commit whose first parent is the base branch,
# as actions/checkout gives for a pull_request event.
# To try it on a branch: LINT_BASE=origin/main Rscript <this file>
#
# A call is reported on the line where the inner call starts.
# So a new outer call wrapped around an unchanged line is not found.

# A model in the BUGS language, which R can't parse.
not_r_code <- "inst/extdata/stroke.bugs.R"

git_lines <- function(args) {
  quoted_args <- shQuote(args)
  out <- system2("git", quoted_args, stdout = TRUE)
  exit_status <- attr(out, "status")
  failed <- !is.null(exit_status)
  if (failed) {
    command <- paste(args, collapse = " ")
    stop("This command failed: git ", command)
  }
  out
}

# Line numbers, in the new version of a file, of the lines that hunks add.
added_lines <- function(hunks) {
  n_hunks <- length(hunks)
  new_side <- sub("^@@ [^+]*\\+([0-9,]+) @@.*$", "\\1", hunks)
  first <- sub(",.*$", "", new_side) |> as.integer()
  has_count <- grepl(",", new_side, fixed = TRUE)
  # A hunk that gives no count adds one line.
  count <- rep_len(1L, length.out = n_hunks)
  count[has_count] <- sub("^.*,", "", new_side[has_count]) |> as.integer()
  Map(seq, from = first, length.out = count) |> unlist()
}

# The added line numbers of each changed file, as a list named by path.
# One diff of everything lets git recognize renamed files.
changed_lines <- function(base) {
  diff_args <- c(
    "-c", "core.quotePath=false", "diff", "--unified=0", "--find-renames",
    "--diff-filter=d", "--no-color", "--no-ext-diff",
    "--src-prefix=a/", "--dst-prefix=b/", base, "HEAD"
  )
  diff_lines <- git_lines(diff_args)
  is_path <- startsWith(diff_lines, "+++ b/")
  is_hunk <- startsWith(diff_lines, "@@ ")
  paths <- sub("^\\+\\+\\+ b/", "", diff_lines[is_path])
  # git ends a path that holds a space with a tab
  paths <- sub("\t$", "", paths)
  path_index <- cumsum(is_path)[is_hunk]
  hunk_paths <- paths[path_index]
  split(diff_lines[is_hunk], hunk_paths) |> lapply(added_lines)
}

nested_call_lints <- function(path, new_lines) {
  linter <- lms::nested_call_linter()
  all_lints <- lintr::lint(path, linters = linter, parse_settings = FALSE)
  # lintr reports code that it can't parse as a lint named "error"
  Filter(
    \(x) x$linter == "error" || x$line_number %in% new_lines,
    all_lints
  )
}

base_branch <- Sys.getenv("LINT_BASE", unset = "HEAD^1")
merge_base_args <- c("merge-base", base_branch, "HEAD")
lint_base <- git_lines(merge_base_args)

changed <- changed_lines(lint_base)
all_paths <- names(changed)
is_r_file <- grepl("[.]([Rr]|[Rr]md|[Qq]md)$", all_paths)
is_vendored <- grepl("^(renv|_extensions)/", all_paths)
is_exempt <- all_paths %in% not_r_code
to_lint <- changed[is_r_file & !is_vendored & !is_exempt]
lint_paths <- names(to_lint)

lints <- Map(nested_call_lints, lint_paths, to_lint) |>
  unname() |>
  do.call(what = c)
n_files <- length(lint_paths)
n_lints <- length(lints)
message(
  "Files checked: ", n_files,
  "; nested calls on new or changed lines, or parse errors: ", n_lints
)
found_some <- n_lints > 0
if (found_some) {
  structure(lints, class = "lints") |> print()
  quit(status = 1)
}
