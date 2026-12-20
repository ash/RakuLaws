# Laws behind roast/S32-temporal/DateTime.t, Date.t, DateTime-Instant-Duration.t: every
# constructor, subclasses, formatters, and what is refused.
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
@posix = (|@posix, 441763200, 1455926400, 1456005187, 1547769600, 1582156800, 1577577600, 1475007600, 1234567890, 946684799).List; # 1984-01-01, 2016-02-20 and 21:53:07 of it, 2019-01-18, 2020-02-20, 2019-12-29, the last second of 1999
my @zones = (0, 3600, -3600, 19800, -12600, 7200, -7200, 45900).List;
my @leap-days = <1972-06-30 1972-12-31 1975-12-31 1981-06-30 1987-12-31 1997-06-30 1998-12-31 2005-12-31 2008-12-31 2012-06-30 2015-06-30 2016-12-31>.map(~*).List;
my @fraction = (1/2, 1/5, 2/7, 1/8, 0.14159, 0.987654321, 0.000001, 0.3, |(^12).map({ (1 + rnd(999999)) / 1000000 })).List;

# ---- every constructor ----

class FooDate is Date { has $.foo; method day { callsame } }
class FooDateTime is DateTime { has $.foo }
role Seven { has @.a = 7, 8, 9 }
class BarDate is Date does Seven { }
class BarDateTime is DateTime does Seven { }
law 'a subclass keeps its type and its attribute, from every constructor', @posix, -> $p { my ($y, $m, $d) = civil($p div 86400); my ($h, $mi, $s) = $p mod 86400 div 3600, $p mod 3600 div 60, $p mod 60; my @all = FooDateTime.new($y, $m, $d, $h, $mi, $s, foo => 42), FooDateTime.new(dt-str($p), foo => 42), FooDateTime.new(:year($y), :month($m), :day($d), :hour($h), :minute($mi), :second($s), :foo(42)), FooDateTime.new(date => Date.new($y, $m, $d), hour => $h, minute => $mi, second => $s, foo => 42);
    (|@all.kv.map(-> $i, $x { "DateTime $i" => $x.WHAT === FooDateTime && $x ~~ DateTime && $x.foo == 42 && same-str(~$x, dt-str($p)) && $x.year === $y && $x.month === $m && $x.day === $d && $x.hour === $h && $x.minute === $mi && $x.second == $s }),
     'later' => so((1, 2).map({ my $x = FooDateTime.new($y, $m, $d, $h, $mi, $s); (^2).map({ ~$x.later(:1day) eq dt-str($p + 86400) && ~$x.earlier(:2hours) eq dt-str($p - 7200) }).all.so }).all)) };
law 'succ, pred and + on a subclass of Date, asked first and asked again', @posix, -> $p { my $n = $p div 86400; my $x = FooDate.new(date-str($n)); my $y = FooDate.new(date-str($n)); my $z = FooDate.new(date-str($n)); so (^2).map({ same-str(~$x.pred, date-str($n - 1)) && same-str(~$y.succ, date-str($n + 1)) && same-str(~($z + 1), date-str($n + 1)) }).all };
law 'a role gives its attributes to a subclass of Date and DateTime', [1], -> $ { ('Date' => alike(BarDate.today.a.List, (7, 8, 9)) && alike(BarDate.new('2016-02-20').a.List, (7, 8, 9)), 'DateTime' => alike(BarDateTime.now.a.List, (7, 8, 9)) && alike(BarDateTime.new(2016, 2, 20, 21, 53, 7).a.List, (7, 8, 9))) };
law 'the fields are Ints, however it is made and with a fraction too', (@posix.head(10) X @fraction.head(4)).map(*.List).List, -> $p, $f { my ($y, $m, $d) = civil($p div 86400); my $x = DateTime.new(:year($y), :month($m), :day($d), :hour(13), :second($f)); my @all = 'named' => $x, 'clone' => $x.clone(second => 1/3), 'clone hour' => $x.clone(hour => 13, second => 1/3), 'Int' => utc($p), 'Instant' => DateTime.new($x.Instant), 'now' => DateTime.new(now), 'Str' => at(~$x), 'in-timezone' => $x.in-timezone(3600), 'week' => $x.truncated-to('week'), 'DateTime.now' => DateTime.now;
    @all.map(-> $q { $q.key => so((.year, .month, .day, .hour, .minute, .whole-second).map({ .WHAT === Int }).all) given $q.value }).List };
law 'DateTime(x) and Date(x) are what new makes of x', @posix, -> $p { my $i = Instant.from-posix($p + 1/4); my $s = dt-str($p); ('Instant' => alike(DateTime($i), DateTime.new($i)) && same-str(~DateTime($i), $s.subst('Z', '.250000Z')), 'Str' => alike(DateTime($s), utc($p)), 'Date' => alike(Date($i), Date.new($i)) && same-str(~Date($i), date-str($p div 86400)), 'Date of a string' => alike(Date(date-str($p div 86400)), utc($p).Date)) };
law 'the type objects convert to each other, and a DateTime is its own DateTime', @posix.head(5), -> $p { my $x = utc($p); ('Date' => DateTime.Date === Date, 'DateTime' => DateTime.DateTime === DateTime, 'itself' => $x.DateTime === $x && alike($x.DateTime, $x), 'Instant' => throws-a({ Instant.Date })) };
law 'later and earlier with a list of units do one after the other', (|((1483228800, 2, 30), (1234567890, 2, 30)), |triples-of(@posix, (0 .. 30).list, (0 .. 90).list)).List, -> $p, $h, $m { my $x = utc($p); ('two' => alike($x.later((hours => $h, minutes => $m)), utc($p + 3600 * $h + 60 * $m)), 'earlier' => alike($x.earlier((hours => $h, minutes => $m)), utc($p - 3600 * $h - 60 * $m)), 'order' => alike($x.later((months => 1, days => $h)), $x.later(months => 1).later(days => $h)), 'one' => alike($x.later((days => $h,)), utc($p + 86400 * $h))) };

# ---- formatters ----

my &compact = { sprintf '%04d%02d%02d', .year, .month, .day };
sub plain($n) { my ($y, $m, $d) = civil($n); sprintf '%04d%02d%02d', $y, $m, $d }
law 'a Date keeps its formatter', @posix, -> $p { my $n = $p div 86400; my ($y, $m, $d) = civil($n); my $x = Date.new($y, $m, $d, formatter => &compact); my $first = days($y, $m, 1);
    ('three numbers' => same-str(~$x, plain($n)), 'string' => same-str(~Date.new(date-str($n), formatter => &compact), plain($n)), 'Instant' => same-str(~Date.new(Instant.from-posix($p), formatter => &compact), plain($n)), 'named' => same-str(~Date.new(:year($y), :month($m), :day($d), formatter => &compact), plain($n)),
     'first and last in month' => same-str(~$x.first-date-in-month, plain($first)) && same-str(~$x.last-date-in-month, plain($first + dim($y, $m) - 1)), 'succ' => same-str(~$x.succ, plain($n + 1)) && same-str(~$x.pred, plain($n - 1)) && same-str(~($x + 40), plain($n + 40)), 'range' => same-str(~($x .. $x.later(:3days)), (^4).map({ plain($n + $_) }).join(' ')), 'sequence' => same-str(($x ... $x.later(:3days)).join(' '), (^4).map({ plain($n + $_) }).join(' '))) };
law 'DateTime.now takes a zone and a formatter',  (0, 3600, 79200, -18000).list, -> $tz { my &f = { "{ .posix }|{ .offset }|{ .hour }" }; my $before = time; my $x = DateTime.now(timezone => $tz, formatter => &f); my $after = time; my ($p, $o, $h) = (~$x).split('|')».Int; $before <= $p <= $after && $o == $tz && $h == ($p + $tz) mod 86400 div 3600 };
law 'nothing of a DateTime or a Date can be assigned', @posix.head(5), -> $p { my $x = utc($p); my $d = $x.Date; ('formatter' => throws-a({ $x.formatter = { .hour } }), 'fields' => throws-a({ $x.year = 2000 }) && throws-a({ $x.second = 1 }) && throws-a({ $x.timezone = 0 }) && throws-a({ $d.day = 1 }) && throws-a({ $d.formatter = { .day } }), 'same' => same-str(~$x, dt-str($p))) };

# ---- what is refused ----

# Make one from three numbers or six, as a string, by name, by clone and from a Date.
sub refused-everywhere($y, $m, $d, $h, $mi, $s) { my $text = sprintf '%04d-%02d-%02dT%02d:%02d:%02d', $y, $m, $d, $h, $mi, $s;
    my $day-ok = 1 <= $m <= 12 && 1 <= $d <= dim($y, $m); my $good = DateTime.new(2000, 1, 1, 0, 0, 0);
    (|('string' => throws-a({ at($text) }) if so((1, 1).all) && $s == $s.Int && $m >= 0 && $s >= 0 && $mi >= 0 && $h >= 0 && $d >= 0), 'numbers' => throws-a({ DateTime.new($y, $m, $d, $h, $mi, $s) }), 'named' => throws-a({ DateTime.new(:year($y), :month($m), :day($d), :hour($h), :minute($mi), :second($s)) }),
     'clone' => throws-a({ $good.clone(:year($y), :month($m), :day($d), :hour($h), :minute($mi), :second($s)) }), 'Date' => !$day-ok || throws-a({ DateTime.new(date => Date.new($y, $m, $d), hour => $h, minute => $mi, second => $s) })) }
law 'a time of day that does not exist is refused by every constructor', ((24, 0, 0), (-1, 0, 0), (0, 60, 0), (12, -1, 0), (0, 0, 61), (12, 10, 62), (0, 0, -1), (0, 0, -1/2), (12, 10, 60), (5, 99, 1), (0, 0, 62), (0, 60, 22), (-1, 0, 0), (0, -1, 0)).list, -> $h, $mi, $s { refused-everywhere(1999, 1, 1, $h, $mi, $s) };
law 'a day that does not exist is refused by every constructor', ((1999, 0, 1), (1999, 13, 1), (1999, -1, 1), (1900, 2, 29), (2001, 2, 29), (2000, 2, 30), (1999, 4, 31), (1999, 1, 0), (1999, 1, 32), (2015, 42, 25), (2015, 42, 42), (2015, 12, 42), (2010, 0, 23), (2010, 13, 23), (2010, 1, 0), (2010, 1, 32), (1999, 2, 29), (1984, 0, 1), (1984, -1, 1), (1984, 13, 1), (1984, 1, 32), (1984, 6, 31), (1984, 2, 30), (1995, 2, 29)).list, -> $y, $m, $d { my $text = sprintf '%04d-%02d-%02d', $y, $m, $d;
    (|refused-everywhere($y, $m, $d, 0, 0, 0), 'Date, string' => throws-a({ Date.new($text) }), 'Date, numbers' => throws-a({ Date.new($y, $m, $d) }, X::OutOfRange), 'Date, named' => throws-a({ Date.new(:year($y), :month($m), :day($d)) }, X::OutOfRange), 'Date, clone' => throws-a({ Date.new(1999, 1, 1).clone(:year($y), :month($m), :day($d)) }), 'Date, string, out of range' => $m < 0 || throws-a({ Date.new($text) }, X::OutOfRange)) };
law 'clone of a Date moves one field, if the day is there', (|((29, 2, 1999), (29, 2, 2000)), |triples-of((1 .. 31).list, (1 .. 12).list, (1999, 2000, 1900).list)).List, -> $d, $m, $y { my $x = Date.new($y, 1, $d); $d <= dim($y, $m) ?? same-str(~$x.clone(month => $m), sprintf('%04d-%02d-%02d', $y, $m, $d)) !! throws-a({ $x.clone(month => $m) }) };
law 'a string of another shape is refused',       ('malformed', '', '2015-12-11 20:41:10Z', '2012-12-22T07:02:00+00:', '2012-12-22T07:02:00+0', '2012-12-22T07:02:00+0:', '2012-12-22T07:02:00+12:', '2012-12-22T07:02:00+7', '2012-12-22T07:02:00+7:', '2016-07-05T00:0', '12-12-22T07:02:00', "20\x[308]16-07-05T00:00:00+01:00", "2016-07-05T00:0\x[308]0:00Z", "2016-07-05T00:00:00+0\x[308]1:00").list, -> $s { throws-a({ at($s) }, X::Temporal::InvalidFormat) };
law 'a string that is not a day is no Date',      ('malformed', '', '2010/01/02', '2010-1-2', "2016-07\x[308]-05", "20\x[308]16-07-05", '2010-01-02x').list, -> $s { throws-a({ Date.new($s) }, X::Temporal::InvalidFormat) };
law 'a zone of 60 minutes or more past the hour is out of range', (60, 75, 99).list, -> $m { throws-a({ at("1994-05-03T00:00:00+00:$m") }, X::OutOfRange) };
law 't and z may be small',                       pairs-of(@posix, @zones), -> $p, $tz { my $s = dt-str($p, $tz); alike(at($s.lc), at($s)) && same-str(~at($s.lc), $s) };
law 'new with nothing, or with a number and a name it does not know, dies', [1], -> $ { ('nothing' => throws-a({ DateTime.new }), 'mixed' => throws-a({ DateTime.new: :2016year, 42 }), 'month of a type' => throws-a({ Date.first-date-in-month }) && throws-a({ Date.last-date-in-month })) };

# ---- Duration ----

law 'a Duration without a value is zero, and modulo zero dies', (1, 0, 2.5, -3).list, -> $n { same(Duration.new.tai, 0.0) && Duration.new == 0 && throws-a({ +(Duration.new($n) % 0) }, X::Numeric::DivideByZero) };
law 'a Duration can be Inf, -Inf or NaN, and its tai is a rational', ((Inf, 1), (-Inf, -1), (NaN, 0)).list, -> $x, $sign { my $t = Duration.new($x).tai; $t ~~ Rational && $t.denominator == 0 && $t.numerator.sign == $sign };

done-laws;
