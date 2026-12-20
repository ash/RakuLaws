# Laws behind roast/S32-temporal/DateTime.t, DateTime-Instant-Duration.t, local.t and time.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

use MONKEY-SEE-NO-EVAL;

# Moments as POSIX seconds: 1970 to 2100, some before 1970, and the edges of days and years.
my @posix  = flat 0, 1, 59, 60, 3599, 3600, 86399, 86400, 951782400, 946684799, 946684800, 915148800, 425865600, 1700000000,
    2147483647, 2147483648, 4102444799, (^200).map({ rnd(4102444800) });
my @before = flat -1, -86400, -86401, (^60).map({ -rnd(6000000000) });
# The moments of DateTime.t, DateTime-Instant-Duration.t and local.t, counted into POSIX time with whole numbers.
sub p($s) { my ($y, $m, $d, $h, $mi, $sec) = $s.split(/<[T:-]>/).map(*.Int); my $a = $m > 2 ?? $y !! $y - 1; (365 * $a + $a div 4 - $a div 100 + $a div 400 + (153 * (($m + 9) % 12) + 2) div 5 + $d - 719469) * 86400 + $h * 3600 + $mi * 60 + $sec }
my @roast = (|<1984-01-01T00:00:00 1984-12-01T00:00:00 1984-01-31T00:00:00 1984-06-30T00:00:00 1996-02-29T00:00:00 2000-02-29T00:00:00 2000-02-29T22:33:44 1984-01-01T23:00:00 1984-01-01T00:59:00 1999-01-01T00:59:22 1999-05-06T00:00:00 1999-01-01T00:59:00 2010-06-04T00:00:00 1971-10-28T10:45:00 1998-10-19T02:03:00 2004-03-05T12:43:22 2005-12-31T23:59:59 2006-01-01T00:00:00 1985-03-14T13:28:22 2005-02-01T15:20:35 2005-02-01T15:00:00 2005-02-04T15:25:00 2003-08-01T02:22:00 1984-02-29T05:55:22 2007-01-02T02:22:00 1984-04-29T06:55:00 1984-04-29T07:02:00 2008-11-02T05:55:00 2008-11-02T06:55:00 1984-01-01T00:00:22 1969-07-20T08:17:32 2013-12-23T12:34:36 2013-12-23T12:34:37 2013-12-23T12:34:46 2013-12-23T12:34:56 2013-12-23T12:35:10 2013-12-23T12:35:36 2013-12-23T12:44:36 2013-12-23T12:56:34 2013-12-23T12:59:56 2013-12-23T13:01:10 2013-12-23T13:10:34 2013-12-23T13:34:36 2013-12-23T22:34:36 2013-12-23T23:59:59 2013-12-24T00:00:00 2013-12-24T02:56:34 2013-12-24T12:34:36 2013-12-30T12:34:36 2013-12-31T23:59:59 2014-01-01T00:00:00 2014-01-31T12:34:36 2014-02-01T12:34:36 2014-02-07T12:34:36 2014-02-28T12:56:34 2014-03-02T12:56:34 2014-03-14T12:56:34 2014-12-30T12:56:34 2015-01-20T12:56:34>.map(&p), 4242, 1765843200, 5, 3661, 7321, 1234567890, 1449755609, |(1 .. 9).map(10 ** *), |(1 .. 3).map({ |(1765843200 + $_ * 18872481, 1765843200 - $_ * 18872481) })).List;
@posix.append: @roast.grep(* >= 0); @before.append: p('1969-07-20T08:17:32'), p('1858-11-17T00:00:00'), 4242 - 50 * 3600, p('1969-07-20T08:17:00'), p('1969-07-20T08:00:00'); @posix.append: p('1995-01-01T00:00:00'), 4242 + 13 * 3600;
# What a clock shows and the zone it is in, from the strings of the tests; and a clock, its zone and the zone to go to.
my @clocks = (('2009-12-31T22:33:44', 0), ('2009-12-31T22:33:44', 39600), ('2009-12-31T22:33:44', 45240), ('2012-12-22T07:02:00', 43200), ('2012-12-22T07:02:00', -43200), ('2012-12-22T07:02:00', 45900), ('2012-12-22T07:02:00', -45900), ('2012-12-22T07:02:00', 0), ('2005-02-04T15:25:00', 0), ('2005-02-04T15:25:00', 900), ('2005-02-04T15:25:00', -900), ('2005-02-04T15:25:00', 25200), ('2005-02-04T15:25:00', -25200), ('2005-02-04T15:25:00', 52380), ('2005-02-04T15:25:00', -52380), ('2016-10-03T20:20:20', 0), ('2016-10-03T20:20:20', 3600), ('2016-10-03T20:20:20', -3600), ('2016-10-03T20:20:20', 16200), ('2016-10-03T20:20:20', -16200), ('2016-10-03T20:20:20', 14700), ('2016-10-03T20:20:20', -14700), ('2016-10-03T20:20:20', 153000), ('2016-10-03T20:20:20', -153000), ('1970-01-01T01:01:01', -3660), ('1986-02-22T22:22:22', 80520), ('1986-02-22T21:22:22', 76920), ('1986-02-24T22:22:22', 174120), ('1986-02-20T22:22:22', -171480), ('1999-12-31T18:04:59', -21300), ('2007-01-01T21:22:00', -18000), ('2008-11-02T01:55:00', -14400), ('2008-11-02T01:55:00', -18000), ('1995-01-01T21:22:00', -14400), ('1998-07-31T22:22:00', -14400), ('2007-03-11T01:55:00', -14400), ('2007-03-11T03:02:00', -14400), ('1989-10-29T01:55:00', -14400), ('2015-08-23T02:27:33', -25200)).map(-> ($s, $tz) { (p($s) - $tz, $tz) }).Array;
my @to-zones = (('2005-02-04T15:25:00', 7200, 14400), ('2005-02-04T15:25:00', 0, -3600), ('2005-02-04T15:25:00', -3600, 0), ('2005-02-04T15:25:00', 3600, -3600), ('2005-02-04T15:25:00', -7200, -18000), ('2005-02-04T15:25:00', 0, -780), ('2005-02-04T15:25:00', 0, -5), ('2005-02-04T15:25:00', 0, -1620), ('2005-02-04T15:25:00', 0, 2640), ('2005-02-04T15:25:00', 11460, -8820), ('2005-02-04T15:25:00', 11460, -8839), ('2005-02-04T15:25:00', 0, -68100), ('2005-02-04T15:25:00', -58260, 60900), ('2005-02-04T15:25:00', 5, 20), ('2005-01-01T02:22:00', 10800, 2100), ('2005-01-03T02:22:04', 13, -529402), ('2007-03-11T03:02:00', -14400, -58320), ('2008-11-02T08:58:00', 10980, -14400), ('2008-11-01T14:43:00', -58320, -14400)).map(-> ($s, $a, $b) { (p($s) - $a, $a, $b) }).List;
@clocks.append: @to-zones.grep({ .[2] %% 60 }).map({ (.[0], .[2]) });
my @odd-zones = @to-zones.grep({ .[2] % 60 }).map({ (.[0], .[2]) }).List;
my @seconds-on = ((p('2013-12-23T12:34:36'), 1), (p('2013-12-23T12:34:36'), 10), (p('2013-12-23T12:34:56'), 14), (p('2013-12-23T12:59:56'), 74), (p('2013-12-23T23:59:59'), 1), (p('2013-12-31T23:59:59'), 1), (p('2013-12-23T12:34:37'), -1), (p('2013-12-23T12:34:46'), -10), (p('2013-12-23T12:35:10'), -14), (p('2013-12-23T13:01:10'), -74), (p('2013-12-24T00:00:00'), -1), (p('2014-01-01T00:00:00'), -1)).List;
my @minutes-on = ((p('2013-12-23T12:34:36'), 1), (p('2013-12-23T12:34:36'), 10), (p('2013-12-23T12:56:34'), 14), (p('2013-12-23T12:35:36'), -1), (p('2013-12-23T12:44:36'), -10), (p('2013-12-23T13:10:34'), -14)).List;
my @hours-on = ((p('2013-12-23T12:34:36'), 1), (p('2013-12-23T12:34:36'), 10), (p('2013-12-23T12:56:34'), 14), (p('2013-12-23T13:34:36'), -1), (p('2013-12-23T22:34:36'), -10), (p('2013-12-24T02:56:34'), -14)).List;
my @days-on = ((p('2013-12-23T12:34:36'), 1), (p('2014-01-31T12:34:36'), 1), (p('2014-02-28T12:56:34'), 2), (p('2013-12-24T12:34:36'), -1), (p('2014-02-01T12:34:36'), -1), (p('2014-03-02T12:56:34'), -2)).List.map({ (|$_, 0) }).List;
my @weeks-on = ((p('2013-12-23T12:34:36'), 1), (p('2014-01-31T12:34:36'), 1), (p('2014-02-28T12:56:34'), 2), (p('2014-12-30T12:56:34'), 3), (p('2013-12-30T12:34:36'), -1), (p('2014-02-07T12:34:36'), -1), (p('2014-03-14T12:56:34'), -2), (p('2015-01-20T12:56:34'), -3)).List.map({ (|$_, 0) }).List;
my @months-on = ((p('2010-01-31T12:56:34'), 1, 0), (p('2016-02-29T00:00:00'), 1, 0), (p('2016-02-29T00:00:00'), 12, 0)).List;
my @any    = flat @posix, @before;
# 2030 to 2100: years after the last leap second so far (31 December 2016), where a second later is one more in
# POSIX time, and far enough from it that the amounts below do not reach back to it.
my @recent = flat 1893456000, 1900000000, (^150).map({ 1893456000 + rnd(2200000000) });
# Time zones: whole minutes within a day or so, as an offset is written.
my @zones  = flat 0, 3600, -3600, 19800, -12600, 45900, 50400, -43200, 60, -60, 86340, (^40).map({ (rnd(1681) - 840) * 60 });
my @n      = flat 0, 1, -1, 59, 60, 61, 3600, 86400, -86400, 1000000, (^60).map({ rnd(2000001) - 1000000 });
my @hours  = flat 0, 1, -1, 23, 24, 25, -24, 983, -956, 8760, (^60).map({ rnd(20001) - 10000 });
my @small  = flat 0, 1, -1, 2, 7, 24, 60, 100, -100, 365, (^40).map({ rnd(2001) - 1000 });
my @months = flat 0, 1, -1, 11, 12, 13, -12, (^40).map({ rnd(241) - 120 });
my @frac   = (|(^120).map({ rnd(4102444800) + rnd(1000) / 1000 }), |(1/2, 59.5, 59.987654321, 22.1, 15.9, 0.9, 0.000001).map({ 441763200 + $_ }), 1.2345, 1449866470.5, 1449866470.562, 1449866470.987654321, 946684800.456, 1583840280.000001).List;

sub utc($p)   { DateTime.new($p) }
sub leap($y)  { $y %% 4 && ($y % 100 != 0 || $y %% 400) }
sub dim($y, $m) { $m == 2 ?? (leap($y) ?? 29 !! 28) !! (31, 0, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31)[$m - 1] }
sub zone-str($tz) { $tz == 0 ?? 'Z' !! sprintf('%s%02d:%02d', $tz < 0 ?? '-' !! '+', $tz.abs div 3600, $tz.abs div 60 mod 60) }
sub fields($dt) { ($dt.year, $dt.month, $dt.day, $dt.hour, $dt.minute, $dt.second) }

# ---- POSIX time and the fields ----

law 'DateTime.new(p).posix is p',          @any, -> $p { same(utc($p).posix, $p) };
law 'the fields of a POSIX time, in UTC',  @any, -> $p { my $dt = utc($p);
    ('day' => equal($dt.daycount, 40587 + $p div 86400), 'hour' => equal($dt.hour, $p mod 86400 div 3600),
     'minute' => equal($dt.minute, $p mod 3600 div 60), 'second' => equal($dt.second, $p mod 60), 'utc' => equal($dt.offset, 0),
     'day-of-week' => equal($dt.day-of-week, ($p div 86400 + 3) mod 7 + 1), 'whole-second' => same($dt.whole-second, $p mod 60),
     'year, month, day' => p(sprintf('%d', $dt.year) ~ '-01-01T00:00:00') <= $p < p($dt.year + 1 ~ '-01-01T00:00:00') && equal(p(($dt.year, $dt.month, $dt.day).join('-') ~ 'T00:00:00'), $p - $p mod 86400)) };
law 'the fields are whole numbers in range', @any, -> $p { my $dt = utc($p);
    ('types' => so ($dt.year, $dt.month, $dt.day, $dt.hour, $dt.minute, $dt.whole-second, $dt.posix).map({ $_ ~~ Int }).all,
     'ranges' => 1 <= $dt.month <= 12 && 1 <= $dt.day <= dim($dt.year, $dt.month) && 0 <= $dt.hour < 24 && 0 <= $dt.minute < 60 && 0 <= $dt.second < 60) };
law 'posix from the fields: days * 86400 + h * 3600 + m * 60 + s', @any, -> $p { my $dt = utc($p);
    equal(($dt.Date.daycount - 40587) * 86400 + $dt.hour * 3600 + $dt.minute * 60 + $dt.second, $p) };
law 'every constructor makes the same moment', @any, -> $p { my $dt = utc($p); my ($y, $mo, $d, $h, $mi, $s) = fields($dt);
    ('positional' => alike(DateTime.new($y, $mo, $d, $h, $mi, $s), $dt),
     'named' => alike(DateTime.new(:year($y), :month($mo), :day($d), :hour($h), :minute($mi), :second($s)), $dt),
     'date' => alike(DateTime.new(date => Date.new($y, $mo, $d), hour => $h, minute => $mi, second => $s), $dt),
     'Str' => alike(DateTime.new(~$dt), $dt), 'Instant' => alike(DateTime.new($dt.Instant), $dt),
     'clone' => alike(DateTime.new(:year(1984)).clone(:year($y), :month($mo), :day($d), :hour($h), :minute($mi), :second($s)), $dt)) };
law 'fields left out are the start of the year, month, day ...', @any, -> $p { my $dt = utc($p);
    ('year' => same-str(~DateTime.new(:year($dt.year)), sprintf('%04d-01-01T00:00:00Z', $dt.year)) || !(0 <= $dt.year <= 9999),
     'day' => alike(DateTime.new(:year($dt.year), :month($dt.month), :day($dt.day)), $dt.Date.DateTime),
     'hour' => alike(DateTime.new(:year($dt.year), :month($dt.month), :day($dt.day), :hour($dt.hour)), $dt.truncated-to('hour'))) };
law 'a second with a fraction',            @frac, -> $p { my $dt = utc($p);
    ('second' => equal($dt.second, $p - $p.floor + $p.floor mod 60), 'whole-second' => same($dt.whole-second, $p.floor mod 60),
     'posix' => same($dt.posix, $p.floor), 'real' => equal($dt.posix(:real), $p), 'not real' => same($dt.posix(:!real), $p.floor), 'fields' => fields($dt)[^5] eqv fields(utc($p.floor))[^5],
     'order' => utc($p.floor) <= $dt < utc($p.floor + 1)) };
law 'a second with a fraction, before 1970', (flat -0.5, -1.5, -59.5, -60.5, (^80).map({ -rnd(6000000000) - (1 + rnd(999)) / 1000 })), -> $p { my $dt = utc($p);
    ('second' => equal($dt.second, $p - $p.floor + $p.floor mod 60), 'posix' => same($dt.posix, $p.floor), 'real' => equal($dt.posix(:real), $p),
     'fields' => fields($dt)[^5] eqv fields(utc($p.floor))[^5], 'order' => utc($p.floor) <= $dt < utc($p.floor + 1)) };

# ---- as a string ----

law 'the string is yyyy-mm-ddThh:mm:ssZ',  @any, -> $p { my $dt = utc($p);
    same-str(~$dt, sprintf('%04d-%02d-%02dT%02d:%02d:%02dZ', |fields($dt))) && same-str($dt.gist, ~$dt) };
law 'the time zone is written +hh:mm, -hh:mm or Z', (|pairs-of(@posix, @zones), |@clocks), -> $p, $tz { my $dt = utc($p).in-timezone($tz);
    same-str(~$dt, sprintf('%04d-%02d-%02dT%02d:%02d:%02d', |fields($dt)) ~ zone-str($tz)) };
law 'a fraction of a second is written with six digits', @frac.grep({ $_ != .floor }).list, -> $p { my $dt = utc($p);
    same-str(~$dt, sprintf('%04d-%02d-%02dT%02d:%02d:%09.6fZ', |fields($dt))) };
law 'DateTime.new(~dt) is dt',             (|pairs-of(@any, @zones), |@clocks), -> $p, $tz { my $dt = utc($p).in-timezone($tz);
    my $back = DateTime.new(~$dt);
    ('same' => alike($back, $dt), 'offset' => equal($back.offset, $tz), 'Str' => same-str(~$back, ~$dt)) };
law 'the forms of a time zone in a string: +hhmm, +hh:mm, +hh', (|pairs-of(@posix, @zones), |@clocks), -> $p, $tz { my $dt = utc($p).in-timezone($tz);
    my $base = (~$dt).substr(0, 19);
    my ($sign, $h, $m) = $tz < 0 ?? '-' !! '+', $tz.abs div 3600, $tz.abs div 60 mod 60;
    ('+hhmm' => alike(DateTime.new($base ~ sprintf('%s%02d%02d', $sign, $h, $m)), $dt),
     '+hh:mm' => alike(DateTime.new($base ~ sprintf('%s%02d:%02d', $sign, $h, $m)), $dt),
     '+hh' => $m != 0 || alike(DateTime.new($base ~ sprintf('%s%02d', $sign, $h)), $dt),
     'minus nothing' => $tz != 0 || so(('-00:00', '-0000', '-00', '+0000').map({ DateTime.new($base ~ $_) eqv $dt }).all),
     'none is UTC' => equal(DateTime.new($base).offset, 0) && same-str((~DateTime.new($base)).substr(0, 19), $base),
     ':timezone' => alike(DateTime.new($base, timezone => $tz), $dt)) };
law 'dt.raku.EVAL is dt',                  (|pairs-of((flat @any, @frac), @zones), |@clocks), -> $p, $tz { my $dt = utc($p).in-timezone($tz);
    alike(EVAL($dt.raku), $dt) };
law 'hh-mm-ss and the date spellings',     (|pairs-of(@posix, @zones), |@clocks, (0, 0), (4242, 0), (4242 + 13 * 3600, 0), (4242 - 50 * 3600, 0)), -> $p, $tz { my $dt = utc($p).in-timezone($tz);
    ('hh-mm-ss' => same-str($dt.hh-mm-ss, sprintf('%02d:%02d:%02d', $dt.hour, $dt.minute, $dt.second)),
     'yyyy-mm-dd' => same-str($dt.yyyy-mm-dd, ~$dt.Date), 'dd-mm-yyyy' => same-str($dt.dd-mm-yyyy, $dt.Date.dd-mm-yyyy),
     'mm-dd-yyyy' => same-str($dt.mm-dd-yyyy, $dt.Date.mm-dd-yyyy)) };
law 'a formatter is what writes it',       (|pairs-of(@posix, @zones), |@clocks), -> $p, $tz {
    my &f = { .day ~ '/' ~ .month ~ '/' ~ .year ~ ' ' ~ .second ~ 's' ~ .minute ~ 'm' ~ .hour ~ 'h' };
    my $plain = utc($p).in-timezone($tz);
    my $want = "{$plain.day}/{$plain.month}/{$plain.year} {$plain.second}s{$plain.minute}m{$plain.hour}h";
    ('new' => same-str(~DateTime.new($p, timezone => $tz, formatter => &f), $want),
     'Instant' => same-str(~DateTime.new(Instant.from-posix($p), timezone => $tz, formatter => &f), $want),
     'Str' => same-str(~DateTime.new(~$plain, formatter => &f), $want), 'clone' => same-str(~$plain.clone(formatter => &f), $want)) };

# ---- time zones ----

law 'in-timezone keeps the moment and changes the clock', (|pairs-of(@any, @zones), |@clocks), -> $p, $tz { my $dt = utc($p).in-timezone($tz);
    ('posix' => same($dt.posix, $p), 'equal' => $dt == utc($p), 'offset' => equal($dt.offset, $tz) && equal($dt.timezone, $tz),
     'clock' => fields($dt) eqv fields(utc($p + $tz)), 'new' => alike(DateTime.new($p, timezone => $tz), $dt),
     'Instant' => $dt.Instant == utc($p).Instant) };
law 'the last in-timezone is the one that counts', (|triples-of(@any, @zones, @zones), |@to-zones), -> $p, $a, $b {
    alike(utc($p).in-timezone($a).in-timezone($b), utc($p).in-timezone($b)) };
law 'utc is in-timezone(0)',               (|pairs-of(@any, @zones), |@clocks), -> $p, $tz { my $dt = utc($p).in-timezone($tz);
    alike($dt.utc, $dt.in-timezone(0)) && alike($dt.utc, utc($p)) };
law 'a clock time in a zone is that many seconds from the same clock time in UTC', (|pairs-of(@posix, @zones), |@clocks, |@clocks.map({ (.[0] + .[1], .[1]) })), -> $p, $tz {
    my ($y, $mo, $d, $h, $mi, $s) = fields(utc($p));
    ('positional' => equal(DateTime.new($y, $mo, $d, $h, $mi, $s, timezone => $tz).posix, $p - $tz),
     'named' => equal(DateTime.new(:year($y), :month($mo), :day($d), :hour($h), :minute($mi), :second($s), :timezone($tz)).posix, $p - $tz),
     'clone' => equal(utc($p).clone(timezone => $tz).posix, $p - $tz)) };
law 'offset-in-minutes and offset-in-hours', (|pairs-of(@posix, @zones), |@clocks), -> $p, $tz { my $dt = utc($p).in-timezone($tz);
    equal($dt.offset-in-minutes, $tz / 60) && equal($dt.offset-in-hours, $tz / 3600) };
law 'an offset with seconds moves the clock by seconds too', (|pairs-of(@posix, (flat 13, -5, 3661, -529402, (^30).map({ rnd(100001) - 50000 }))), |@odd-zones, (p('1984-01-01T00:00:00'), 3661)), -> $p, $tz {
    my $dt = utc($p).in-timezone($tz);
    fields($dt) eqv fields(utc($p + $tz)) && equal($dt.offset, $tz) && $dt == utc($p) && ($tz != any(13, -5, 3661, -529402) || do { my $y = DateTime.new(:year($dt.year), :timezone($tz)); equal($y.offset, $tz) && equal($y.posix, DateTime.new(:year($dt.year)).posix - $tz) }) };
law 'local is in-timezone($*TZ), and utc brings it back', @any, -> $p { my $dt = utc($p);
    ('zone' => equal($dt.local.offset, $*TZ) && equal($dt.local.timezone, $*TZ), 'same' => alike($dt.local, $dt.in-timezone($*TZ)), 'back' => alike($dt.local.utc, $dt)) };

# ---- order ----

law 'DateTimes are ordered as their moments, whatever their zones', triples-of(@posix, @posix, @zones), -> $p, $q, $tz {
    my ($a, $b) = utc($p).in-timezone($tz), utc($q);
    ('==' => ($a == $b) == ($p == $q), '!=' => ($a != $b) == ($p != $q), '<' => ($a < $b) == ($p < $q), '<=' => ($a <= $b) == ($p <= $q),
     '>' => ($a > $b) == ($p > $q), '>=' => ($a >= $b) == ($p >= $q), '<=>' => ($a <=> $b) === ($p <=> $q)) };
# Moments less than a day apart, so that the zone decides which clock reads later.
my @near = flat 0, 1, -1, 3600, -3600, (^40).map({ rnd(172801) - 86400 });
law 'cmp, before and after order DateTimes as <=> does', (|triples-of(@posix, @near, @zones), (p('1971-10-28T10:45:00'), 0, 0), (p('1971-10-28T10:45:00'), p('1998-10-19T02:03:00') - p('1971-10-28T10:45:00'), 0), (p('1998-10-19T02:03:00'), p('1971-10-28T10:45:00') - p('1998-10-19T02:03:00'), 0)), -> $p, $delta, $tz {
    my $q = $p + $delta;
    my ($a, $b) = utc($p).in-timezone($tz), utc($q);
    ('cmp' => ($a cmp $b) === ($p <=> $q), 'before' => ($a before $b) == ($p < $q), 'after' => ($a after $b) == ($p > $q)) };
law 'the same moment in two zones is equal', (|triples-of(@any, @zones, @zones), |@to-zones), -> $p, $a, $b {
    my ($x, $y) = utc($p).in-timezone($a), utc($p).in-timezone($b);
    $x == $y && ($x <=> $y) === Same && !($x < $y) && !($x > $y) };
law 'a DateTime matches the Date it falls on, in its own zone', (|pairs-of(@any, @zones), |@clocks, |@roast.map({ ($_, 0) })), -> $p, $tz { my $dt = utc($p).in-timezone($tz);
    ('same day' => so($dt ~~ $dt.Date), 'next day' => !($dt ~~ $dt.Date + 1), 'today' => ($dt ~~ Date.today) == ($dt.Date.daycount == Date.today.daycount), 'Date' => alike($dt.Date, Date.new($dt.year, $dt.month, $dt.day)),
     'new' => alike(Date.new($dt), $dt.Date)) };

# ---- later and earlier ----

law 'later in seconds: that many seconds on', (|pairs-of(@recent, @n), |@seconds-on), -> $p, $n { my $dt = utc($p);
    equal($dt.later(seconds => $n).posix, $p + $n) && alike($dt.later(second => $n), $dt.later(seconds => $n)) };
law 'later in minutes: 60 seconds each',   (|pairs-of(@recent, @hours), |@minutes-on), -> $p, $n { my $dt = utc($p);
    equal($dt.later(minutes => $n).posix, $p + 60 * $n) && alike($dt.later(minute => $n), $dt.later(minutes => $n)) };
law 'later in hours: 3600 seconds each',   (|pairs-of(@recent, @hours), |@hours-on, (4242, 13), (4242, -50)), -> $p, $n { my $dt = utc($p);
    equal($dt.later(hours => $n).posix, $p + 3600 * $n) && alike($dt.later(hour => $n), $dt.later(hours => $n)) };
law 'later gives a time of day that exists', triples-of(@recent, @hours, <seconds minutes hours days>), -> $p, $n, $unit {
    my $l = utc($p).later(|($unit => $n));
    0 <= $l.hour < 24 && 0 <= $l.minute < 60 && 0 <= $l.second < 60 };
law 'later in days and weeks: the date moves, the clock stays', (|triples-of(@any, @small, @zones), |@days-on, |@weeks-on), -> $p, $n, $tz { my $dt = utc($p).in-timezone($tz);
    my ($d, $w) = $dt.later(days => $n), $dt.later(weeks => $n);
    ('days' => alike($d.Date, $dt.Date + $n) && same-str($d.hh-mm-ss, $dt.hh-mm-ss), 'weeks' => alike($w.Date, $dt.Date + 7 * $n) && same-str($w.hh-mm-ss, $dt.hh-mm-ss),
     'zone' => equal($d.offset, $tz), 'posix' => equal($d.posix, $p + 86400 * $n),
     'singular' => alike($dt.later(day => $n), $d) && alike($dt.later(week => $n), $w)) };
law 'later in months and years: as the Date moves, the clock stays', (|triples-of(@any, @months, @zones), |@months-on), -> $p, $k, $tz { my $dt = utc($p).in-timezone($tz);
    my ($m, $y) = $dt.later(months => $k), $dt.later(years => $k);
    ('months' => alike($m.Date, $dt.Date.later(months => $k)) && same-str($m.hh-mm-ss, $dt.hh-mm-ss),
     'years' => alike($y.Date, $dt.Date.later(years => $k)) && same-str($y.hh-mm-ss, $dt.hh-mm-ss), 'zone' => equal($m.offset, $tz) && equal($y.offset, $tz), 'singular' => alike($dt.later(month => $k), $m) && alike($dt.later(year => $k), $y)) };
law 'earlier is later with the sign changed', (|triples-of(@recent, @small, <seconds minutes hours days weeks months years>), |@seconds-on.map({ (.[0], -.[1], 'seconds') }), |@minutes-on.map({ (.[0], -.[1], 'minutes') }), |@hours-on.map({ (.[0], -.[1], 'hours') }), |@days-on.map({ (.[0], -.[1], 'days') }), |@weeks-on.map({ (.[0], -.[1], 'weeks') })), -> $p, $n, $unit { my $dt = utc($p);
    alike($dt.earlier(|($unit => $n)), $dt.later(|($unit => -$n))) && alike($dt.earlier(|($unit.chop => $n)), $dt.later(|($unit => -$n))) };
law 'later then earlier comes back, for units of fixed length', triples-of(@recent, @small, <seconds minutes hours days weeks>), -> $p, $n, $unit { my $dt = utc($p);
    alike($dt.later(|($unit => $n)).earlier(|($unit => $n)), $dt) };

# ---- Instant and Duration ----

law 'dt.Instant.DateTime is dt in UTC',    (|pairs-of(@any, @zones), |@clocks), -> $p, $tz { my $dt = utc($p).in-timezone($tz);
    ('type' => $dt.Instant ~~ Instant, 'back' => alike($dt.Instant.DateTime, utc($p)), 'new' => alike(DateTime.new($dt.Instant, timezone => $tz), $dt)) };
law 'Instant.from-posix(p).to-posix is p, and not a leap second', @posix, -> $p { my $i = Instant.from-posix($p);
    ('posix' => equal($i.to-posix[0], $p), 'not leap' => $i.to-posix[1] === False, 'DateTime' => equal($i.DateTime.posix, $p),
     'round trip' => $i.DateTime.Instant == $i, 'raku' => ($p > 60 && $p %% 7 && $p != @roast.any) || do { my $x = EVAL($i.raku); $x.WHAT === Instant && $x == $i }, 'Date' => alike($i.Date, utc($p).Date)) };
law 'Instants are ordered as POSIX times', pairs-of(@posix, @posix), -> $p, $q { my ($a, $b) = utc($p).Instant, utc($q).Instant;
    ($a < $b) == ($p < $q) && ($a == $b) == ($p == $q) && ($a <=> $b) === ($p <=> $q) };
law 'the difference of two DateTimes is a Duration in seconds', triples-of(@recent, @recent, @zones), -> $p, $q, $tz {
    my $d = utc($p).in-timezone($tz) - utc($q);
    ('type' => $d ~~ Duration, 'value' => equal($d, $p - $q), 'Instants' => equal(utc($p).Instant - utc($q).Instant, $p - $q)) };
law 'a DateTime plus a Duration is that many seconds later', triples-of(@recent, @n, @zones), -> $p, $n, $tz { my $dt = utc($p).in-timezone($tz);
    my $sum = $dt + Duration.new($n);
    ('posix' => equal($sum.posix, $p + $n), 'zone' => equal($sum.offset, $tz), 'minus' => alike($dt - Duration.new($n), $dt + Duration.new(-$n)),
     'back' => equal($sum - $dt, $n) && alike($sum - Duration.new($n), $dt), 'later' => alike($sum, $dt.later(seconds => $n))) };
law 'before 1972 an Instant runs as POSIX time does', pairs-of(@before, @before), -> $p, $q {
    equal(utc($p).Instant - utc($q).Instant, $p - $q) };
# A Duration is kept to the nanosecond; these have no smaller part.
my @thousandths = flat 0, 1, -1, 4.5, 0.001, 100.5, (^60).map({ (rnd(200001) - 100000) / 1000 });
law 'Duration arithmetic is the arithmetic of its seconds', (|pairs-of(@thousandths, @thousandths), |(-1, 1, 100, -1e0, 1e0, 1e2, -1.5, 1.5, 100.5).map({ (4.5, $_) }), (4e0, 3), (4e0, -0.5), |(0, 4, 1, 7, 42, 99, -1, -7, -42, -99).map(-> $t { |(0.5, 1, 1.5, 2, 3, 2 ** 66).map({ |(($t, $_), ($t, -$_)) }) })), -> $a, $b { my $d = Duration.new($a);
    ('-' => alike($d - $b, Duration.new($a - $b)), '+' => alike($d + Duration.new($b), Duration.new($a + $b)), 'tai' => equal($d.tai, $a),
     '%' => $b == 0 || alike($d % $b, Duration.new($a % $b)), 'raku' => alike(EVAL($d.raku), $d), 'narrow' => same($d.narrow, $a.narrow)) };

# ---- leap seconds ----

my @leap-days = <1972-06-30 1972-12-31 1973-12-31 1974-12-31 1975-12-31 1976-12-31 1977-12-31 1978-12-31 1979-12-31 1981-06-30 1982-06-30
    1983-06-30 1985-06-30 1987-12-31 1989-12-31 1990-12-31 1992-06-30 1993-06-30 1994-06-30 1995-12-31 1997-06-30 1998-12-31 2005-12-31
    2008-12-31 2012-06-30 2015-06-30 2016-12-31>;
my @half-years = (|(1972 .. 2024).map({ "$_-06-30", "$_-12-31" }).flat, '1999-01-01').List;
law 'second 60 exists on the days with a leap second and on no other', @half-years, -> $day {
    (try DateTime.new($day ~ 'T23:59:60Z')).defined == so($day eq any(@leap-days)) && (try DateTime.new($day ~ 'T23:59:60')).defined == so($day eq any(@leap-days)) };
law 'a leap second lies between 23:59:59 and the next midnight', @leap-days, -> $day {
    my ($before, $leap, $after) = DateTime.new($day ~ 'T23:59:59Z'), DateTime.new($day ~ 'T23:59:60Z'), (Date.new($day) + 1).DateTime;
    ('order' => $before < $leap < $after, 'Instants' => $leap.Instant - $before.Instant == 1 && $after.Instant - $leap.Instant == 1,
     'later' => alike($before.later(seconds => 1), $leap) && alike($leap.later(seconds => 1), $after) && alike($before.later(second => 1), $leap) && alike($leap.later(second => 1), $after), 'earlier' => alike($after.earlier(seconds => 1), $leap) && alike($after.earlier(second => 1), $leap),
     'whole-second' => equal($leap.whole-second, 60), 'Str' => same-str(~$leap, $day ~ 'T23:59:60Z'),
     'round trip' => alike(DateTime.new($leap.Instant), $leap), 'posix' => equal($leap.posix, $after.posix)) };
law 'a leap second is at 23:59:60 UTC in every zone', pairs-of(@leap-days, @zones), -> $day, $tz { my $leap = DateTime.new($day ~ 'T23:59:60Z');
    my $there = $leap.in-timezone($tz);
    ('second' => equal($there.second, 60), 'equal' => $there == $leap, 'back' => alike($there.utc, $leap), 'Str' => alike(DateTime.new(~$there), $there)) };
law 'a year is 365 or 366 days and its leap seconds long', (1972 .. 2030).list, -> $y {
    equal(DateTime.new(:year($y + 1)).Instant - DateTime.new(:year($y)).Instant,
          (leap($y) ?? 366 !! 365) * 86400 + @leap-days.grep(*.starts-with("$y-")).elems) };

# ---- what is not a time ----

law 'a field out of range is refused',     @posix, -> $p { my ($y, $mo, $d, $h, $mi, $s) = fields(utc($p));
    my &dies = -> &code { (try code()) === Nil && $!.defined };
    ('hour' => dies({ DateTime.new($y, $mo, $d, 24, $mi, $s) }) && dies({ DateTime.new($y, $mo, $d, -1, $mi, $s) }),
     'minute' => dies({ DateTime.new($y, $mo, $d, $h, 60, $s) }) && dies({ DateTime.new($y, $mo, $d, $h, -1, $s) }),
     'second' => dies({ DateTime.new($y, $mo, $d, $h, $mi, 62) }) && dies({ DateTime.new($y, $mo, $d, $h, $mi, -1) }),
     'day' => dies({ DateTime.new($y, $mo, dim($y, $mo) + 1, $h, $mi, $s) }) && dies({ DateTime.new($y, $mo, 0, $h, $mi, $s) }),
     'month' => dies({ DateTime.new($y, 13, $d, $h, $mi, $s) }) && dies({ DateTime.new($y, 0, $d, $h, $mi, $s) }),
     'clone' => dies({ utc($p).clone(hour => 24) }) && dies({ utc($p).clone(minute => 60) }),
     'Str' => dies({ DateTime.new(sprintf '%04d-%02d-%02dT24:%02d:%02dZ', $y, $mo, $d, $mi, $s) })) };
law 'a DateTime cannot be changed',        @posix.head(40), -> $p { my $dt = utc($p);
    my &dies = -> &code { (try code()) === Nil && $!.defined };
    dies({ $dt.year = 2000 }) && dies({ $dt.minute = 30 }) && dies({ $dt.timezone = 0 }) && $dt.posix == $p };
law 'clone changes the fields it is given and no other', triples-of(@posix, (0 .. 23).list, (0 .. 59).list), -> $p, $h, $m { my $dt = utc($p);
    my $c = $dt.clone(hour => $h, minute => $m);
    my $one = $dt.clone(minute => $m);
    $c.hour == $h && $c.minute == $m && $c.second == $dt.second && alike($c.Date, $dt.Date) && $dt.posix == $p && $one.minute == $m && $one.hour == $dt.hour && $one.second == $dt.second && $dt.clone(second => $m + 1/2).second == $m + 1/2 };

# ---- now ----

law 'time, now and DateTime.now agree',    (1 .. 5).list, -> $ { my $t = time; my $n = DateTime.now;
    ('time' => $t ~~ Int, 'now' => (now.to-posix[0] - $t).abs < 5, 'DateTime' => ($n.posix - $t).abs < 5, 'zone' => equal($n.offset, $*TZ) && equal($n.timezone, $*TZ) && $*TZ.defined,
     'utc' => equal(DateTime.now(timezone => 0).offset, 0) && (DateTime.now.utc.posix - $t).abs < 5 && (p((~DateTime.now.utc).substr(0, 19)) - $t).abs < 5, 'Instant' => (DateTime.now.Instant - now).abs < 5, 'new(now)' => (DateTime.new(now).posix - $t).abs < 5,
     'day' => now.Date eqv any(DateTime.now(:timezone(0)).Date, utc($t).Date) && Date.today eqv any($n.Date, DateTime.now.Date), 'Date' => (Date.today - $n.Date).abs <= 1) };

table 'DateTime.Str', pairs-of(@any, (flat @zones, 13, -5, 3661, 45, -45), :n(120)), -> $p, $tz { ~utc($p).in-timezone($tz) };
table 'DateTime.raku', pairs-of((flat @any, @frac), @zones, :n(60)), -> $p, $tz { utc($p).in-timezone($tz).raku };
table 'DateTime.new-str', ('2009-12-31T22:33:44Z', '2009-12-31T22:33:44', '2009-12-31T22:33:44+0000', '2009-12-31T22:33:44+1100', '2012-12-22T07:02:00+12',
    '2012-12-22T07:02:00-00', '2012-12-22T07:02:00+00:', '2012-12-22T07:02:00+0', '2012-12-22T07:02:00+7', '2012-12-22T07:02:00+7:',
    '2015-12-11T20:41:10.5Z', '2015-12-11T20:41:10.987654321Z', '2015-12-11t20:41:10z', '2015-12-11 20:41:10Z', '2015-12-11T20:41Z', '2015-12-11',
    '2015-12-11T20:41:10,5Z', '+9992000-01-01T00:00:00', '-4004-10-23T00:00:00', '1999-01-01T12:10:60', '1998-12-31T23:59:60+0200',
    '1999-01-01T01:59:60+0200', '2016-10-03T20:20:20+42:30', "2016-07-05T00:0\x[308]0:00Z", '2016-07-05T00:00:00+01:60', '2016-07-05T24:00:00Z'),
    -> $s { ~DateTime.new($s) };
table 'DateTime.new-huge', (127317232781632218937129, -127317232781632218937129, 10 ** 12, -(10 ** 12), 253402300800, -62167219201), -> $p { ~utc($p) };

done-laws;
