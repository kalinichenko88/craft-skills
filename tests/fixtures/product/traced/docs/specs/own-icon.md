# The brands' own icons, saved once

**Verdict:** do it
**Why:** 76 of 1000 brands show the icon service's placeholder, and 7 of
them have a usable icon on their own site (`own` is `yes` in
`data/brands.csv`). A person saves the 7 files once, so a page view sends no
new request to another site.

`/logo` answers with the saved icon of a brand that has one in `data/icons/`.
Every other brand goes to the icon service, as before: the other 69 keep the
placeholder, because their sites have no usable icon.
