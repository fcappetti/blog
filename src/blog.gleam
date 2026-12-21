import filepath as fp
import frontmatter
import gleam/int
import gleam/io
import gleam/list
import gleam/option.{type Option, None, Some}
import gleam/string
import gleam/time/calendar
import jot
import lustre/attribute
import lustre/element.{type Element}
import lustre/element/html
import simplifile
import tom

const out_dir = "./out"

const static_dir = "./static"

const blog_dir = "./blog"

type Post {
  Post(slug: String, title: String, date: calendar.Date, contents: String)
}

pub fn main() -> Nil {
  let assert Ok(Nil) = simplifile.delete_all(paths: [out_dir])
  let assert Ok(Nil) = simplifile.copy_directory(at: static_dir, to: out_dir)

  let posts =
    collect_posts()
    |> list.sort(fn(post_a, post_b) {
      calendar.naive_date_compare(post_b.date, post_a.date)
    })

  let assert Ok(Nil) =
    index(posts)
    |> element.to_document_string
    |> template("Francesco Cappetti", _, None, None)
    |> simplifile.write(to: fp.join(out_dir, "index.html"), contents: _)

  list.each(map_neighbors(posts), fn(win) {
    let #(prev, curr, next) = win

    let prev_url = option.map(prev, fn(post) { post.slug <> ".html" })
    let next_url = option.map(next, fn(post) { post.slug <> ".html" })

    template(curr.title, curr.contents, prev_url, next_url)
    |> simplifile.write(to: fp.join(out_dir, curr.slug <> ".html"), contents: _)
  })

  io.println("Build succeeded!")

  Nil
}

fn collect_posts() -> List(Post) {
  let assert Ok(files) = simplifile.get_files(in: blog_dir)

  list.map(files, fn(file) {
    let slug = file |> fp.base_name |> fp.strip_extension

    let assert Ok(raw_data) = simplifile.read(from: file)
    let assert frontmatter.Extracted(
      frontmatter: Some(frontmatter),
      content: djot_contents,
    ) = frontmatter.extract(raw_data)

    let assert Ok(metadata) = tom.parse(frontmatter)
    let assert Ok(title) = tom.get_string(metadata, ["title"])
    let assert Ok(date) = tom.get_date(metadata, ["date"])

    let contents = jot.to_html(djot_contents)

    Post(slug:, title:, date:, contents:)
  })
}

fn template(
  title: String,
  contents: String,
  prev_url: Option(String),
  next_url: Option(String),
) -> String {
  html.html([], [
    html.head([], [
      html.title([], title),
      meta(),
      fonts(),
      katex(),
      theme(),
      style(),
    ]),
    html.body([], [
      header(),
      element.unsafe_raw_html("", "main", [], contents),
      footer(prev_url, next_url),
    ]),
  ])
  |> element.to_document_string
}

fn header() -> Element(_) {
  html.header([], [
    html.a([attribute.href("/")], [html.text("Francesco Cappetti")]),
    element.unsafe_raw_html(
      "",
      "button",
      [attribute.id("theme-toggle")],
      sun_icon <> moon_icon,
    ),
  ])
}

fn footer(prev_url: Option(String), next_url: Option(String)) -> Element(_) {
  html.footer([], [
    case prev_url {
      Some(url) ->
        html.a([attribute.href(url)], [
          element.unsafe_raw_html("", "span", [], prev_icon),
        ])
      None -> element.none()
    },
    html.span([], [html.text("Everything passes.")]),
    case next_url {
      Some(url) ->
        html.a([attribute.href(url)], [
          element.unsafe_raw_html("", "span", [], next_icon),
        ])
      None -> element.none()
    },
  ])
}

fn index(posts: List(Post)) -> Element(_) {
  html.table([attribute.class("post-list")], [
    html.tbody(
      [],
      list.map(posts, fn(post) {
        html.tr([], [
          html.td([attribute.class("post-date")], [
            html.text(format_date(post.date)),
          ]),
          html.td([attribute.class("post-title")], [
            html.a([attribute.href(post.slug <> ".html")], [
              html.text(post.title),
            ]),
          ]),
        ])
      }),
    ),
  ])
}

fn map_neighbors(list: List(a)) -> List(#(Option(a), a, Option(a))) {
  list.append([None, ..list.map(list, Some)], [None])
  |> list.reverse
  |> list.window(by: 3)
  |> list.map(fn(win) {
    let assert [prev, Some(curr), next] = win

    #(prev, curr, next)
  })
}

fn format_date(date: calendar.Date) -> String {
  format_day(date.day)
  <> "/"
  <> format_month(date.month)
  <> "/"
  <> int.to_string(date.year)
}

fn format_day(day: Int) -> String {
  day
  |> int.to_string
  |> string.pad_start(to: 2, with: "0")
}

fn format_month(month: calendar.Month) -> String {
  month
  |> calendar.month_to_int
  |> int.to_string
  |> string.pad_start(to: 2, with: "0")
}

fn meta() -> Element(_) {
  element.fragment([
    html.meta([attribute.charset("utf-8")]),
    html.meta([
      attribute.name("viewport"),
      attribute.content("width=device-width, initial-scale=1"),
    ]),
  ])
}

fn theme() -> Element(_) {
  element.fragment([
    html.script([attribute.src("theme-init.js")], ""),
    html.script(
      [attribute.attribute("defer", ""), attribute.src("theme-toggle.js")],
      "",
    ),
  ])
}

fn fonts() -> Element(_) {
  element.fragment([
    html.link([
      attribute.rel("preconnect"),
      attribute.href("https://fonts.googleapis.com"),
    ]),
    html.link([
      attribute.rel("preconnect"),
      attribute.href("https://fonts.gstatic.com"),
      attribute.crossorigin(""),
    ]),
    html.link([
      attribute.rel("stylesheet"),
      attribute.href(
        "https://fonts.googleapis.com/css2?family=IBM+Plex+Serif:ital,wght@0,100;0,200;0,300;0,400;0,500;0,600;0,700;1,100;1,200;1,300;1,400;1,500;1,600;1,700&family=Source+Code+Pro:ital,wght@0,200..900;1,200..900&display=swap",
      ),
    ]),
  ])
}

fn katex() -> Element(_) {
  element.fragment([
    html.link([
      attribute.rel("stylesheet"),
      attribute.href(
        "https://cdn.jsdelivr.net/npm/katex@0.19.1/dist/katex.min.css",
      ),
      attribute.crossorigin("anonymous"),
    ]),
    html.script(
      [
        attribute.attribute("defer", ""),
        attribute.src(
          "https://cdn.jsdelivr.net/npm/katex@0.19.1/dist/katex.min.js",
        ),
        attribute.crossorigin("anonymous"),
      ],
      "",
    ),
    html.script(
      [
        attribute.attribute("defer", ""),
        attribute.src(
          "https://cdn.jsdelivr.net/npm/katex@0.19.1/dist/contrib/auto-render.min.js",
        ),
        attribute.crossorigin("anonymous"),
        attribute.attribute("onload", "renderMathInElement(document.body);"),
      ],
      "",
    ),
  ])
}

fn style() -> Element(_) {
  html.link([attribute.rel("stylesheet"), attribute.href("style.css")])
}

const sun_icon =
  "<svg id=\"sun-icon\" xmlns=\"http://www.w3.org/2000/svg\" width=\"24\" height=\"24\" viewBox=\"0 0 24 24\" fill=\"none\" stroke=\"currentColor\" stroke-width=\"2\" stroke-linecap=\"round\" stroke-linejoin=\"round\" class=\"lucide lucide-sun preview-icon\"><circle cx=\"12\" cy=\"12\" r=\"4\"/><path d=\"M12 2v2\"/><path d=\"M12 20v2\"/><path d=\"m4.93 4.93 1.41 1.41\"/><path d=\"m17.66 17.66 1.41 1.41\"/><path d=\"M2 12h2\"/><path d=\"M20 12h2\"/><path d=\"m6.34 17.66-1.41 1.41\"/><path d=\"m19.07 4.93-1.41 1.41\"/></svg>"

const moon_icon =
  "<svg id=\"moon-icon\" xmlns=\"http://www.w3.org/2000/svg\" width=\"24\" height=\"24\" viewBox=\"0 0 24 24\" fill=\"none\" stroke=\"currentColor\" stroke-width=\"2\" stroke-linecap=\"round\" stroke-linejoin=\"round\" class=\"lucide lucide-moon preview-icon\"><path d=\"M20.985 12.486a9 9 0 1 1-9.473-9.472c.405-.022.617.46.402.803a6 6 0 0 0 8.268 8.268c.344-.215.825-.004.803.401\"/></svg>"

const next_icon =
  "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"24\" height=\"24\" viewBox=\"0 0 24 24\" fill=\"none\" stroke=\"currentColor\" stroke-width=\"2\" stroke-linecap=\"round\" stroke-linejoin=\"round\" class=\"lucide lucide-arrow-right preview-icon\"><path d=\"M5 12h14\"/><path d=\"m12 5 7 7-7 7\"/></svg>"

const prev_icon =
  "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"24\" height=\"24\" viewBox=\"0 0 24 24\" fill=\"none\" stroke=\"currentColor\" stroke-width=\"2\" stroke-linecap=\"round\" stroke-linejoin=\"round\" class=\"lucide lucide-arrow-left preview-icon\"><path d=\"m12 19-7-7 7-7\"/><path d=\"M19 12H5\"/></svg>"
