## Why create a new, renamed xsv fork?

[xsv](https://github.com/BurntSushi/xsv) has proven to be an indispensable part of our data integration work. We've used it in several projects, large and small, and it has made data-wrangling much easier. We've used a bevy of tools before, both open-source and commercial (mainly [OpenRefine](https://openrefine.org), [Trifacta](https://trifacta.com) née [Data Wrangler](http://vis.stanford.edu/wrangler/), a library of python scripts, we even [sponsored an open source project](https://github.com/ckan/ckanext-xloader)), and there was nothing that approached the speed and convenience of xsv.

Early 2021, there were several pending PRs we were interested in and features we wanted to contribute ourselves.

As it happens, there was a [maintainership discussion on GitHub](https://github.com/BurntSushi/xsv/issues/267) at the time, where [@BurntSushi](https://github.com/burntsushi) - xsv's creator (of [ripgrep](https://github.com/BurntSushi/ripgrep) fame and [prolific Rust contributor](https://crates.io/users/BurntSushi?sort=downloads)), suggested that *"if folks want to carry on in a fork, that might be the best path forward. I might request giving the project a different name though, because I do at least intend to at some point breath life back into xsv."*

And that's how qsv came to be. Itch scratched.

## Why the name qsv?

Q stands for Quick(written in [Rust](https://www.rust-lang.org/)), Queries (with [joins](https://github.com/jqnatividad/qsv/blob/master/src/cmd/join.rs#L17) and regular expressions!), Querl (sounds like [curl](https://curl.se/)), and Quartiles (check out [stats](https://github.com/jqnatividad/qsv/blob/master/src/cmd/stats.rs#L23)!). qsv can handle large Quantities of data (most of its commands do not need to load the entire CSV into memory and can deal with very large files) and Quickly improve data Quality, leading to a Quantum leap in your productivity!

Also, my middle name is Queaño... :grin:

## Why an open-source CLI tool for handling CSVs? There are more robust tools out there.

CSV is a universally supported format. Just about any system can import and export CSVs.

And we will continue to use the right tool for the job, and use qsv primarily as "interoperability duct tape" - as a "first mile/last mile" connector, massager, cleaner of data. As any "data scientist" will tell you, data-wrangling continues to take an inordinate amount of time, and real-life data pipelines are brittle in nature, as data sources and business requirements inevitably change.

qsv affords you the raw speed and agility to quickly adapt to these changes. The analytical heavy lifting still happens downstream in your tool of choice.

## What are your plans for qsv?

We've worked with a lot of jurisdictions with their open data efforts using [CKAN](https://ckan.org), and we've seen how data wrangling is a big problem. We see qsv as an integral part of our data pipelines moving forward that will dramatically lower the barrier to publishing high quality data.

From screening for PII; to slicing data to manageable, logical partitions; to geocoding; to prepping/normalizing data from various IoT vendors; to automatically computing their data dictionaries, qsv can be the "data wrangling duct tape" that will allow them to compose robust data pipelines with other best-of-breed tools.

In the private sector, we also see qsv becoming a vital tool in enterprises standing up [Data Management Systems](https://www.datopian.com/datopian-dms/), as csv is the lingua franca of Data Exchange - spanning the oldest legacy mainframe-based systems, to the latest analytics framework.

## Is there a roadmap?

There is no formal roadmap right now, but there is a Project Backlog that folks are welcome to contribute to.

After all, qsv started with us pulling in various pending pull requests from the xsv community that happened to align with our requirements.  We welcome and look forward to your contributions!

