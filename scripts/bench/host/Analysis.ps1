<#
.SYNOPSIS
    Statistical analysis and two-firmware comparison script for tulip benchmarks (PowerShell 5.1).
.DESCRIPTION
    Computes median, IQR, p90, p95, 10,000-resample bootstrap 95% CI, Mann-Whitney U,
    Wilcoxon signed-rank (when paired), Cliff's delta, Hodges-Lehmann shift, and CI overlap check.
    Excludes WARMUP rows from statistical distribution and explicitly reports fail_count/fail_rate.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)][string]$CsvA,
    [string]$CsvB = "",
    [Parameter(Mandatory = $true)][string]$OutDir,
    [int]$BootstrapResamples = 10000,
    [int]$Seed = 1337
)

$ErrorActionPreference = "Stop"
New-Item -ItemType Directory -Force -Path $OutDir | Out-Null

$csharp = @"
using System;
using System.Collections.Generic;
using System.Linq;

namespace TulipBenchStats {
    public class SummaryStats {
        public int NValid;
        public int NFail;
        public double Min;
        public double Median;
        public double Mean;
        public double StdDev;
        public double P25;
        public double P75;
        public double IQR;
        public double P90;
        public double P95;
        public double Ci95Low;
        public double Ci95High;
    }

    public class CompareStats {
        public double MannWhitneyU;
        public double MannWhitneyP;
        public int PairedN;
        public double WilcoxonW;
        public double WilcoxonP;
        public double CliffsDelta;
        public string EffectMagnitude;
        public double HodgesLehmannShift;
        public bool MedianBInCiA;
        public bool CiOverlap;
    }

    public static class MathEngine {
        public static double Quantile(double[] sorted, double q) {
            if (sorted == null || sorted.Length == 0) return double.NaN;
            if (sorted.Length == 1) return sorted[0];
            double pos = q * (sorted.Length - 1);
            int lo = (int)Math.Floor(pos);
            int hi = (int)Math.Ceiling(pos);
            double frac = pos - lo;
            return sorted[lo] + frac * (sorted[hi] - sorted[lo]);
        }

        // Abramowitz & Stegun 7.1.26 erfc approximation for normal p-value
        public static double Erfc(double x) {
            double z = Math.Abs(x);
            double t = 1.0 / (1.0 + 0.5 * z);
            double ans = t * Math.Exp(-z * z - 1.26551223 +
                t * (1.00002368 + t * (0.37409196 + t * (0.09678418 +
                t * (-0.18628806 + t * (0.27886807 + t * (-1.13520398 +
                t * (1.48851587 + t * (-0.82215223 + t * 0.17087277)))))))));
            return x >= 0.0 ? ans : 2.0 - ans;
        }

        public static double TwoSidedNormalP(double z) {
            return Math.Min(1.0, Math.Max(0.0, Erfc(Math.Abs(z) / Math.Sqrt(2.0))));
        }

        public static SummaryStats ComputeSummary(double[] values, int failCount, int resamples, int seed) {
            var s = new SummaryStats();
            s.NFail = failCount;
            if (values == null || values.Length == 0) {
                s.NValid = 0;
                s.Min = s.Median = s.Mean = s.StdDev = s.P25 = s.P75 = s.IQR = s.P90 = s.P95 = s.Ci95Low = s.Ci95High = double.NaN;
                return s;
            }
            var sorted = (double[])values.Clone();
            Array.Sort(sorted);
            int n = sorted.Length;
            s.NValid = n;
            s.Min = sorted[0];
            s.Median = Quantile(sorted, 0.50);
            s.P25 = Quantile(sorted, 0.25);
            s.P75 = Quantile(sorted, 0.75);
            s.IQR = s.P75 - s.P25;
            s.P90 = Quantile(sorted, 0.90);
            s.P95 = Quantile(sorted, 0.95);

            double sum = 0.0;
            for (int i = 0; i < n; i++) sum += sorted[i];
            s.Mean = sum / n;

            double ss = 0.0;
            for (int i = 0; i < n; i++) {
                double d = sorted[i] - s.Mean;
                ss += d * d;
            }
            s.StdDev = (n > 1) ? Math.Sqrt(ss / (n - 1)) : 0.0;

            // Percentile bootstrap for median
            var rng = new Random(seed);
            var bootMeds = new double[resamples];
            var sample = new double[n];
            for (int r = 0; r < resamples; r++) {
                for (int i = 0; i < n; i++) {
                    sample[i] = sorted[rng.Next(n)];
                }
                Array.Sort(sample);
                bootMeds[r] = Quantile(sample, 0.50);
            }
            Array.Sort(bootMeds);
            s.Ci95Low = Quantile(bootMeds, 0.025);
            s.Ci95High = Quantile(bootMeds, 0.975);
            return s;
        }

        private static double[] AssignAverageRanks(double[] combined, out double tieCorrSum) {
            int N = combined.Length;
            var idx = Enumerable.Range(0, N).OrderBy(x => combined[x]).ToArray();
            var ranks = new double[N];
            tieCorrSum = 0.0;
            int i = 0;
            while (i < N) {
                int j = i + 1;
                while (j < N && combined[idx[j]] == combined[idx[i]]) j++;
                int count = j - i;
                double avgRank = (i + 1 + j) / 2.0;
                for (int k = i; k < j; k++) ranks[idx[k]] = avgRank;
                if (count > 1) tieCorrSum += ((double)count * count * count - count);
                i = j;
            }
            return ranks;
        }

        public static CompareStats CompareTwo(double[] a, double[] b, double[] pairedA, double[] pairedB, SummaryStats sumA, SummaryStats sumB) {
            var res = new CompareStats();
            int n1 = a.Length;
            int n2 = b.Length;
            if (n1 == 0 || n2 == 0) {
                res.MannWhitneyU = res.MannWhitneyP = res.WilcoxonW = res.WilcoxonP = res.CliffsDelta = res.HodgesLehmannShift = double.NaN;
                res.EffectMagnitude = "NA";
                return res;
            }

            // Mann-Whitney U with tie correction
            int N = n1 + n2;
            var combined = new double[N];
            Array.Copy(a, 0, combined, 0, n1);
            Array.Copy(b, 0, combined, n1, n2);
            double tieSum;
            var ranks = AssignAverageRanks(combined, out tieSum);
            double r1 = 0.0;
            for (int i = 0; i < n1; i++) r1 += ranks[i];
            double u1 = r1 - (n1 * (n1 + 1.0)) / 2.0;
            double u2 = (double)n1 * n2 - u1;
            res.MannWhitneyU = Math.Min(u1, u2);
            double muU = (double)n1 * n2 / 2.0;
            double sigmaSq = ((double)n1 * n2 / 12.0) * ((N + 1.0) - tieSum / ((double)N * (N - 1.0)));
            if (sigmaSq > 0.0) {
                double z = (res.MannWhitneyU - muU + 0.5) / Math.Sqrt(sigmaSq);
                if (res.MannWhitneyU >= muU) z = (res.MannWhitneyU - muU - 0.5) / Math.Sqrt(sigmaSq);
                res.MannWhitneyP = TwoSidedNormalP(z);
            } else {
                res.MannWhitneyP = 1.0;
            }

            // Cliff's delta and Hodges-Lehmann shift (B - A)
            long gt = 0, lt = 0;
            var diffs = new double[n1 * n2];
            int di = 0;
            for (int i = 0; i < n1; i++) {
                for (int j = 0; j < n2; j++) {
                    double d = b[j] - a[i];
                    diffs[di++] = d;
                    if (b[j] > a[i]) gt++;
                    else if (b[j] < a[i]) lt++;
                }
            }
            Array.Sort(diffs);
            res.HodgesLehmannShift = Quantile(diffs, 0.50);
            res.CliffsDelta = (double)(gt - lt) / ((double)n1 * n2);
            double ad = Math.Abs(res.CliffsDelta);
            res.EffectMagnitude = (ad < 0.147) ? "negligible" : (ad < 0.33) ? "small" : (ad < 0.474) ? "medium" : "large";

            // Wilcoxon signed-rank on paired samples (if paired count >= 5)
            res.PairedN = 0;
            res.WilcoxonW = double.NaN;
            res.WilcoxonP = double.NaN;
            if (pairedA != null && pairedB != null && pairedA.Length == pairedB.Length && pairedA.Length > 0) {
                var nonZeroAbs = new List<double>();
                var signs = new List<int>();
                for (int i = 0; i < pairedA.Length; i++) {
                    double d = pairedB[i] - pairedA[i];
                    if (Math.Abs(d) > 1e-12) {
                        nonZeroAbs.Add(Math.Abs(d));
                        signs.Add(d > 0 ? 1 : -1);
                    }
                }
                int m = nonZeroAbs.Count;
                res.PairedN = m;
                if (m >= 5) {
                    double wTie;
                    var wRanks = AssignAverageRanks(nonZeroAbs.ToArray(), out wTie);
                    double wPlus = 0.0, wMinus = 0.0;
                    for (int i = 0; i < m; i++) {
                        if (signs[i] > 0) wPlus += wRanks[i];
                        else wMinus += wRanks[i];
                    }
                    double w = Math.Min(wPlus, wMinus);
                    res.WilcoxonW = w;
                    double muW = m * (m + 1.0) / 4.0;
                    double varW = (m * (m + 1.0) * (2.0 * m + 1.0)) / 24.0 - wTie / 48.0;
                    res.WilcoxonP = (varW > 0) ? TwoSidedNormalP((w - muW + 0.5) / Math.Sqrt(varW)) : 1.0;
                }
            }

            res.MedianBInCiA = (sumB.Median >= sumA.Ci95Low && sumB.Median <= sumA.Ci95High);
            res.CiOverlap = Math.Max(sumA.Ci95Low, sumB.Ci95Low) <= Math.Min(sumA.Ci95High, sumB.Ci95High);
            return res;
        }
    }
}
"@

Add-Type -TypeDefinition $csharp -Language CSharp

function Read-NumericMetricRows {
    param([string]$CsvPath)
    $rows = Import-Csv -Path $CsvPath
    $grouped = @{}
    foreach ($r in $rows) {
        if ($r.status -eq "WARMUP" -or $r.status -eq "NOT_MEASURED") { continue }
        $key = "$($r.scenario)|$($r.mode)|$($r.metric)|$($r.unit)"
        if (-not $grouped.ContainsKey($key)) {
            $grouped[$key] = [pscustomobject]@{
                firmware_id = $r.firmware_id
                scenario    = $r.scenario
                mode        = $r.mode
                metric      = $r.metric
                unit        = $r.unit
                valid_vals  = New-Object 'System.Collections.Generic.List[double]'
                by_iter     = @{}
                fail_count  = 0
            }
        }
        $g = $grouped[$key]
        $num = 0.0
        $okNum = [double]::TryParse($r.value, [System.Globalization.NumberStyles]::Float, [System.Globalization.CultureInfo]::InvariantCulture, [ref]$num)
        if ($r.status -eq "PASS" -and $okNum -and (-not [double]::IsNaN($num))) {
            $g.valid_vals.Add($num)
            $g.by_iter[[int]$r.iteration] = $num
        } else {
            $g.fail_count++
        }
    }
    return $grouped
}

function Fmt($v, [int]$digits = 2) {
    if ($null -eq $v -or [double]::IsNaN([double]$v)) { return "NA" }
    return ([double]$v).ToString("F$digits", [System.Globalization.CultureInfo]::InvariantCulture)
}

$grpA = Read-NumericMetricRows -CsvPath $CsvA
$summaryRows = New-Object 'System.Collections.Generic.List[object]'
foreach ($k in ($grpA.Keys | Sort-Object)) {
    $g = $grpA[$k]
    $st = [TulipBenchStats.MathEngine]::ComputeSummary($g.valid_vals.ToArray(), $g.fail_count, $BootstrapResamples, $Seed)
    $summaryRows.Add([pscustomobject]@{
        firmware_id = $g.firmware_id
        scenario    = $g.scenario
        mode        = $g.mode
        metric      = $g.metric
        unit        = $g.unit
        n_valid     = $st.NValid
        n_fail      = $st.NFail
        median      = Fmt $st.Median
        iqr         = Fmt $st.IQR
        p90         = Fmt $st.P90
        p95         = Fmt $st.P95
        ci95_low    = Fmt $st.Ci95Low
        ci95_high   = Fmt $st.Ci95High
        mean        = Fmt $st.Mean
        sd          = Fmt $st.StdDev
        _raw_stats  = $st
        _raw_vals   = $g.valid_vals.ToArray()
        _by_iter    = $g.by_iter
    })
}

$utf8NoBom = New-Object System.Text.UTF8Encoding $false
$md = New-Object 'System.Collections.Generic.List[string]'
$md.Add("# Tulip Firmware Benchmark Statistical Report")
$md.Add("")
$md.Add("- Generated UTC: $((Get-Date).ToUniversalTime().ToString('o'))")
$md.Add("- Bootstrap resamples: ``$BootstrapResamples`` (seed ``$Seed``)")
$md.Add("- Source A: ``$CsvA``")
if ($CsvB) { $md.Add("- Source B: ``$CsvB``") }
$md.Add("")
$md.Add("## Single-Run Summary (Firmware A)")
$md.Add("")
$md.Add("| Scenario | Mode | Metric | n (fail) | Median | 95% Bootstrap CI | IQR | p90 | p95 |")
$md.Add("|---|---|---|---:|---:|---:|---:|---:|---:|")
foreach ($sr in $summaryRows) {
    $md.Add("| $($sr.scenario) | $($sr.mode) | $($sr.metric) ($($sr.unit)) | $($sr.n_valid) ($($sr.n_fail)) | $($sr.median) | [$($sr.ci95_low), $($sr.ci95_high)] | $($sr.iqr) | $($sr.p90) | $($sr.p95) |")
}

$compareOut = New-Object 'System.Collections.Generic.List[object]'
if ($CsvB -and (Test-Path $CsvB)) {
    $grpB = Read-NumericMetricRows -CsvPath $CsvB
    $md.Add("")
    $md.Add("## Firmware Comparison (A vs B)")
    $md.Add("")
    $md.Add("| Scenario | Mode | Metric | Med A | Med B | HL Shift (B-A) | MWU p | Wilcoxon p (n_pair) | Cliff's delta | B in A CI / Overlap |")
    $md.Add("|---|---|---|---:|---:|---:|---:|---:|---|---|")

    foreach ($srA in $summaryRows) {
        $k = "$($srA.scenario)|$($srA.mode)|$($srA.metric)|$($srA.unit)"
        if (-not $grpB.ContainsKey($k)) { continue }
        $gB = $grpB[$k]
        $stB = [TulipBenchStats.MathEngine]::ComputeSummary($gB.valid_vals.ToArray(), $gB.fail_count, $BootstrapResamples, $Seed + 1)

        # Match paired iterations if present
        $pA = New-Object 'System.Collections.Generic.List[double]'
        $pB = New-Object 'System.Collections.Generic.List[double]'
        foreach ($iterKey in ($srA._by_iter.Keys | Sort-Object)) {
            if ($gB.by_iter.ContainsKey($iterKey)) {
                $pA.Add($srA._by_iter[$iterKey])
                $pB.Add($gB.by_iter[$iterKey])
            }
        }

        $cmp = [TulipBenchStats.MathEngine]::CompareTwo($srA._raw_vals, $gB.valid_vals.ToArray(), $pA.ToArray(), $pB.ToArray(), $srA._raw_stats, $stB)
        $rowObj = [pscustomobject]@{
            scenario          = $srA.scenario
            mode              = $srA.mode
            metric            = $srA.metric
            unit              = $srA.unit
            firmware_a        = $srA.firmware_id
            firmware_b        = $gB.firmware_id
            n_a               = $srA.n_valid
            fail_a            = $srA.n_fail
            n_b               = $stB.NValid
            fail_b            = $stB.NFail
            median_a          = Fmt $srA._raw_stats.Median
            ci95_a            = "[$(Fmt $srA._raw_stats.Ci95Low), $(Fmt $srA._raw_stats.Ci95High)]"
            median_b          = Fmt $stB.Median
            ci95_b            = "[$(Fmt $stB.Ci95Low), $(Fmt $stB.Ci95High)]"
            p90_a             = Fmt $srA._raw_stats.P90
            p90_b             = Fmt $stB.P90
            p95_a             = Fmt $srA._raw_stats.P95
            p95_b             = Fmt $stB.P95
            hl_shift_b_minus_a = Fmt $cmp.HodgesLehmannShift
            mann_whitney_u    = Fmt $cmp.MannWhitneyU 1
            mann_whitney_p    = Fmt $cmp.MannWhitneyP 4
            paired_n          = $cmp.PairedN
            wilcoxon_w        = Fmt $cmp.WilcoxonW 1
            wilcoxon_p        = Fmt $cmp.WilcoxonP 4
            cliffs_delta      = Fmt $cmp.CliffsDelta 3
            effect_magnitude  = $cmp.EffectMagnitude
            median_b_in_ci_a  = $cmp.MedianBInCiA
            ci_overlap        = $cmp.CiOverlap
        }
        $compareOut.Add($rowObj)
        $md.Add("| $($srA.scenario) | $($srA.mode) | $($srA.metric) | $($rowObj.median_a) | $($rowObj.median_b) | $($rowObj.hl_shift_b_minus_a) | $($rowObj.mann_whitney_p) | $($rowObj.wilcoxon_p) ($($rowObj.paired_n)) | $($rowObj.cliffs_delta) ($($rowObj.effect_magnitude)) | $($rowObj.median_b_in_ci_a) / $($rowObj.ci_overlap) |")
    }
}

$cleanSummary = [object[]]($summaryRows | Select-Object firmware_id,scenario,mode,metric,unit,n_valid,n_fail,median,iqr,p90,p95,ci95_low,ci95_high,mean,sd)
$cmpArray = [object[]]$compareOut.ToArray()
[System.IO.File]::WriteAllText((Join-Path $OutDir "comparison_report.md"), (($md -join "`n") + "`n"), $utf8NoBom)
[System.IO.File]::WriteAllText((Join-Path $OutDir "summary_stats.json"), (ConvertTo-Json -InputObject $cleanSummary -Depth 4), $utf8NoBom)
[System.IO.File]::WriteAllText((Join-Path $OutDir "comparison_stats.json"), (ConvertTo-Json -InputObject $cmpArray -Depth 4), $utf8NoBom)
if ($compareOut.Count -gt 0) {
    [System.IO.File]::WriteAllText((Join-Path $OutDir "comparison_stats.csv"), ((($compareOut | ConvertTo-Csv -NoTypeInformation) -join "`n") + "`n"), $utf8NoBom)
}
Write-Host "[OK] Statistical report written to: $OutDir"
