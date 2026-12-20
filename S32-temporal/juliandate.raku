# Laws behind roast/S32-temporal/juliandate.t, greg-jd-frac-seconds.t and baum-gregorian-data.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

# Moments in UTC, to the hundredth of a second, from year 0 to year 4000 and a few beyond.
my @posix = flat 0, 946728000, 946727999.99, 946684800.01, -3506716800, (^200).map({ rnd(126230400000) - 62167219200 + rnd(100) / 100 }),
    (^30).map({ rnd(2000000000000) - 1000000000000 }),
    # the moments of baum-gregorian-data.t, of greg-jd-frac-seconds.t and of juliandate.t
    -210866803200, -210866760000, -210866716800, -210863520000, -210863476800, -210863433600, -62167219200, -62162121600, -62162035200, -62135683200, -62135596800, -12220243200, -12219292800, -4070908800, -3506716800, -2208988800, -2177452800, 0, 315532800,
    1619577590.4, 1619956606.12, 1677250666.6, 1780819066.08, 2030995874.22, 2346615074.22, 2662147874.22, 33337727866.08, 64912585423.31,
    946727999.99, 946728000, 946731600.01, 946771199.99, 946771200, 946684800.01, 32503723199.99, 32503723200, 32503726800.01, 32503766399.99, 32503766400, 32503680000.01, 64060631999.99, 64060632000, 64060635600.01, 64060675199.99, 64060675200, 64060588800.01;
my @dts   = @posix.map({ DateTime.new($_) }).list;
my @zones = flat 0, 3600, -3600, 19800, -43200, 50400, (^20).map({ (rnd(1681) - 840) * 60 });

constant MJD0 = 2_400_000.5;      # the Julian date of 1858-11-17T00:00:00Z
constant POS0 = 2_440_587.5;      # the Julian date of 1970-01-01T00:00:00Z

law 'julian-date is modified-julian-date + 2400000.5', @dts, -> $dt { equal($dt.julian-date, $dt.modified-julian-date + MJD0) };
law 'modified-julian-date is daycount + day-fraction', @dts, -> $dt { equal($dt.modified-julian-date, $dt.daycount + $dt.day-fraction) };
law 'day-fraction is the part of the day gone by', @dts, -> $dt {
    ('value' => equal($dt.day-fraction, ($dt.hour * 3600 + $dt.minute * 60 + $dt.second) / 86400), 'range' => 0 <= $dt.day-fraction < 1) };
law 'julian-date is the POSIX time in days, from 2440587.5', (-48510831840.72, |@posix).List, -> $p { near(DateTime.new($p).julian-date, $p / 86400 + POS0, :tol(1e-12)) };
law 'a Julian date makes the DateTime it came from', (DateTime.new(-48510831840.72), |@dts).List, -> $dt {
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

# ---- more of the three tests ----

# A Julian date rounded as the tables of the tests have it names the same day and minute, and its second to some hundredths.
law 'a Julian date cut to its decimals, and the moment it stands for: there and back', ((DateTime.new(681, 6, 11, 20, 29, 59), 7), |@posix.map({ (DateTime.new($_), 7) }), |@posix.head(60).map({ (DateTime.new($_), 9) })), -> $dt, $ndp { my &cut = { sprintf('%-0.*f', $ndp, $_).Rat }; my $jd = cut($dt.julian-date); my $back = DateTime.new(($jd - POS0) * 86400); my $p = $dt.posix + $dt.second - $dt.second.floor;
    ('there' => equal(cut($dt.modified-julian-date + MJD0), $jd) && equal(cut($dt.daycount + $dt.day-fraction + MJD0), $jd) && equal(cut($dt.daycount + ($dt.hour * 3600 + $dt.minute * 60 + $dt.second) / 86400 + MJD0), $jd) && equal(cut($p / 86400 + POS0), $jd), 'back' => near($back.posix + $back.second - $back.second.floor, $p, :tol(86400 / 10 ** $ndp)),
     'fields' => near($back.second, $dt.second, :tol(.01)) && $back.minute == $dt.minute && $back.hour == $dt.hour && alike($back.Date, $dt.Date) || $dt.second < .01 || $dt.second > 59.99) };
law 'the moment of a time of day, made of its fields, is the moment of its day and the part of it gone by', @dts, -> $dt { my $x = DateTime.new(:year($dt.year), :month($dt.month), :day($dt.day), :hour($dt.hour), :minute($dt.minute), :second($dt.second));
    ('posix' => equal($x.posix(:real), ($dt.daycount - 40587 + $dt.day-fraction) * 86400), 'julian-date' => equal($x.julian-date, $dt.julian-date), 'day-of-year' => equal($x.day-of-year, $dt.daycount - Date.new($dt.year, 1, 1).daycount + 1)) };

done-laws;
