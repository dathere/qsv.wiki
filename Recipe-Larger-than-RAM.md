# Recipe: Larger-than-RAM CSV

**Tier:** [Advanced](Tier-Legend)
**Status:** Coming in **Phase C** of the wiki expansion — see the [plan](Home#contributing-to-this-wiki).

Process a 16 GB / 27M-row NYC 311 export end-to-end without loading it into memory: `index → extsort → sqlp lazy → extdedup` plus jemalloc tuning.

This page is a stub. While we build it out, please:

- Check the [README's command catalog](https://github.com/dathere/qsv/blob/master/README.md#available-commands)
- Browse [per-command help in /docs/help/](https://github.com/dathere/qsv/tree/master/docs/help)
- Open a [Discussion](https://github.com/dathere/qsv/discussions) if you want this page prioritized

## See also

- [Home](Home)
- [Getting Started](Getting-Started)
- [Command Reference (index)](Command-Reference)
- [Cookbook](Cookbook)
