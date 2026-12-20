# Laws behind roast/S32-temporal/DateTime.t, Date.t, DateTime-Instant-Duration.t, juliandate.t and
# local.t: fractions of a second, leap seconds and far years.
# Expected values come from the day count of the Gregorian calendar, worked out here with Ints.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

sub leap($y)    { $y %% 4 && ($y % 100 != 0 || $y %% 400) }
sub dim($y, $m) { $m == 2 ?? (leap($y) ?? 29 !! 28) !! (31, 0, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31)[$m - 1] }
# Days since 1970-01-01, and back, for any year.
sub days($y, $m, $d) { my $a = $y - ($m <= 2); my $e = $a div 400; my $yo = $a - $e * 400; my $do = (153 * ($m + ($m > 2 ?? -3 !! 9)) + 2) div 5 + $d - 1; $e * 146097 + $yo * 365 + $yo div 4 - $yo div 100 + $do - 719468 }
sub civil($n) { my $z = $n + 719468; my $e = $z div 146097; my $do = $z - $e * 146097; my $yo = ($do - $do div 1460 + $do div 36524 - $do div 146096) div 365; my $dy = $do - (365 * $yo + $yo div 4 - $yo div 100); my $mp = (5 * $dy + 2) div 153; my $m = $mp + ($mp < 10 ?? 3 !! -9); ($yo + $e * 400 + ($m <= 2), $m, $dy - (153 * $mp + 2) div 5 + 1) }
sub year-str($y) { 0 <= $y <= 9999 ?? $y.fmt('%04d') !! $y.fmt('%+05d') }
sub date-str($n) { my ($y, $m, $d) = civil($n); "{ year-str($y) }-{ $m.fmt('%02d') }-{ $d.fmt('%02d') }" }
sub zone-str($tz) { $tz == 0 ?? 'Z' !! sprintf('%s%02d:%02d', $tz < 0 ?? '-' !! '+', $tz.abs div 3600, $tz.abs div 60 mod 60) }
sub dt-str($p, $tz = 0) { my $q = $p + $tz; date-str($q div 86400) ~ sprintf('T%02d:%02d:%02d', $q mod 86400 div 3600, $q mod 3600 div 60, $q mod 60) ~ zone-str($tz) }
sub utc($p) { DateTime.new($p) }
sub at($s) { DateTime.new($s) }

my @posix = (0, 951782400, 1330473600, 1483228800, 1234567890, |(^25).map({ rnd(2000000000) })).List;
my @zones = (0, 3600, -3600, 19800, -12600, 7200, -7200, 45900, -14400).List;
my @leap-days = <1972-06-30 1972-12-31 1975-12-31 1981-06-30 1987-12-31 1997-06-30 1998-12-31 2005-12-31 2008-12-31 2012-06-30 2015-06-30 2016-12-31>.map(~*).List;
my @fraction = (1/2, 1/5, 2/7, 1/8, 0.14159, 0.987654321, 0.000001, 0.3, |(^12).map({ (1 + rnd(999999)) / 1000000 })).List;

# ---- fractions of a second ----

law 'DateTime.new of an Instant keeps the fraction, in a leap second too', (|(|('2005-12-31' X (0.5, 0.2)),), |pairs-of((|@leap-days, '2001-09-09', '2005-12-30'), @fraction, :n(70))).List, -> $day, $f { my $next = (Date.new($day) + 1).DateTime; my $s = $day eq any(@leap-days) ?? 60 !! 59;
    (($s, at($day ~ 'T23:59:' ~ $s ~ 'Z')), (59, at($day ~ 'T23:59:59Z')), (0, $next)).map(-> ($sec, $whole) { my $x = DateTime.new($whole.Instant + $f); ~$sec => near($x.second, $sec + $f, :tol(1e-8)) && same($x.whole-second, $sec) && $x.minute == $whole.minute && $x.Date eqv $whole.Date }).List };
law 'the difference of two Instants keeps the fraction, whatever the zones', (|((441763200, 2/7, 0), (441763203, 0.14159, 0), (441763215, 0.5, 5), (1104546133, 0.1, 2095), (951782400, 2/7, 0), (1330473600, 0.14159, -12600), (1234567890, 0.1, 19800), (1234567890, 1/2, 12600)), |triples-of(@posix, @fraction, @zones, :n(100))).List, -> $p, $f, $tz { my $a = utc($p); my $b = utc($p + $f).in-timezone($tz); ('Instants' => near($b.Instant - $a.Instant, $f, :tol(1e-8)), 'DateTimes' => near(+($b - $a), $f, :tol(1e-8)), 'zone' => near($b.second, ($p + $tz) mod 60 + $f, :tol(1e-8))) };
law 'minus, plus and the Unicode minus with a fractional Duration, in other zones', (|((1448000000, 0.987654321, (3600, -7200)), (1448000000, 1/2, (0, 19800))), |triples-of(@posix, @fraction, pairs-of(@zones, @zones, :n(40)), :n(100))).List, -> $p, $f, $two { my ($u, $v) = $two; my $a = utc($p).in-timezone($u); my $d = Duration.new($f + 3); my $b = DateTime.new($p + 3 + $f, timezone => $v);
    ('-' => alike($b - $a, $d) && alike($b − $a, $d), '- Duration' => alike($b - $d, $a.in-timezone($v)) && alike($b − $d, $a.in-timezone($v)), '+' => alike($a + $d, $b.in-timezone($u)) && alike($d + $a, $b.in-timezone($u))) };
law 'later and earlier by a fraction of a second', pairs-of((-2865974400, |@posix), (0.7, 0.007, 2.707, 1.5, 59.25, 61.001).list), -> $p, $f { my $up = ($p + $f).floor; my $down = ($p - $f).floor; my &with = -> $q, $t { my $x = utc($q); $x.clone(second => $x.second + $t - $q) };
    ('later' => alike(utc($p).later(second => $f), with($up, $p + $f)), 'earlier' => $p == 1483228800 || alike(utc($p).earlier(seconds => $f), with($down, $p - $f))) }; # a leap second lies just before that one
law 'a Duration of any size and fraction can be added', (^60).map({ (rnd(2000000000), rnd(10 ** 9) / (1 + rnd(10 ** 6)), rnd-bits(53) / 2e0 ** 40) }).List, -> $p, $r, $n { my $a = utc($p) + Duration.new($r); my $b = utc($p) + Duration.new($n); $a ~~ DateTime && near($a - utc($p), $r, :tol(1e-6)) && $b ~~ DateTime && near($b - utc($p), $n, :tol(1e-6)) };
law 'a second is kept to the nanosecond, and written with six digits', (|((1449866460, 10, 987654321), (-14226180, 32, 987654321)), |triples-of(@posix, (0 .. 59).list, (987654321, 1000, 999999001, 123456789, 500000000, |(^20).map({ 1000 + rnd(10 ** 9 - 2000) }).eager).grep(* % 1000 != 500).eager.list)).List, -> $p, $s, $n { my $head = dt-str($p).substr(0, 17); my $nine = $n.fmt('%09d'); my $text = $head ~ $s.fmt('%02d') ~ '.' ~ $nine; my $x = at($text ~ 'Z'); my ($day, $t) = $head.split('T');
    my $y = DateTime.new(date => Date.new($day), hour => $t.substr(0, 2).Int, minute => $t.substr(3, 2).Int, second => $s + $n / 10 ** 9);
    ('string' => same-str(~$x, $head ~ $s.fmt('%02d') ~ '.' ~ (($n + 500) div 1000).fmt('%06d') ~ 'Z'), 'second' => equal($x.second, $s + $n / 10 ** 9), 'named' => equal($y.second, $s + $n / 10 ** 9) && same-str(~$y, ~$x), 'comma' => alike(at($text.subst('.', ',') ~ 'Z'), $x)) };
law 'a tiny second can be written',                ((.000001, '000001'), (.5, '500000'), (1/8, '125000')).list, -> $s, $six { same-str(DateTime.new(2020, 3, 10, 11, 38, $s).Str, "2020-03-10T11:38:00.{$six}Z") };

# ---- leap seconds ----

law 'a fraction after 60 is a leap second too: on those days, at that minute, in any zone', (|(('1997-12-31', 0, 0.9), ('1997-06-30', 0, 0.9), ('1998-12-31', 3600, 0.9), ('1998-12-31', 7200, 0.9), ('1998-12-31', -7200, 0.9), ('2008-12-31', 0, 0.5)), |triples-of((|@leap-days, '1997-12-31', '1998-06-30', '1999-01-01'), @zones, (0.9, 0.5, 0).list, :n(90))).List, -> $day, $tz, $f { my ($y, $m, $d) = $day.split('-').map(*.Int); my $q = days($y, $m, $d) * 86400 + 86340 + $tz; my ($ly, $lm, $ld) = civil($q div 86400); my $ok = $day eq any(@leap-days); my $s = $f ?? 60 + $f !! 60;
    my &make = -> $h, $min { DateTime.new(:year($ly), :month($lm), :day($ld), :hour($h), :minute($min), :second($s), :timezone($tz)) };
    my ($h, $min) = $q mod 86400 div 3600, $q mod 3600 div 60;
    ('there' => $ok ?? make($h, $min).whole-second == 60 && equal(make($h, $min).second, $s) !! throws-a({ make($h, $min) }), 'another hour' => throws-a({ make(($h + 1) % 24, $min) }), 'another minute' => throws-a({ make($h, ($min + 1) % 60) })) };
law 'second 60 in a string: only where UTC reads 23:59 of such a day', (|pairs-of(@leap-days, @zones, :n(40)), ('1998-12-31', 7200), ('1997-06-30', -7200)).List, -> $day, $tz { my ($y, $m, $d) = $day.split('-').map(*.Int); my $p = days($y, $m, $d) * 86400 + 86340; my $s = dt-str($p, $tz).subst(':00' ~ zone-str($tz), ':60' ~ zone-str($tz)); my $wrong = $day ~ 'T23:59:60' ~ zone-str($tz);
    ('right' => at($s).second == 60 && same-str(~at($s), $s) && alike(at($s.subst(/ <[+-]> \d\d <( ':' )> \d\d $/, '')), at($s)) && same-str(~at($s).utc, $day ~ 'T23:59:60Z'), 'same clock, other zone' => $tz == 0 || throws-a({ at($wrong) }), 'other times' => throws-a({ at($day ~ 'T12:10:60Z') }) && throws-a({ at($day ~ 'T23:58:60Z') }) && throws-a({ at($day ~ 'T22:59:60Z') }) && throws-a({ at($day ~ 'T23:59:61Z') }),
     'hh-mm-ss' => same-str(at($day ~ 'T23:59:60Z').hh-mm-ss, '23:59:60') && same-str((Date.new($day) + 1).DateTime.earlier(:1second).hh-mm-ss, '23:59:60')) };
law 'local and utc keep a leap second, whatever $*TZ is', (@leap-days X @zones).map(*.List).List, -> $day, $tz { my $*TZ = $tz; my $leap = at($day ~ 'T23:59:60Z'); ('utc' => same-str(~$leap.local.utc, $day ~ 'T23:59:60Z'), 'second' => equal($leap.local.second, 60), 'offset' => equal($leap.local.offset, $tz),
    'made there' => do { my $q = days(|$day.split('-').map(*.Int)) * 86400 + 86340 + $tz; same-str(~DateTime.new(|civil($q div 86400), $q mod 86400 div 3600, $q mod 3600 div 60, 60, timezone => $*TZ).utc, $day ~ 'T23:59:60Z') },
    'bogus' => $tz == 0 || throws-a({ DateTime.new(|$day.split('-').map(*.Int), 23, 59, 60, timezone => $*TZ) })) };
law 'a move in days or years from a leap second clips to 59, unless it lands on another', (@leap-days X (1, 2, -1, 3, -3)).map(*.List).List, -> $day, $n { my $leap = at($day ~ 'T23:59:60Z'); my sub want($date) { my $s = ~$date; $s ~ ($s eq any(<1972-06-30 1972-12-31 1973-12-31 1974-12-31 1975-12-31 1976-12-31 1977-12-31 1978-12-31 1979-12-31 1981-06-30 1982-06-30 1983-06-30 1985-06-30 1987-12-31 1989-12-31 1990-12-31 1992-06-30 1993-06-30 1994-06-30 1995-12-31 1997-06-30 1998-12-31 2005-12-31 2008-12-31 2012-06-30 2015-06-30 2016-12-31>) ?? 'T23:59:60Z' !! 'T23:59:59Z') }
    my ($y, $m, $d) = $day.split('-').map(*.Int); my $next = Date.new($y + $n, $m, $d); my $near = Date.new($day) + $n; ('days' => same-str(~$leap.later(day => $n), want($near)), 'years' => same-str(~$leap.later(years => $n), want($next)), 'earlier' => same-str(~$leap.earlier(days => -$n), want($near))) };
law 'day-fraction counts the seconds of the day, 86401 of them when there is a leap second', ((|@leap-days.head(6), '2001-01-01', '1972-06-29', '2016-02-29') X ((0, 0, 0), (12, 0, 0), (6, 30, 15), (23, 59, 59)).map({ $(.List) })).map(*.List).List, -> $day, $t { my $all = $day eq any(@leap-days) ?? 86401 !! 86400; same(DateTime.new(|$day.split('-').map(*.Int), |$t).day-fraction, ($t[0] * 3600 + $t[1] * 60 + $t[2]) / $all) };

# ---- far years ----

my @far = (536106031, -537643699, 10 ** 9, -(10 ** 9), 10 ** 12, -(10 ** 12), 3, -800000, 4000000).List;
law 'a huge number of days or years moves the date exactly', (@posix.head(7) X @far).map(*.List).List, -> $p, $n { my ($y, $m, $d) = civil($p div 86400); my $date = Date.new($y, $m, $d); my $clip = $d min dim($y + $n, $m); my sub want($yy) { "{ year-str($yy) }-{ $m.fmt('%02d') }-{ $clip.fmt('%02d') }" }
    ('Date, days' => same-str(~$date.later(days => $n), date-str($p div 86400 + $n)) && same-str(~$date.earlier(days => -$n), date-str($p div 86400 + $n)), 'Date, years' => same-str(~$date.later(years => $n), want($y + $n)), 'DateTime, days' => same-str(~utc($p).later(days => $n), dt-str($p + 86400 * $n))) };
law 'a Date and a DateTime of a far year are exact, written with the sign of the year', (-13_000_000_000, 13_000_000_000, 9992000, -4004, 10000, -1, 0, 9999).list, -> $y { my $s = year-str($y); my $date = Date.new($y, 3, 1);
    ('Date' => same-str(~$date, "$s-03-01") && equal($date.daycount, days($y, 3, 1) + 40587), 'string' => same-str(~at("$s-10-23T00:00:00"), "$s-10-23T00:00:00Z") && equal(at("$s-10-23T01:02:03").posix, days($y, 10, 23) * 86400 + 3723), 'Date string' => alike(Date.new("$s-03-01"), $date)) };
law 'a huge POSIX time',                          (127317232781632218937129, -127317232781632218937129, 10 ** 15, 253402300800, -62167219201, 2 ** 70).list, -> $p { same-str(~utc($p), dt-str($p)) && ($p.abs > 2 ** 60 || same($p, utc($p).posix)) };

done-laws;
