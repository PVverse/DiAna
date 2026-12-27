# Install the RStudio snippets of DiAna

Adds the snippets included in DiAna to your RStudio R snippets. It works
offline. After running it, write `new_FAERS_project` in an R script and
RStudio completes it with the structure of a new project.

## Usage

``` r
snippets_install()
```

## Value

Invisibly, the path of the updated snippets file. This function is
called for its side effects, which include installing RStudio snippets.

## Details

The snippets are merged into your existing R snippets file: snippets
with the same name are replaced, all the others are kept. The function
asks before changing the file, and runs only in interactive sessions.

## Examples

``` r
if (FALSE) { # \dontrun{
# This example modifies the RStudio snippets of the user, after asking.
# It should not be run at the check.
snippets_install()
} # }
```
