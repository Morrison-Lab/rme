# Report nested function calls on the lines that a pull request adds.
# Run it on a merge commit whose first parent is the base branch,
# as actions/checkout gives for a pull_request event.
# To try it on a branch: LINT_BASE=origin/main Rscript <this file>

git_lines <- function(args) {
  out <- system2("git", args, stdout = TRUE)
  exit_status <- attr(out, "status")
  failed <- !is.null(exit_status)
  if (failed) {
    command <- paste(args, collapse = " ")
    stop("This command failed: git ", command)
  }
  out
}

base_branch <- Sys.getenv("LINT_BASE", unset = "HEAD^1")
merge_base_args <- c("merge-base", base_branch, "HEAD")
lint_base <- shQuote(merge_base_args) |> git_lines()

# Line numbers, in the new version of `path`, of the lines the diff adds.
added_lines <- function(path) {
  diff_args <- c("diff", "--unified=0", lint_base, "HEAD", "--", path)
  hunks <- shQuote(diff_args) |>
    git_lines() |>
    grep(pattern = "^@@ ", value = TRUE)
  n_hunks <- length(hunks)
  new_side <- sub("^@@ [^+]*\\+([0-9,]+) @@.*$", "\\1", hunks)
  first <- sub(",.*$", "", new_side) |> as.integer()
  has_count <- grepl(",", new_side, fixed = TRUE)
  # A hunk that gives no count adds one line.
  count <- rep_len(1L, length.out = n_hunks)
  count[has_count] <- sub("^.*,", "", new_side[has_count]) |> as.integer()
  Map(seq, from = first, length.out = count) |> unlist()
}

nested_call_lints <- function(path) {
  new_lines <- added_lines(path)
  linter <- lms::nested_call_linter()
  all_lints <- lintr::lint(path, linters = linter, parse_settings = FALSE)
  Filter(
    \(x) x$linter == "nested_call_linter" && x$line_number %in% new_lines,
    all_lints
  )
}

changed_files <-
  c("diff", "--name-only", "--diff-filter=d", lint_base, "HEAD") |>
  git_lines() |>
  grep(pattern = "[.]([Rr]|[Rr]md|[Qq]md)$", value = TRUE) |>
  grep(pattern = "^(renv|_extensions)/", value = TRUE, invert = TRUE)

lints <- lapply(changed_files, nested_call_lints) |>
  do.call(what = c)
n_files <- length(changed_files)
n_lints <- length(lints)
message(
  "Files checked: ", n_files,
  "; nested calls on new or changed lines: ", n_lints
)
found_some <- n_lints > 0
if (found_some) {
  structure(lints, class = "lints") |> print()
  quit(status = 1)
}
