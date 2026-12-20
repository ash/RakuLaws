# Laws behind roast/S32-temporal/Date.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

use MONKEY-SEE-NO-EVAL;

# Dates: the days around every kind of year end and leap day, and random ones from 1600 to 2400.
my @edges = <1600-01-01 1899-12-31 1900-02-28 1900-03-01 1970-01-01 1999-12-31 2000-02-28 2000-02-29 2000-03-01
             2000-12-31 2001-01-01 2004-02-29 2016-02-29 2019-01-31 2100-02-28 2100-03-01 2399-12-31 2400-02-29>.map({ Date.new($_) });
my @dates = flat @edges, (^200).map({ Date.new-from-daycount(rnd(292000) - 94500) });
# The days of Date.t.
my @roast = (|<0000-01-01 1963-07-02 1964-02-01 1964-02-02 1999-01-29 2000-02-21 2000-02-27 2000-02-28 2000-02-29 2000-03-01 2000-03-06 2009-02-13 2010-01-01 2010-01-31 2010-03-05 2010-04-11 2010-04-12 2010-04-13 2011-01-14 2012-11-07 2013-02-07 2013-11-07 2013-12-23 2013-12-24 2013-12-30 2014-01-31 2014-02-01 2014-02-07 2014-02-28 2014-03-02 2014-03-14 2014-12-30 2015-01-20 2015-03-30 2015-12-25 2015-12-29 2016-02-20 2016-02-29 2016-03-30 2016-09-28 2016-11-10 2017-01-11 2017-02-01 2017-02-28 2017-12-30 2018-09-23 2019-01-01 2019-01-17 2019-01-18 2019-01-19 2019-04-11 2019-05-01 2019-05-31 9900-01-01>.map({ Date.new($_) }), |((2010, 1, 1), (2010, 6, 3), (2018, 1, 4), (2010, 6, 4), (2009, 2, 13), (2017, 2, 1), (2016, 2, 20), (2020, 2, 20), (2015, 12, 29), (2000, 1, 29)).map({ Date.new(|$_) }), Date.today).List;
@dates.append: @roast;
# Far from now, both ways: years of five digits and negative years.
my @far   = (^60).map({ Date.new-from-daycount(rnd(20000001) - 10000000) }).Array;
@far = flat @far, Date.new('-1234-12-24'), Date.new('-0001-12-27'), Date.new(-13_000_000_000, 1, 1), Date.new(10173, 10, 16);
my @all   = flat @dates, @far;
sub d($s) { Date.new($s) }
my @n     = flat 0, 1, -1, 7, 28, 31, 365, 366, -366, 1461, 146097, (^80).map({ rnd(20001) - 10000 });
my @months = flat 0, 1, -1, 11, 12, 13, -12, 24, (^40).map({ rnd(601) - 300 });
my @ymd   = @all.map({ (.year, .month, .day) }).list;
# The sums and the moves of Date.t: a day, and by how much. A move by weeks is asked with its number of weeks, as all are.
my @sums  = ((d('2000-02-28'), 7), (d('2000-03-06'), -14), (d('2000-02-21'), 7), (d('2000-02-21'), 0), (d('2000-02-21'), -3), (d('2000-02-21'), 3), (d('9900-01-01'), 100000), (d('2016-11-10'), 62), (d('2019-01-01'), -100), (d('2019-01-01'), 100), (d('2013-12-23'), 1), (d('2014-01-31'), 1), (d('2014-02-28'), 2), (d('2013-12-24'), -1), (d('2014-02-01'), -1), (d('2014-03-02'), -2), (d('2015-12-25'), -1000000000000), (d('2013-12-23'), 1), (d('2014-01-31'), 1), (d('2014-02-28'), 2), (d('2014-12-30'), 3), (d('2013-12-30'), -1), (d('2014-02-07'), -1), (d('2014-03-14'), -2), (d('2015-01-20'), -3)).List;
my @moves = ((d('2014-12-30'), 3), (d('2014-12-30'), 15), (d('2014-02-07'), -3), (d('2014-02-07'), -15), (d('2010-01-31'), 1), (d('2014-12-30'), 3), (d('2014-02-07'), -1), (d('2015-12-25'), 1000000000000), (d('2016-02-29'), 1), (d('2014-12-30'), 15), (d('2014-02-07'), -15)).List;
my @three = <1963-07-02 1964-02-01 1964-02-02 2011-01-14>.map(&d).List; my @same-three = (@three X @three).map(*.List).List;
my @year-moves = ((d('2014-12-30'), 3), (d('2014-02-07'), -1), (d('2015-12-25'), 1000000000000), (d('2016-02-29'), 1)).List.List;

sub leap($y)  { $y %% 4 && ($y % 100 != 0 || $y %% 400) }
sub dim($y, $m) { $m == 2 ?? (leap($y) ?? 29 !! 28) !! (31, 0, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31)[$m - 1] }
# The number of days from 1858-11-17 to a date, worked out with integers alone.
sub days-from-civil($y0, $m, $d) {
    my $y   = $m <= 2 ?? $y0 - 1 !! $y0;
    my $era = $y div 400;
    my $yoe = $y - $era * 400;
    my $doy = (153 * ($m > 2 ?? $m - 3 !! $m + 9) + 2) div 5 + $d - 1;
    $era * 146097 + $yoe * 365 + $yoe div 4 - $yoe div 100 + $doy - 678881
}

# ---- construction and accessors ----

law 'Date.new(y, m, d) has that year, month and day', @ymd, -> $y, $m, $d { my $date = Date.new($y, $m, $d);
    ('year' => same($date.year, $y), 'month' => same($date.month, $m), 'day' => same($date.day, $d)) };
law 'every constructor makes the same date', @ymd, -> $y, $m, $d { my $date = Date.new($y, $m, $d);
    ('named' => alike(Date.new(:year($y), :month($m), :day($d)), $date), 'Str' => alike(Date.new(~$date), $date),
     'strings' => alike(Date.new(~$y, ~$m, ~$d), $date), 'coercer' => alike(Date(~$date), $date),
     'clone' => alike(Date.new(2000, 1, 1).clone(:year($y), :month($m), :day($d)), $date)) };
law 'the string is yyyy-mm-dd for years 0 .. 9999', @dates, -> $d {
    same-str(~$d, sprintf('%04d-%02d-%02d', $d.year, $d.month, $d.day)) && same-str($d.gist, ~$d) && same-str($d.yyyy-mm-dd, ~$d) };
law 'a year outside 0 .. 9999 is written with its sign', @far.grep({ !(0 <= .year <= 9999) }).list, -> $d {
    same-str(~$d, ($d.year < 0 ?? '-' !! '+') ~ sprintf('%04d-%02d-%02d', $d.year.abs, $d.month, $d.day)) };
law 'Date.new(~d) is d',                   @all, -> $d { alike(Date.new(~$d), $d) };
law 'd.raku.EVAL is d',                    @all, -> $d { alike(EVAL($d.raku), $d) };
law 'the other spellings of a date',       @dates, -> $d {
    ('dd-mm-yyyy' => same-str($d.dd-mm-yyyy, sprintf('%02d-%02d-%04d', $d.day, $d.month, $d.year)),
     'mm-dd-yyyy' => same-str($d.mm-dd-yyyy, sprintf('%02d-%02d-%04d', $d.month, $d.day, $d.year)),
     'slash' => same-str($d.dd-mm-yyyy('/'), sprintf('%02d/%02d/%04d', $d.day, $d.month, $d.year))) };
law 'yyyy-mm and mm-dd are the halves of yyyy-mm-dd', @dates, -> $d {
    ('yyyy-mm' => same-str($d.yyyy-mm, sprintf('%04d-%02d', $d.year, $d.month)),
     'mm-dd' => same-str($d.mm-dd, sprintf('%02d-%02d', $d.month, $d.day))) };
law 'a formatter is what writes the date, and arithmetic keeps it', (|pairs-of(@dates, @n), |@sums, |@roast.map({ ($_, 1) })), -> $d, $n {
    my $f = Date.new($d.year, $d.month, $d.day, formatter => { sprintf '%d/%d/%d', .day, .month, .year });
    my $later = $d + $n;
    ('Str' => same-str(~$f, "{$d.day}/{$d.month}/{$d.year}"), 'same date' => $f == $d,
     '+' => same-str(~($f + $n), "{$later.day}/{$later.month}/{$later.year}"),
     'clone' => same-str(~$d.clone(formatter => { 'fmt' }), 'fmt')) };
law 'a day the month does not have is out of range', @ymd, -> $y, $m, $ {
    my @bad = (0, dim($y, $m) + 1, 32, -1);
    ('positional' => so @bad.map({ (try Date.new($y, $m, $_)) === Nil && $! ~~ X::OutOfRange }).all,
     'Str' => (try Date.new(sprintf '%04d-%02d-%02d', $y.abs, $m, dim($y, $m) + 1)) === Nil && $! ~~ X::OutOfRange,
     'named' => (try Date.new(:year($y), :month($m), :day(dim($y, $m) + 1))) === Nil && $! ~~ X::OutOfRange,
     'month' => (try Date.new($y, 13, 1)) === Nil && $! ~~ X::OutOfRange && (try Date.new($y, 0, 1)) === Nil) };
law 'the last day of every month is a date', @ymd, -> $y, $m, $ { Date.new($y, $m, dim($y, $m)).day == dim($y, $m) };

# ---- the day count ----

law 'daycount is the days since 1858-11-17', @all, -> $d { same($d.daycount, days-from-civil($d.year, $d.month, $d.day)) };
law 'Date.new-from-daycount(d.daycount) is d', @all, -> $d { alike(Date.new-from-daycount($d.daycount), $d) };
law 'a date is ordered as its day count',  (|pairs-of(@all, @all), |@same-three), -> $a, $b { my ($x, $y) = $a.daycount, $b.daycount;
    ('==' => ($a == $b) == ($x == $y), '!=' => ($a != $b) == ($x != $y), '<' => ($a < $b) == ($x < $y), '<=' => ($a <= $b) == ($x <= $y),
     '>' => ($a > $b) == ($x > $y), '>=' => ($a >= $b) == ($x >= $y), 'cmp' => ($a cmp $b) === ($x cmp $y), '<=>' => ($a <=> $b) === ($x <=> $y),
     'before' => ($a before $b) == ($x < $y), 'after' => ($a after $b) == ($x > $y)) };
law 'a date equals, and matches, itself made again', @all, -> $d { my $e = Date.new($d.year, $d.month, $d.day);
    $d == $e && $d ~~ $e && $d eqv $e && ($d cmp $e) === Same && $d.Date === $d };

# ---- arithmetic in days ----

law '(d + n) - d == n',                    (|pairs-of(@all, @n), |@sums), -> $d, $n { same(($d + $n) - $d, $n) };
law 'd + n - n is d',                      (|pairs-of(@all, @n), |@sums), -> $d, $n { alike($d + $n - $n, $d) };
law 'd + n has the day count plus n',      (|pairs-of(@all, @n), |@sums), -> $d, $n { same(($d + $n).daycount, $d.daycount + $n) };
law 'n + d is d + n, and d - n is d + -n', (|pairs-of(@all, @n), |@sums), -> $d, $n { alike($n + $d, $d + $n) && alike($d - $n, $d + -$n) };
law 'd + a + b is d + (a + b)',            triples-of(@all, @n, @n), -> $d, $a, $b { alike($d + $a + $b, $d + ($a + $b)) };
law 'a - b is the difference of the day counts', (|pairs-of(@all, @all), |@same-three), -> $a, $b {
    same($a - $b, $a.daycount - $b.daycount) && alike($b + ($a - $b), $a) };
law 'succ is + 1 and pred is - 1',         @all, -> $d {
    ('succ' => alike($d.succ, $d + 1), 'pred' => alike($d.pred, $d - 1), 'there and back' => alike($d.succ.pred, $d) && alike($d.pred.succ, $d)) };
law 'the day after: the next day of the month, or the first of the next month', @all, -> $d { my $s = $d.succ;
    $d.day < dim($d.year, $d.month)
        ?? ($s.day == $d.day + 1 && $s.month == $d.month && $s.year == $d.year)
        !! ($s.day == 1 && $s.month == $d.month % 12 + 1 && $s.year == $d.year + ($d.month == 12 ?? 1 !! 0)) };
law 'a range of dates holds every day once', pairs-of(@dates, (0 .. 40).list), -> $d, $k { my @r = ($d .. $d + $k).list;
    ('elems' => equal(+@r, $k + 1), 'first' => alike(@r[0], $d), 'last' => alike(@r[*-1], $d + $k),
     'steps' => so (^$k).map({ @r[$_ + 1] - @r[$_] == 1 }).all) };

# Only the first k + 2 are asked for, so that a range that runs past its end is seen and not waited for.
my @year-ends = flat (9999, -1, -2, -100, -8352, 10000, 99999, 0, 1).map({ Date.new($_, 12, 30) }), @far;
law 'a range of dates stops at its end, in any year', pairs-of(@year-ends, (0 .. 5).list), -> $d, $k {
    equal(+($d .. $d + $k).head($k + 2), $k + 1) };

# ---- later and earlier ----

law 'later in days and weeks is addition', (|pairs-of(@all, @n), |@sums), -> $d, $n {
    ('days' => alike($d.later(days => $n), $d + $n), 'day' => alike($d.later(day => $n), $d + $n),
     'weeks' => alike($d.later(weeks => $n), $d + 7 * $n), 'week' => alike($d.later(week => $n), $d + 7 * $n)) };
law 'earlier is later with the sign changed', (|pairs-of(@all, @n), |@sums), -> $d, $n {
    ('days' => alike($d.earlier(days => $n), $d.later(days => -$n)), 'weeks' => alike($d.earlier(weeks => $n), $d.later(weeks => -$n)),
     'months' => alike($d.earlier(months => $n), $d.later(months => -$n)), 'years' => alike($d.earlier(years => $n), $d.later(years => -$n))) };
law 'later in months: the month moves, the day is kept or clipped', (|pairs-of(@all, @months), |@moves), -> $d, $k {
    my $l = $d.later(months => $k);
    my $total = $d.year * 12 + $d.month - 1 + $k;
    my ($y, $m) = $total div 12, $total mod 12 + 1;
    ('year' => equal($l.year, $y), 'month' => equal($l.month, $m), 'day' => equal($l.day, min($d.day, dim($y, $m))),
     'singular' => alike($d.later(month => $k), $l)) };
law 'later in years: the year moves, 29 February is clipped', (|pairs-of(@all, @months), |@year-moves, |@moves), -> $d, $k {
    my $l = $d.later(years => $k);
    ('year' => equal($l.year, $d.year + $k), 'month' => equal($l.month, $d.month),
     'day' => equal($l.day, min($d.day, dim($d.year + $k, $d.month))), 'singular' => alike($d.later(year => $k), $l),
     'as months' => alike($l, $d.later(months => 12 * $k))) };
law 'later by nothing is the same date',   @all, -> $d { alike($d.later(days => 0), $d) && alike($d.later(months => 0), $d) && alike($d.later(years => 0), $d) };

# ---- within the month ----

law 'first-date-in-month and last-date-in-month', @all, -> $d { my ($f, $l) = $d.first-date-in-month, $d.last-date-in-month;
    ('first' => alike($f, Date.new($d.year, $d.month, 1)), 'last' => alike($l, Date.new($d.year, $d.month, dim($d.year, $d.month))),
     'between' => $f <= $d <= $l, 'length' => equal($l - $f + 1, $d.days-in-month), 'next' => equal($l.succ.day, 1)) };

# ---- to DateTime and back ----

law 'd.DateTime is midnight UTC of that day, and comes back', @all, -> $d { my $dt = $d.DateTime;
    ('fields' => $dt.year == $d.year && $dt.month == $d.month && $dt.day == $d.day && $dt.hour == 0 && $dt.minute == 0 && $dt.second == 0,
     'utc' => equal($dt.offset, 0), 'back' => alike($dt.Date, $d), 'new' => alike(Date.new($dt), $d)) };
law 'Date.new of an Instant is the UTC day it falls on', (|(^150).map({ rnd(4102444800) }), 1234567890), -> $p {
    my $d = Date.new(Instant.from-posix($p));
    equal($d.daycount, 40587 + $p div 86400) && alike(Instant.from-posix($p).Date, $d) };
law 'the type objects convert to type objects', [1], -> $ { Date.Date === Date && Date.DateTime === DateTime };

# ---- subclasses ----

class NotedDate is Date { has $.note }
law 'a subclass keeps its type and its own attribute', @ymd, -> $y, $m, $d {
    my @made = NotedDate.new($y, $m, $d, note => 42), NotedDate.new(:year($y), :month($m), :day($d), note => 42), NotedDate.new(~Date.new($y, $m, $d), note => 42);
    ('type' => so @made.map({ $_ ~~ NotedDate }).all, 'fields' => so @made.map({ .year === $y && .month === $m && .day === $d }).all,
     'attribute' => so @made.map({ .note === 42 }).all, 'succ' => @made[0].succ == Date.new($y, $m, $d) + 1) };

table 'Date.Str', (flat @far.head(40), @dates.head(20)), -> $d { ($d.daycount, ~$d).join(' ') };
table 'Date.later-months', pairs-of(@dates, @months, :n(80)), -> $d, $k { ~$d.later(months => $k) };
table 'Date.new-bad', ('malformed', '2010-00-23', '2010-13-23', '2010-01-00', '2010-01-32', '1999-02-29', '1900-02-29', '2000-02-29',
    '2010-1-1', '2010-01-1', '10-01-01', '2010/01/01', ' 2010-01-01', '2010-01-01 ', '+2010-01-01', '-0001-01-01', '20100101',
    '2010-01-01T00:00:00Z', "2016-07\x[308]-05", '', '99999-01-01', '+99999-01-01'), -> $s { ~Date.new($s) };

# ---- more of Date.t ----

law 'earlier by one unit is written in the singular too, and goes as far as later goes the other way', (|pairs-of(@all, (1, 2, 3, 15, 14, 12), :n(60)), |@moves), -> $d, $n {
    (|<day week month year>.map(-> $u { $u => alike($d.earlier(|($u => $n)), $d.later(|($u => -$n))) && alike($d.earlier(|("{$u}s" => $n)), $d.later(|($u => -$n))) }), 'day count' => equal($d.daycount - $d.earlier(day => $n).daycount, $n) && equal($d.daycount - $d.earlier(week => $n).daycount, 7 * $n)) };
law 'a whole number will do for a field, whatever its type, and so will its string', @ymd.grep({ .[0] >= 0 }).head(60).List, -> $y, $m, $d { my $date = Date.new($y, $m, $d);
    ('Rat' => Date.new($y, 2 * $m / 2, $d) == $date && same-str(~Date.new($y, 2 * $m / 2, $d), ~$date) && Date.new(3 * $y / 3, $m, 4 * $d / 4) == $date, 'Str' => alike(Date.new(~$y, $m.fmt('%02d'), ~$d), $date)) };
law 'clone of a Date changes the fields it is given and no other', (|pairs-of(@dates, (2000, 1984, 2016)).head(150), |@roast.map({ ($_, 2000) })), -> $d, $leap { my $x = Date.new($d.year, 1, $d.day); my $k = $d.day min 29; my $z = Date.new(1999, 1, $k);
    ('year and month' => alike($z.clone(:month(2), :year($leap)), Date.new($leap, 2, $k)), 'month' => alike($x.clone(month => 3), Date.new($d.year, 3, $d.day)), 'day' => alike($d.clone(day => 5), Date.new($d.year, $d.month, 5)),
     'no 29 February' => $k < 29 || throws-a({ $z.clone(month => 2) }), 'all of them' => same-str(~Date.today.clone(:day($d.day), :month($d.month), :year($d.year)), ~$d), 'nothing' => alike($d.clone, $d)) };
role RoleA { has $.a = 42 }; role RoleB { has $.b = 666 };
law 'of two roles mixed in one after the other both keep their attribute, and the value is what it was', (|@all.head(30), |@roast, DateTime.now, DateTime.new(4242), 42, 'text', 1.5), -> $x { my $y = ($x but RoleA) but RoleB; ('first' => same($y.a, 42), 'second' => same($y.b, 666), 'the value' => $y ~~ $x.WHAT && same-str(~$y, ~$x) && $y ~~ RoleA && $y ~~ RoleB) };
law 'today is the day of now, in the local zone, and Date(x) is Date.new(x)', (^3), -> $ { my ($a, $t, $b); repeat { $a = DateTime.now.Date; $t = Date.today; $b = DateTime.now.Date } until $a eqv $b; my $now = now; ('today' => alike($t, $a), 'Instant' => alike(Date($now), Date.new($now)), 'Str' => alike(Date(~$t), $t) && alike(Date($t.yyyy-mm-dd), Date.new($t.yyyy-mm-dd))) };

done-laws;
