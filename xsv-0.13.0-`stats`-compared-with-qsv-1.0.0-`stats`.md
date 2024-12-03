```bash
% hyperfine 'xsv stats --everything ~/Downloads/NYC_311_SR_2010-2020-sample-1M.csv -o /tmp/xsvstats-everything.csv'
Benchmark 1: xsv stats --everything ~/Downloads/NYC_311_SR_2010-2020-sample-1M.csv -o /tmp/xsvstats-everything.csv
  Time (mean ± σ):      3.246 s ±  0.251 s    [User: 15.675 s, System: 1.192 s]
  Range (min … max):    3.024 s …  3.887 s    10 runs
 
% hyperfine 'qsv stats --everything ~/Downloads/NYC_311_SR_2010-2020-sample-1M.csv -o /tmp/qsvstats-everything.csv'
Benchmark 1: qsv stats --everything ~/Downloads/NYC_311_SR_2010-2020-sample-1M.csv -o /tmp/qsvstats-everything.csv
  Time (mean ± σ):      2.158 s ±  0.181 s    [User: 10.857 s, System: 0.663 s]
  Range (min … max):    1.947 s …  2.469 s    10 runs
 
% hyperfine 'qsv stats --everything --infer-dates ~/Downloads/NYC_311_SR_2010-2020-sample-1M.csv -o /tmp/qsvstats-everything-inferdates.csv'
Benchmark 1: qsv stats --everything --infer-dates ~/Downloads/NYC_311_SR_2010-2020-sample-1M.csv -o /tmp/qsvstats-everything-inferdates.csv
  Time (mean ± σ):      2.801 s ±  0.172 s    [User: 16.112 s, System: 0.753 s]
  Range (min … max):    2.578 s …  3.029 s    10 runs
```

[xsvstats-everything.csv](https://github.com/user-attachments/files/17996364/xsvstats-everything.csv)  

[qsvstats-everything.csv](https://github.com/user-attachments/files/17996371/qsvstats-everything.csv)  

[qsvstats-everything-inferdates.csv](https://github.com/user-attachments/files/17996377/qsvstats-everything-inferdates.csv)


