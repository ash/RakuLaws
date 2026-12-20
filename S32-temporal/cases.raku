# Tables of cases from roast/S32-temporal that no rule states: the helper of time.t, the rows of the published calendars in calendar.t,
# baum-gregorian-data.t and juliandate.t, and a few strings with their answers.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

sub is_dt(Str $datetime) returns Bool { my ($dow, $mon, $day, $time, $year) = split(' ', $datetime); my $result = 0; for < Sun Mon Tue Wed Thu Fri Sat > { if $dow eq $_ { $result++; last() } }; for < Jan Feb Mar Apr May Jun Jul Aug Sep Oct Nov Dec > { if $mon eq $_ { $result++; last() } }
    if $day >= 1 && $day <= 31 { $result++ }; my ($hour, $min, $sec) = split(':', $time); if $hour >= 0 && $hour <= 23 && $min >= 0 && $min <= 59 && $sec >= 0 && $sec <= 59 { $result++ }; if $year >= 0 && $year <= 9999 { $result++ }; return ($result == 5) }
law 'the date helper of time.t: the words of a string looked up in lists and compared as numbers', (('Tue Mar 15 14:43:10 2005', True), ('Mon Jan 31 23:59:59 9999', True), ('Mon Jan 1 00:00:00 0', True), ('Mun Mar 15 14:43:10 2005', False), ('Mon Mxr 15 14:43:10 2005', False), ('Mon Mar 32 14:43:10 2005', False), ('Mon Mar 15 24:43:10 2005', False), ('Mon Mar 15 14:60:10 2005', False), ('Mon Mar 15 14:43:60 2005', False), ('Mon Mar 15 14:43:10 10000', False)), -> $s, $want { is_dt($s) === $want };
law 'days of which the calendar is known: the day of the week and the Julian day number', (('1858-11-17', 3, 2400001), ('1970-01-01', 4, 2440588), ('2000-01-01', 6, 2451545), ('3000-01-01', 3, 2816788), ('4000-01-01', 6, 3182030), ('0000-01-01', 6, 1721060), ('-4713-11-24', 1, 0), ('1582-10-15', 5, 2299161), ('1966-10-15', 6, 2439414)), -> $s, $dow, $jdn { my $d = Date.new($s); same($d.day-of-week, $dow) && same($d.daycount + 2400001, $jdn) && equal(DateTime.new($s ~ 'T12:00:00Z').julian-date, $jdn) };

done-laws;
