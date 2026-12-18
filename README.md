# Boulder Code&&Coffee

The source of [boulder.coden.coffee](https://boulder.coden.coffee), the website
of Boulder Code&&Coffee, a developer co-working and networking group. It is a
[Jekyll](https://jekyllrb.com) site published with GitHub Pages. Terms used in
the site are defined in [GLOSSARY.md](GLOSSARY.md).

## Run it locally

You need the Ruby version in `.ruby-version`.

```sh
bundle install
bundle exec jekyll serve
```

Then open <http://localhost:4000>. `bundle exec jekyll build` writes the site to
`_site`.

## Check your changes

```sh
bundle exec jekyll build --strict_front_matter
bundle exec htmlproofer ./_site --disable-external --no-enforce-https
script/check-urls _site
```

The first command builds the site and fails on malformed front matter. The
second checks internal links, images and scripts. The third checks that every
URL that works on the live site is still built and that the retired ones are
not. CI runs all three on every pull request.

## How it is organized

- `_layouts/` and `_includes/` hold the page templates.
- `assets/css/main.css` is the only stylesheet. It is plain CSS, and the site
  ships no JavaScript.
- `_data/navigation.yml` lists the links in the top navigation.
- `_posts/` holds the news posts, named `YYYY-MM-DD-title.markdown`. A post
  needs `layout: post` and a `title` in its front matter.
- `index.html`, `about/`, `when/` and `coc/` are the pages.
- `_config.yml` holds the site settings, including the canonical URL.

## How it deploys

The workflow in `.github/workflows/pages.yml` builds and checks the site. A
pull request only builds and checks. A push to `master` also publishes the
site through GitHub Pages, so the repository's Pages source must be set to
"GitHub Actions". The custom domain is set in the repository's Pages settings.

## Credits

The visual design follows the [So Simple](https://github.com/mmistakes/so-simple-theme)
theme by Michael Rose. The theme's MIT license is kept in `LICENSE`.
