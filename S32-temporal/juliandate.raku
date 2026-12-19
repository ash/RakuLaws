# Laws behind roast/S32-temporal/juliandate.t, greg-jd-frac-seconds.t and baum-gregorian-data.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

# Moments in UTC, to the hundredth of a second, from year 0 to year 4000 and a few beyond.
my @posix = flat 0, 946728000, 946727999.99, 946684800.01, -3506716800, (^200).map({ rnd(126230400000) - 62167219200 + rnd(100) / 100 }),
    (^30).map({ rnd(2000000000000) - 1000000000000 });
my @dts   = @posix.map({ DateTime.new($_) }).list;
my @zones = flat 0, 3600, -3600, 19800, -43200, 50400, (^20).map({ (rnd(1681) - 840) * 60 });

constant MJD0 = 2_400_000.5;      # the Julian date of 1858-11-17T00:00:00Z
constant POS0 = 2_440_587.5;      # the Julian date of 1970-01-01T00:00:00Z

law 'julian-date is modified-julian-date + 2400000.5', @dts, -> $dt { equal($dt.julian-date, $dt.modified-julian-date + MJD0) };
law 'modified-julian-date is daycount + day-fraction', @dts, -> $dt { equal($dt.modified-julian-date, $dt.daycount + $dt.day-fraction) };
law 'day-fraction is the part of the day gone by', @dts, -> $dt {
    ('value' => equal($dt.day-fraction, ($dt.hour * 3600 + $dt.minute * 60 + $dt.second) / 86400), 'range' => 0 <= $dt.day-fraction < 1) };
law 'julian-date is the POSIX time in days, from 2440587.5', @posix, -> $p { near(DateTime.new($p).julian-date, $p / 86400 + POS0, :tol(1e-12)) };
law 'a Julian date makes the DateTime it came from', @dts, -> $dt {
    my $back = DateTime.new(($dt.julian-date - POS0) * 86400);
    ('date' => alike($back.Date, $dt.Date), 'clock' => $back.hour == $dt.hour && $back.minute == $dt.minute,
     'second' => near($back.second, $dt.second, :tol(1e-6))) };
law 'the day begins at midnight: the whole part of the MJD is the day count', @dts, -> $dt {
    ('floor' => equal($dt.modified-julian-date.floor, $dt.daycount), 'Date' => equal($dt.Date.daycount, $dt.daycount),
     'midnight' => equal($dt.truncated-to('day').modified-julian-date, $dt.daycount)) };
law 'the Julian day turns at noon',        @dts, -> $dt { my $noon = $dt.truncated-to('day').later(hours => 12);
    equal($noon.julian-date, $noon.julian-date.floor) && equal($noon.julian-date, $dt.daycount + 2400001) };
law 'a second later the Julian date is 1/86400 more', @posix.grep({ $_ > 1500000000 || $_ < 0 }).list, -> $p {
    near(DateTime.new($p + 1).julian-date - DateTime.new($p).julian-date, 1 / 86400, :tol(1e-12)) };
law 'the day of the week from the Julian date', @dts, -> $dt { equal($dt.day-of-week, ($dt.julian-date + 0.5).floor mod 7 + 1) };
law 'a later moment has a later Julian date', pairs-of(@posix, @posix), -> $p, $q {
    ($p <=> $q) === (DateTime.new($p).julian-date <=> DateTime.new($q).julian-date) };
law 'the Julian date is of the moment, not of the clock', pairs-of(@posix, @zones), -> $p, $tz {
    my ($utc, $there) = DateTime.new($p), DateTime.new($p).in-timezone($tz);
    ('julian-date' => equal($there.julian-date, $utc.julian-date), 'modified' => equal($there.modified-julian-date, $utc.modified-julian-date)) };

table 'julian-date', @dts.head(80), -> $dt { ($dt.Str, $dt.julian-date.Num, $dt.day-fraction.Num).join(' ') };

done-laws;
