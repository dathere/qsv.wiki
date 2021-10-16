## Why create a new, renamed xsv fork?

[xsv](https://github.com/BurntSushi/xsv) has proven to be an indispensable part of our data integration work. We've used it in several projects, large and small, and it has made data-wrangling much easier. We've used a bevy of tools before, both open-source and commercial (mainly [OpenRefine](https://openrefine.org), [Trifacta](https://trifacta.com) née [Data Wrangler](http://vis.stanford.edu/wrangler/), a library of python scripts using pandas, we even [sponsored an open source project](https://github.com/ckan/ckanext-xloader)), and there was nothing that approached the speed and convenience of xsv.

Early 2021, there were several pending PRs we were interested in and features we wanted to contribute ourselves.

As it happens, there was a [maintainership discussion on GitHub](https://github.com/BurntSushi/xsv/issues/267) at the time, where [@BurntSushi](https://github.com/burntsushi) - xsv's creator (of [ripgrep](https://github.com/BurntSushi/ripgrep) [fame](https://about.sourcegraph.com/podcast/andrew-gallant/) and [prolific Rust contributor](https://crates.io/users/BurntSushi?sort=downloads)), suggested that *"if folks want to carry on in a fork, that might be the best path forward. I might request giving the project a different name though, because I do at least intend to at some point breath life back into xsv."*

And that's how qsv came to be. Itch scratched.

## Why the name qsv?

Q stands for Quick(written in [Rust](https://www.rust-lang.org/)), Queries (with [joins](https://github.com/jqnatividad/qsv/blob/master/src/cmd/join.rs#L17) and regular expressions!), Querl (sounds and works like [curl](https://curl.se/)), and Quartiles (check out [stats](https://github.com/jqnatividad/qsv/blob/master/src/cmd/stats.rs#L23)!). qsv can handle large Quantities of data (most of its commands do not need to load the entire CSV into memory and can deal with very large files) and Quickly improve data Quality, leading to a Quantum leap in your productivity!

Also, my middle name is Queaño... :grin:

## Another CLI tool for handling CSVs? There are more robust tools out there!

CSV is a universally supported format. Just about any system can export and import CSVs.

We'll continue to use the right tool for the job and not aim to solve all our data integration problems with the qsv hammer. qsv will primarily serve as **"interoperability duct tape"** - as a "first mile/last mile" connector, massager, cleaner of data.

As any "data scientist/engineer" will tell you, [data-wrangling continues to take an inordinate amount of time](https://www.nytimes.com/2014/08/18/technology/for-big-data-scientists-hurdle-to-insights-is-janitor-work.html), and real-life data pipelines are brittle in nature, as data sources and business requirements inevitably change.

qsv affords you the raw speed and agility to quickly adapt to these ad-hoc changes **on the edges**. The complex transformations, and analytical heavy lifting still happens in your tool of choice.

Loosely-coupled, microservices, call it what you want. It's the composable [Unix Philosophy](https://en.wikipedia.org/wiki/Unix_philosophy) that's been with us since the 70s.

## Wait! Aren't you violating the Unix philosophy by overloading qsv with all these features?
One can argue that but if you look at the source code, qsv is basically composed of subcommands (most of which are less than 100 lines of code) sharing common [CSV](https://crates.io/crates/csv), [Regular Expression](https://crates.io/crates/regex) and [command-line parsing](https://crates.io/crates/docopt) engines (all of which happens to be [written by BurntSushi](https://blog.burntsushi.net/projects/) as well!).

Our ambition for qsv is to be a "[CoreUtils](https://en.wikipedia.org/wiki/GNU_Core_Utilities) of CSVs", with qsv's subcommand analogous to the [coreutils programs](https://en.wikipedia.org/wiki/List_of_GNU_Core_Utilities_commands).

## What are your plans for qsv?

In the public sector, we've worked with a [lot](https://data.boston.gov) [of](https://data.beta.nyc) [jurisdictions](https://data.cnra.ca.gov) with their open data efforts using [CKAN](https://ckan.org), and we've seen how data wrangling is a pervasive problem. We see qsv as an integral part of our data pipelines moving forward that will dramatically lower the barrier to publishing high quality data.

From screening for PII; to slicing data to manageable, logical partitions; to geocoding; to prepping/normalizing time-series data from various IoT vendors; to automatically creating validation schemas and data dictionaries using descriptive statistics - qsv will allow users to compose robust data pipelines with other best-of-breed tools.

In our private sector projects, we also see qsv becoming a useful tool in enterprises standing up [Data Management Systems](https://www.datopian.com/datopian-dms/), as csv is the lingua franca of Data Exchange.

## Is there a roadmap?

qsv hews to xsv's original goals, just changing tenses as we feel xsv has largely achieved these goals, as we move the fork forward.
1. Simple tasks should be easy -> Simple tasks are easy.
2. Performance trade offs should be exposed in the CLI interface -> Performance trade offs are exposed in the CLI interface.
3. Composition should not come at the expense of performance -> Composition does not come at the expense of performance.

As a data engineering company, we'll prioritize features that will make qsv a better fit into composable data pipelines - logging, environment variables, comprehensive test coverage & benchmarks, more robust support of time-series data and integration into the CKAN ecosystem.

Beyond that, there is no formal roadmap right now, but there is a [Project Backlog](https://github.com/jqnatividad/qsv/projects/1) and a [Discussion section](https://github.com/jqnatividad/qsv/discussions) that folks are welcome to contribute to.

After all, qsv started with us pulling in various pending pull requests from the xsv community that happened to align with our requirements.

Shortlisted for the 0.18.0 release that we're looking forward to is [CSV validation with JSON Schemas](https://github.com/jqnatividad/qsv/issues?q=is%3Aopen+is%3Aissue+milestone%3A0.18.0).  Most of these shortlisted features are primarily driven by current projects, as we [scratch itches](https://opensource.com/article/17/4/itch-to-scratch-model-user-problems#:~:text=Basically%2C%20the%20idea%20is%20that,to%20describe%20what%20actually%20happens.).

## Does qsv support other file formats?
Yes. qsv supports [TSV and TAB](https://en.wikipedia.org/wiki/Tab-separated_values) files as well.
Also, the [jsonl](https://github.com/jqnatividad/qsv/blob/master/src/cmd/jsonl.rs#L11) command converts a CSV/TSV/TAB file to the [jsonl](https://jsonlines.org/)/[ndjson](http://ndjson.org/) format.

If your file uses an unconventional delimiter, you can specify it with the `--delimiter` option.

If you want to convert your CSV to JSON and vice-versa, you can use other composable, open source command line tools like [jq and dasel](https://earthly.dev/blog/convert-to-from-json/).

There are other tools that deal with CSVs like [mlr](https://miller.readthedocs.io/en/latest/#) and [csvkit](https://csvkit.readthedocs.io/en/latest/), that complement and overlap with qsv that we also highly recommend.

## I have a qsv recipe I'd like to share.
Feel free to share your recipe in the [Cookbook](https://github.com/jqnatividad/qsv/wiki/Cookbook#cookbook)!

## I have more questions. Where can I find out more?
Go to [General](https://github.com/jqnatividad/qsv/discussions/83) area of the Discussion section and post it there.


