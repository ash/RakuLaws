# Laws behind roast/S32-temporal/DateTime.t, DateTime-Instant-Duration.t, local.t and time.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

use MONKEY-SEE-NO-EVAL;

# Moments as POSIX seconds: 1970 to 2100, some before 1970, and the edges of days and years.
my @posix  = flat 0, 1, 59, 60, 3599, 3600, 86399, 86400, 951782400, 946684799, 946684800, 915148800, 425865600, 1700000000,
    2147483647, 2147483648, 4102444799, (^200).map({ rnd(4102444800) });
my @before = flat -1, -86400, -86401, (^60).map({ -rnd(6000000000) });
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
my @frac   = (^120).map({ rnd(4102444800) + rnd(1000) / 1000 }).list;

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
     'day-of-week' => equal($dt.day-of-week, ($p div 86400 + 3) mod 7 + 1)) };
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
     'posix' => same($dt.posix, $p.floor), 'real' => equal($dt.posix(:real), $p), 'fields' => fields($dt)[^5] eqv fields(utc($p.floor))[^5],
     'order' => utc($p.floor) <= $dt < utc($p.floor + 1)) };
law 'a second with a fraction, before 1970', (flat -0.5, -1.5, -59.5, -60.5, (^80).map({ -rnd(6000000000) - (1 + rnd(999)) / 1000 })), -> $p { my $dt = utc($p);
    ('second' => equal($dt.second, $p - $p.floor + $p.floor mod 60), 'posix' => same($dt.posix, $p.floor), 'real' => equal($dt.posix(:real), $p),
     'fields' => fields($dt)[^5] eqv fields(utc($p.floor))[^5], 'order' => utc($p.floor) <= $dt < utc($p.floor + 1)) };

# ---- as a string ----

law 'the string is yyyy-mm-ddThh:mm:ssZ',  @posix, -> $p { my $dt = utc($p);
    same-str(~$dt, sprintf('%04d-%02d-%02dT%02d:%02d:%02dZ', |fields($dt))) && same-str($dt.gist, ~$dt) };
law 'the time zone is written +hh:mm, -hh:mm or Z', pairs-of(@posix, @zones), -> $p, $tz { my $dt = utc($p).in-timezone($tz);
    same-str(~$dt, sprintf('%04d-%02d-%02dT%02d:%02d:%02d', |fields($dt)) ~ zone-str($tz)) };
law 'a fraction of a second is written with six digits', @frac.grep({ $_ != .floor }).list, -> $p { my $dt = utc($p);
    same-str(~$dt, sprintf('%04d-%02d-%02dT%02d:%02d:%09.6fZ', |fields($dt))) };
law 'DateTime.new(~dt) is dt',             pairs-of(@any, @zones), -> $p, $tz { my $dt = utc($p).in-timezone($tz);
    my $back = DateTime.new(~$dt);
    ('same' => alike($back, $dt), 'offset' => equal($back.offset, $tz), 'Str' => same-str(~$back, ~$dt)) };
law 'the forms of a time zone in a string: +hhmm, +hh:mm, +hh', pairs-of(@posix, @zones), -> $p, $tz { my $dt = utc($p).in-timezone($tz);
    my $base = (~$dt).substr(0, 19);
    my ($sign, $h, $m) = $tz < 0 ?? '-' !! '+', $tz.abs div 3600, $tz.abs div 60 mod 60;
    ('+hhmm' => alike(DateTime.new($base ~ sprintf('%s%02d%02d', $sign, $h, $m)), $dt),
     '+hh:mm' => alike(DateTime.new($base ~ sprintf('%s%02d:%02d', $sign, $h, $m)), $dt),
     '+hh' => $m != 0 || alike(DateTime.new($base ~ sprintf('%s%02d', $sign, $h)), $dt),
     'none is UTC' => equal(DateTime.new($base).offset, 0) && same-str((~DateTime.new($base)).substr(0, 19), $base),
     ':timezone' => alike(DateTime.new($base, timezone => $tz), $dt)) };
law 'dt.raku.EVAL is dt',                  pairs-of((flat @any, @frac), @zones), -> $p, $tz { my $dt = utc($p).in-timezone($tz);
    alike(EVAL($dt.raku), $dt) };
law 'hh-mm-ss and the date spellings',     pairs-of(@posix, @zones), -> $p, $tz { my $dt = utc($p).in-timezone($tz);
    ('hh-mm-ss' => same-str($dt.hh-mm-ss, sprintf('%02d:%02d:%02d', $dt.hour, $dt.minute, $dt.second)),
     'yyyy-mm-dd' => same-str($dt.yyyy-mm-dd, ~$dt.Date), 'dd-mm-yyyy' => same-str($dt.dd-mm-yyyy, $dt.Date.dd-mm-yyyy),
     'mm-dd-yyyy' => same-str($dt.mm-dd-yyyy, $dt.Date.mm-dd-yyyy)) };
law 'a formatter is what writes it',       pairs-of(@posix, @zones), -> $p, $tz {
    my &f = { .day ~ '/' ~ .month ~ '/' ~ .year ~ ' ' ~ .second ~ 's' ~ .minute ~ 'm' ~ .hour ~ 'h' };
    my $plain = utc($p).in-timezone($tz);
    my $want = "{$plain.day}/{$plain.month}/{$plain.year} {$plain.second}s{$plain.minute}m{$plain.hour}h";
    ('new' => same-str(~DateTime.new($p, timezone => $tz, formatter => &f), $want),
     'Instant' => same-str(~DateTime.new(Instant.from-posix($p), timezone => $tz, formatter => &f), $want),
     'Str' => same-str(~DateTime.new(~$plain, formatter => &f), $want), 'clone' => same-str(~$plain.clone(formatter => &f), $want)) };

# ---- time zones ----

law 'in-timezone keeps the moment and changes the clock', pairs-of(@any, @zones), -> $p, $tz { my $dt = utc($p).in-timezone($tz);
    ('posix' => same($dt.posix, $p), 'equal' => $dt == utc($p), 'offset' => equal($dt.offset, $tz) && equal($dt.timezone, $tz),
     'clock' => fields($dt) eqv fields(utc($p + $tz)), 'new' => alike(DateTime.new($p, timezone => $tz), $dt),
     'Instant' => $dt.Instant == utc($p).Instant) };
law 'the last in-timezone is the one that counts', triples-of(@any, @zones, @zones), -> $p, $a, $b {
    alike(utc($p).in-timezone($a).in-timezone($b), utc($p).in-timezone($b)) };
law 'utc is in-timezone(0)',               pairs-of(@any, @zones), -> $p, $tz { my $dt = utc($p).in-timezone($tz);
    alike($dt.utc, $dt.in-timezone(0)) && alike($dt.utc, utc($p)) };
law 'a clock time in a zone is that many seconds from the same clock time in UTC', pairs-of(@posix, @zones), -> $p, $tz {
    my ($y, $mo, $d, $h, $mi, $s) = fields(utc($p));
    ('positional' => equal(DateTime.new($y, $mo, $d, $h, $mi, $s, timezone => $tz).posix, $p - $tz),
     'named' => equal(DateTime.new(:year($y), :month($mo), :day($d), :hour($h), :minute($mi), :second($s), :timezone($tz)).posix, $p - $tz),
     'clone' => equal(utc($p).clone(timezone => $tz).posix, $p - $tz)) };
law 'offset-in-minutes and offset-in-hours', pairs-of(@posix, @zones), -> $p, $tz { my $dt = utc($p).in-timezone($tz);
    equal($dt.offset-in-minutes, $tz / 60) && equal($dt.offset-in-hours, $tz / 3600) };
law 'an offset with seconds moves the clock by seconds too', pairs-of(@posix, (flat 13, -5, 3661, -529402, (^30).map({ rnd(100001) - 50000 }))), -> $p, $tz {
    my $dt = utc($p).in-timezone($tz);
    fields($dt) eqv fields(utc($p + $tz)) && equal($dt.offset, $tz) && $dt == utc($p) };
law 'local is in-timezone($*TZ), and utc brings it back', @any, -> $p { my $dt = utc($p);
    ('zone' => equal($dt.local.offset, $*TZ), 'same' => alike($dt.local, $dt.in-timezone($*TZ)), 'back' => alike($dt.local.utc, $dt)) };

# ---- order ----

law 'DateTimes are ordered as their moments, whatever their zones', triples-of(@posix, @posix, @zones), -> $p, $q, $tz {
    my ($a, $b) = utc($p).in-timezone($tz), utc($q);
    ('==' => ($a == $b) == ($p == $q), '!=' => ($a != $b) == ($p != $q), '<' => ($a < $b) == ($p < $q), '<=' => ($a <= $b) == ($p <= $q),
     '>' => ($a > $b) == ($p > $q), '>=' => ($a >= $b) == ($p >= $q), '<=>' => ($a <=> $b) === ($p <=> $q)) };
# Moments less than a day apart, so that the zone decides which clock reads later.
my @near = flat 0, 1, -1, 3600, -3600, (^40).map({ rnd(172801) - 86400 });
law 'cmp, before and after order DateTimes as <=> does', triples-of(@posix, @near, @zones), -> $p, $delta, $tz {
    my $q = $p + $delta;
    my ($a, $b) = utc($p).in-timezone($tz), utc($q);
    ('cmp' => ($a cmp $b) === ($p <=> $q), 'before' => ($a before $b) == ($p < $q), 'after' => ($a after $b) == ($p > $q)) };
law 'the same moment in two zones is equal', triples-of(@any, @zones, @zones), -> $p, $a, $b {
    my ($x, $y) = utc($p).in-timezone($a), utc($p).in-timezone($b);
    $x == $y && ($x <=> $y) === Same && !($x < $y) && !($x > $y) };
law 'a DateTime matches the Date it falls on, in its own zone', pairs-of(@any, @zones), -> $p, $tz { my $dt = utc($p).in-timezone($tz);
    ('same day' => so($dt ~~ $dt.Date), 'next day' => !($dt ~~ $dt.Date + 1), 'Date' => alike($dt.Date, Date.new($dt.year, $dt.month, $dt.day)),
     'new' => alike(Date.new($dt), $dt.Date)) };

# ---- later and earlier ----

law 'later in seconds: that many seconds on', pairs-of(@recent, @n), -> $p, $n { my $dt = utc($p);
    equal($dt.later(seconds => $n).posix, $p + $n) && alike($dt.later(second => $n), $dt.later(seconds => $n)) };
law 'later in minutes: 60 seconds each',   pairs-of(@recent, @hours), -> $p, $n { my $dt = utc($p);
    equal($dt.later(minutes => $n).posix, $p + 60 * $n) && alike($dt.later(minute => $n), $dt.later(minutes => $n)) };
law 'later in hours: 3600 seconds each',   pairs-of(@recent, @hours), -> $p, $n { my $dt = utc($p);
    equal($dt.later(hours => $n).posix, $p + 3600 * $n) && alike($dt.later(hour => $n), $dt.later(hours => $n)) };
law 'later gives a time of day that exists', triples-of(@recent, @hours, <seconds minutes hours days>), -> $p, $n, $unit {
    my $l = utc($p).later(|($unit => $n));
    0 <= $l.hour < 24 && 0 <= $l.minute < 60 && 0 <= $l.second < 60 };
law 'later in days and weeks: the date moves, the clock stays', triples-of(@any, @small, @zones), -> $p, $n, $tz { my $dt = utc($p).in-timezone($tz);
    my ($d, $w) = $dt.later(days => $n), $dt.later(weeks => $n);
    ('days' => alike($d.Date, $dt.Date + $n) && same-str($d.hh-mm-ss, $dt.hh-mm-ss), 'weeks' => alike($w.Date, $dt.Date + 7 * $n) && same-str($w.hh-mm-ss, $dt.hh-mm-ss),
     'zone' => equal($d.offset, $tz), 'posix' => equal($d.posix, $p + 86400 * $n),
     'singular' => alike($dt.later(day => $n), $d) && alike($dt.later(week => $n), $w)) };
law 'later in months and years: as the Date moves, the clock stays', triples-of(@any, @months, @zones), -> $p, $k, $tz { my $dt = utc($p).in-timezone($tz);
    my ($m, $y) = $dt.later(months => $k), $dt.later(years => $k);
    ('months' => alike($m.Date, $dt.Date.later(months => $k)) && same-str($m.hh-mm-ss, $dt.hh-mm-ss),
     'years' => alike($y.Date, $dt.Date.later(years => $k)) && same-str($y.hh-mm-ss, $dt.hh-mm-ss), 'zone' => equal($m.offset, $tz) && equal($y.offset, $tz)) };
law 'earlier is later with the sign changed', triples-of(@recent, @small, <seconds minutes hours days weeks months years>), -> $p, $n, $unit { my $dt = utc($p);
    alike($dt.earlier(|($unit => $n)), $dt.later(|($unit => -$n))) };
law 'later then earlier comes back, for units of fixed length', triples-of(@recent, @small, <seconds minutes hours days weeks>), -> $p, $n, $unit { my $dt = utc($p);
    alike($dt.later(|($unit => $n)).earlier(|($unit => $n)), $dt) };

# ---- Instant and Duration ----

law 'dt.Instant.DateTime is dt in UTC',    pairs-of(@any, @zones), -> $p, $tz { my $dt = utc($p).in-timezone($tz);
    ('type' => $dt.Instant ~~ Instant, 'back' => alike($dt.Instant.DateTime, utc($p)), 'new' => alike(DateTime.new($dt.Instant, timezone => $tz), $dt)) };
law 'Instant.from-posix(p).to-posix is p, and not a leap second', @posix, -> $p { my $i = Instant.from-posix($p);
    ('posix' => equal($i.to-posix[0], $p), 'not leap' => $i.to-posix[1] === False, 'DateTime' => equal($i.DateTime.posix, $p),
     'round trip' => $i.DateTime.Instant == $i, 'Date' => alike($i.Date, utc($p).Date)) };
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
law 'Duration arithmetic is the arithmetic of its seconds', pairs-of(@thousandths, @thousandths), -> $a, $b { my $d = Duration.new($a);
    ('-' => alike($d - $b, Duration.new($a - $b)), '+' => alike($d + Duration.new($b), Duration.new($a + $b)), 'tai' => equal($d.tai, $a),
     '%' => $b == 0 || alike($d % $b, Duration.new($a % $b)), 'raku' => alike(EVAL($d.raku), $d), 'narrow' => same($d.narrow, $a.narrow)) };

# ---- leap seconds ----

my @leap-days = <1972-06-30 1972-12-31 1973-12-31 1974-12-31 1975-12-31 1976-12-31 1977-12-31 1978-12-31 1979-12-31 1981-06-30 1982-06-30
    1983-06-30 1985-06-30 1987-12-31 1989-12-31 1990-12-31 1992-06-30 1993-06-30 1994-06-30 1995-12-31 1997-06-30 1998-12-31 2005-12-31
    2008-12-31 2012-06-30 2015-06-30 2016-12-31>;
my @half-years = (1972 .. 2024).map({ "$_-06-30", "$_-12-31" }).flat.list;
law 'second 60 exists on the days with a leap second and on no other', @half-years, -> $day {
    (try DateTime.new($day ~ 'T23:59:60Z')).defined == so($day eq any(@leap-days)) };
law 'a leap second lies between 23:59:59 and the next midnight', @leap-days, -> $day {
    my ($before, $leap, $after) = DateTime.new($day ~ 'T23:59:59Z'), DateTime.new($day ~ 'T23:59:60Z'), (Date.new($day) + 1).DateTime;
    ('order' => $before < $leap < $after, 'Instants' => $leap.Instant - $before.Instant == 1 && $after.Instant - $leap.Instant == 1,
     'later' => alike($before.later(seconds => 1), $leap) && alike($leap.later(seconds => 1), $after), 'earlier' => alike($after.earlier(seconds => 1), $leap),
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
    $c.hour == $h && $c.minute == $m && $c.second == $dt.second && alike($c.Date, $dt.Date) && $dt.posix == $p };

# ---- now ----

law 'time, now and DateTime.now agree',    (1 .. 5).list, -> $ { my $t = time; my $n = DateTime.now;
    ('time' => $t ~~ Int, 'now' => (now.to-posix[0] - $t).abs < 5, 'DateTime' => ($n.posix - $t).abs < 5, 'zone' => equal($n.offset, $*TZ),
     'utc' => equal(DateTime.now(timezone => 0).offset, 0), 'Date' => (Date.today - $n.Date).abs <= 1) };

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
