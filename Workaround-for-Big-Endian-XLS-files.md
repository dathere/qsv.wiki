As discussed in issue [#609](https://github.com/jqnatividad/qsv/issues/609#issue-1460593912), the CPAN module `Spreadsheet::WriteExcel` does not generate the usual Little Endian XLS file which Excel produces. There may be other tools doing same.

That causes an issue for `qsv search` among others. 

The quick workaround is to pipe through `tr -d '\000'`.

For Perl scripts the definitive workaround is to use `Excel::Writer::XLSX` from the same author which is plug in compatible and requires very little modification of the Perl code (search and replace). 

