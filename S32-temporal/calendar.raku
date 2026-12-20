# Laws behind roast/S32-temporal/calendar.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @dates = flat <1800-01-01 1900-02-28 1900-03-01 1999-01-03 1999-12-31 2000-02-29 2000-12-31 2004-12-31 2005-01-01 2005-01-02
                  2007-12-31 2008-12-29 2009-12-31 2010-01-03 2100-02-28 2400-02-29 2401-03-01>.map({ Date.new($_) }),
    (^220).map({ Date.new-from-daycount(rnd(292000) - 94500) }),
    (^30).map({ Date.new-from-daycount(rnd(8000001) - 4000000) });
# The days of calendar.t and of Date.t.
my @roast = (|<1969-07-20 1999-01-18 1999-01-19 1999-01-17 1999-04-02 1999-01-03 2000-03-01 1988-03-03 2003-03-18 1966-10-15 2401-03-01 2401-02-28 2400-03-01 2400-02-29 2400-02-28 2101-03-01 2101-02-28 2100-03-01 2100-02-28 2001-03-01 2001-02-28 2000-02-29 2000-02-28 1901-03-01 1901-02-28 1900-03-01 1900-02-28 1801-03-01
    1801-02-28 1800-03-01 1800-02-28 1701-03-01 1701-02-28 1700-03-01 1700-02-28 1601-03-01 1601-02-28 1600-03-01 1600-02-29 1600-02-28 1977-08-20 1987-12-18 2020-05-04 2005-01-01 2005-01-02 2005-12-31 2007-01-01 2007-12-30 2007-12-31 2008-01-01 2008-12-29 2008-12-31 2009-01-01 2009-12-31 2010-01-03 1982-02-01
    1982-02-07 1982-02-08 1982-02-18 1982-02-28 1982-04-04 1982-04-07 1982-04-08 1982-04-13 1982-04-30 1999-05-05 1999-06-05 1999-02-05 2000-02-05 1975-01-01 1977-05-05 1983-11-27 1999-02-28 1999-03-01 1999-12-31 2000-12-31 1800-01-01 1801-01-01 1804-01-01 1900-01-01 1996-01-01 1999-01-01 2000-01-01>.map({ Date.new($_) }), Date.new('0000-01-01'), Date.new('2000-02-28'), Date.new('2020-02-20')).List;
@dates.append: @roast;
# A time of day to go with each date, as calendar.t gives its DateTimes one.
my @both = @dates.head(267).map({ ($_, DateTime.new(date => $_, hour => rnd(24), minute => rnd(60), second => rnd(600) / 10)) }).list;
my @roast-both = (|@roast.map({ ($_, DateTime.new(date => $_, hour => 17, minute => 33, second => 2.9)) }), (Date.new(1969, 7, 20), DateTime.new(1969, 7, 20, 8, 17, 32.987654321)), (Date.new(2005, 2, 1), DateTime.new(2005, 2, 1, 15, 20, 35))).List;
@both = flat(@both.map({ $($_) }), @roast-both.map({ $($_) })).List;
my @years = flat 1600, 1700, 1800, 1900, 2000, 2100, 2400, 1996, 1999, 0, -1, -4, -100, -400, (^100).map({ rnd(6001) - 2000 }), 1801, 1804;

sub leap($y)  { $y %% 4 && ($y % 100 != 0 || $y %% 400) }
sub dim($y, $m) { $m == 2 ?? (leap($y) ?? 29 !! 28) !! (31, 0, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31)[$m - 1] }

# ---- the year and the month ----

law 'a leap year: every fourth, but a century only every fourth', @years, -> $y {
    ('Date' => same(Date.new($y, 1, 1).is-leap-year, ?leap($y)), 'DateTime' => same(DateTime.new(:year($y)).is-leap-year, ?leap($y)),
     'days-in-year' => equal(Date.new($y, 1, 1).days-in-year, leap($y) ?? 366 !! 365),
     '29 February' => (try Date.new($y, 2, 29)).defined == ?leap($y),
     'length' => equal(Date.new($y + 1, 1, 1) - Date.new($y, 1, 1), leap($y) ?? 366 !! 365)) };
law 'days-in-month',                       (|pairs-of(@years, (1 .. 12).list), (1999, 5), (1999, 6), (1999, 2), (2000, 2)), -> $y, $m {
    ('value' => same(Date.new($y, $m, 1).days-in-month, dim($y, $m)) && same(Date.new($y, $m, 5).days-in-month, dim($y, $m)) && same(Date.new($y, $m, 28).days-in-month, dim($y, $m)),
     'next month' => equal(Date.new($y, $m, 1).later(:1month) - Date.new($y, $m, 1), dim($y, $m))) };
law 'the months of a year add up to it',   @years, -> $y { equal((1 .. 12).map({ Date.new($y, $_, 1).days-in-month }).sum, Date.new($y, 6, 1).days-in-year) };
law 'day-of-month is day',                 @both, -> $d, $dt { same($d.day-of-month, $d.day) && same($dt.day-of-month, $dt.day) };
law 'day-of-year counts from 1 January',   @dates, -> $d {
    ('value' => same($d.day-of-year, $d - Date.new($d.year, 1, 1) + 1), 'range' => 1 <= $d.day-of-year <= $d.days-in-year,
     'by months' => equal($d.day-of-year, (1 ..^ $d.month).map({ dim($d.year, $_) }).sum + $d.day)) };

# ---- the week ----

law 'day-of-week is 1 .. 7, and Monday is 1', @dates, -> $d {
    ('type' => $d.day-of-week ~~ Int, 'range' => 1 <= $d.day-of-week <= 7,
     'by day count' => equal($d.day-of-week, ($d.daycount + 2) mod 7 + 1)) };
law 'the day after is the next day of the week', @dates, -> $d {
    equal($d.succ.day-of-week, $d.day-of-week % 7 + 1) && equal(($d + 7).day-of-week, $d.day-of-week) };
law 'weekday-of-month counts which Monday, Tuesday ... of the month it is', @dates, -> $d {
    ('value' => same($d.weekday-of-month, ($d.day - 1) div 7 + 1),
     'count' => equal($d.weekday-of-month, +(0 ..^ $d.day).grep({ ($d - $_).day-of-week == $d.day-of-week }))) };
law 'truncated-to(week) is the Monday on or before', @dates, -> $d { my $w = $d.truncated-to('week');
    ('Monday' => equal($w.day-of-week, 1), 'distance' => equal($d - $w, $d.day-of-week - 1), 'again' => alike($w.truncated-to('week'), $w)) };
law 'the week belongs to the year its Thursday is in', @dates, -> $d { my $thursday = $d.truncated-to('week') + 3;
    ('week-year' => same($d.week-year, $thursday.year), 'week-number' => same($d.week-number, ($thursday.day-of-year - 1) div 7 + 1),
     'week' => alike($d.week, ($d.week-year, $d.week-number)), 'range' => 1 <= $d.week-number <= 53) };
law 'the seven days of a week share its number, and the next week has the next', @dates, -> $d { my $w = $d.truncated-to('week');
    ('same' => so (^7).map({ ($w + $_).week eqv $d.week }).all,
     'next' => ($w + 7).week eqv ($d.week-year, $d.week-number + 1) || ($w + 7).week eqv ($d.week-year + 1, 1)) };
law 'week 1 holds 4 January',              (-24, |@years).List, -> $y { my $d = Date.new($y, 1, 4);
    alike($d.week, ($y, 1)) && Date.new($y, 12, 28).week-year == $y && Date.new($y, 12, 28).week-number == 52 | 53 };

# ---- truncation ----

law 'Date.truncated-to month and year',    @dates, -> $d {
    ('month' => alike($d.truncated-to('month'), Date.new($d.year, $d.month, 1)), 'year' => alike($d.truncated-to('year'), Date.new($d.year, 1, 1))) };
law 'truncation never goes forward, and twice is once', (|pairs-of(@dates, <week month year>), |(@roast X <week month year>).map(*.List)), -> $d, $unit { my $t = $d.truncated-to($unit);
    $t <= $d && alike($t.truncated-to($unit), $t) };
law 'DateTime.truncated-to is midnight of the truncated Date', (|pairs-of(@both, <day week month year>), |(@roast-both.map({ $($_) }) X <day week month year>).map(*.List)), -> ($d, $dt), $unit {
    my $t = $dt.truncated-to($unit);
    my $day = $unit eq 'day' ?? $d !! $d.truncated-to($unit);       # a Date has no smaller unit to lose
    ('date' => alike($t.Date, $day), 'midnight' => $t.hour == 0 && $t.minute == 0 && $t.second == 0,
     'Str' => same-str(~$t, $day ~ 'T00:00:00Z'), 'again' => $t.truncated-to($unit) == $t) };
law 'DateTime.truncated-to hour, minute and second', @both, -> $d, $dt {
    my ($h, $m, $s) = <hour minute second>.map({ $dt.truncated-to($_) });
    ('hour' => $h.hour == $dt.hour && $h.minute == 0 && $h.second == 0, 'minute' => $m.hour == $dt.hour && $m.minute == $dt.minute && $m.second == 0,
     'second' => $s.minute == $dt.minute && same($s.second, $dt.second.floor) || $s.second == $dt.second.floor,
     'date' => alike($h.Date, $d) && alike($m.Date, $d) && alike($s.Date, $d), 'order' => $h <= $m <= $s <= $dt) };

# ---- a DateTime has the calendar of its Date ----

law 'a DateTime answers as its Date does', @both, -> $d, $dt {
    ('day-of-week' => same($dt.day-of-week, $d.day-of-week), 'day-of-year' => same($dt.day-of-year, $d.day-of-year),
     'week' => alike($dt.week, $d.week), 'week-year' => same($dt.week-year, $d.week-year), 'week-number' => same($dt.week-number, $d.week-number),
     'weekday-of-month' => same($dt.weekday-of-month, $d.weekday-of-month), 'days-in-month' => same($dt.days-in-month, $d.days-in-month),
     'is-leap-year' => same($dt.is-leap-year, $d.is-leap-year), 'daycount' => same($dt.daycount, $d.daycount),
     'yyyy-mm-dd' => same-str($dt.yyyy-mm-dd, $d.yyyy-mm-dd), 'days-in-year' => same($dt.days-in-year, $d.days-in-year)) };

table 'week', @dates.head(120), -> $d { ($d.day-of-week, $d.week-year, $d.week-number, $d.weekday-of-month, $d.day-of-year).join(' ') };

done-laws;
