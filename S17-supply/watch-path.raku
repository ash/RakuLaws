# Laws behind roast/S17-supply/watch-path.t: what the file system says of a file that comes, grows and goes.
# Not covered: how many events one step gives, and how soon they come, which is up to the system.
use lib $*PROGRAM.parent(2).add("lib").Str, $*PROGRAM.parent.Str;
use Test::Laws;
use Supplies;

my $dir = $*TMPDIR.add("laws-watch-$*PID"); $dir.mkdir;
END { if $dir.d { .unlink for $dir.dir; $dir.rmdir } }

# Waits until the events seen number at least $n, for six seconds at the most.
sub seen(@seen, $lock, $n) { my $until = now + 6; await Promise.in(.02) while now < $until && $lock.protect({ +@seen }) < $n; $lock.protect({ +@seen }) }
law 'a watched directory or file tells of a file made, written and removed, and only with Change objects for it', (<dir file> X <watch-path watch>).List, -> $what, $how {
    my $file = $dir.add("$what-$how"); my $content = "Hello world\nHello world again\n"; my $lock = Lock.new; my @seen; my @counts;
    # Watching a file, it must be there first.
    if $what eq 'file' { $file.spurt(''); await Promise.in(.3) }
    my $at = $what eq 'dir' ?? $dir !! $file;
    my $s = ($how eq 'watch' ?? $at.watch !! IO::Notification.watch-path($at.Str)).grep({ .path.IO.basename eq $file.basename });
    my $tap = $s.tap: -> \change { $lock.protect: { @seen.push: change } };
    # A directory that was only just made may not be watched yet: try with other files until the first event comes.
    if $what eq 'dir' { my $any = Promise.new; my $probe = $dir.watch.tap: { try $any.keep }; for ^60 -> $i { last if $any; $dir.add("probe-$how-$i").spurt('x'); await Promise.anyof($any, Promise.in(.1)) }; $probe.close }
    my $h = $file.open(:w); my $handle = $h.isa(IO::Handle); my $said = $h.say("Hello world"); my $closed = $h.close; @counts.push: seen(@seen, $lock, 1); my $there = $file.e && $file.f;
    my $before = $lock.protect: { +@seen }; $h = $file.open(:a); $said &&= $h.say("Hello world again"); $closed &&= $h.close; my $grown = $file.slurp; @counts.push: $what eq 'dir' ?? $before !! seen(@seen, $lock, $before + 1);
    $before = $lock.protect: { +@seen }; $file.unlink; my $gone = !$file.e; my $after = seen(@seen, $lock, $before + 1); my $shut = $tap.close; my @all = $lock.protect: { @seen.List };
    ('a Supply' => $s ~~ Supply, 'a Tap' => $tap.isa(Tap), 'handle' => $handle && ?$said && ?$closed, 'there' => $there, 'told of it' => @counts[0] >= 1, 'told of more' => $what eq 'dir' || @counts[1] > @counts[0], 'content' => same-str($grown, $content), 'gone' => $gone, 'told of that' => $after > $before,
     'Change objects' => so(@all.all ~~ IO::Notification::Change), 'of the right path' => so(@all.map(*.path.IO.basename eq $file.basename).all), 'closes' => ?$shut) };

done-laws;
