# Partials

Shared nav and footer, included by every page.

## How they are included

Static pages (`.html`) use an IIS SSI include directive:

```html
<!--#include virtual="/partials/nav.html" -->
<!--#include virtual="/partials/footer.html" -->
```

`virtual=` is resolved against the web root, so `partials/` must sit next to
the `.html` files in `httpdocs`.

`catalog-rate.php` uses a PHP include instead, because IIS does not reprocess
a PHP response for SSI:

```php
<?php include __DIR__ . '/partials/nav.html'; ?>
<?php include __DIR__ . '/partials/footer.html'; ?>
```

## Rules for editing these files

1. **Do not put SSI directives in a partial.** `catalog-rate.php` includes the
   same file through PHP, where any `<!--#...` directive is not evaluated and
   would be printed to the visitor as literal text.
2. **Do not write the literal directive marker inside a comment** in a partial
   either. IIS evaluates it even inside a comment, which breaks the comment
   and can pull the partial into itself.
3. **The copyright year is plain text** (`2026`). IIS SSI has no date
   formatting (`#config` / `#set` are not supported), so the year is edited
   by hand here, once a year.
4. **Anchor links are root-relative** (`/#home`, `/#services`, `/#store`,
   `/#ContactUs`) so the same partial works from every page, including the
   homepage, without reloading it.

## Deployment order

Upload `partials/` **before** the pages that include it. A missing include
makes IIS return HTTP 500.15 and the page goes down.
