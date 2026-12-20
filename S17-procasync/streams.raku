# Laws behind roast/S17-procasync/basic.t, encoding.t, kill.t and print.t: silence, encodings on every
# stream, and many processes killed together.
use lib $*PROGRAM.parent(2).add("lib").Str, $*PROGRAM.parent(2).add("S17-supply").Str;
use Test::Laws;
use Supplies;

# Each value of these domains is a process or a few, so the domains are small.
sub child(Str $code, *@args, *%how) { Proc::Async.new($*EXECUTABLE, '-e', $code, |@args, |%how) }

law 'a process that prints nothing emits nothing', [1], -> $ { my $p = child(''); my $n = 0; $p.stdout.tap: { $n++ }; $p.stderr.tap: { $n++ }; my $r = $p.start; in-time { await $r }; equal($n, 0) && $r.result.exitcode == 0 };
law 'a process is running for as long as its stdin is open', [2], -> $n { my $p = child('my $n = 0; $n += $_ for $*IN.lines; say $n; exit 3', :w); my $out = ''; my $said = Promise.new; $p.stdout.tap: { $out ~= $_ }; my $end = $p.start; in-time { await $p.ready }; my @seen = $end.status; for 1 .. $n { my $w = $p.say($_); in-time { await $w }; @seen.push: $end.status }; $p.close-stdin; my $r = in-time { await $end };
    ('running' => alike(@seen, [Planned xx $n + 1]), 'end' => equal($r.exitcode, 3) && same-str($out, "{ [+] 1 .. $n }\n")) };
# The bytes a child gets on its stdin.
sub bytes-sent(&talk, :$enc) { my $p = child('print $*IN.slurp(:bin, :close).list.join(" ")', :w, :$enc); my $out = ''; $p.stdout.tap: { $out ~= $_ }; my $end = $p.start; in-time { await talk($p); $p.close-stdin; await $end }; $out.words.map(*.Int).List }
law 'print, put and say encode as the constructor says', (('print', 'latin-1'), ('put', 'latin-1'), ('say', 'latin-1'), ('say', 'utf-8')).list, -> $how, $enc { my $s = 'Öl é'; my $want = $s ~ ($how eq 'print' ?? '' !! "\n"); my @latin = $want.comb.map(*.ord); my @utf = $want.comb.map({ .ord < 128 ?? .ord !! |(0xC0 + .ord div 64, 0x80 + .ord % 64) }); alike bytes-sent(*."$how"($s), :$enc), ($enc eq 'utf-8' ?? @utf !! @latin).List };
law 'stdout and stderr are decoded as the constructor or the stream says', ((True, 'stderr'), (False, 'stderr'), (False, 'stdout')).list, -> $by-new, $which { my $fh = $which eq 'stderr' ?? '$*ERR' !! '$*OUT'; my $p = child($fh ~ '.write(Blob.new(214, 108, 233))', :enc($by-new ?? 'latin-1' !! 'utf-8')); my $got = ''; my $s = $by-new ?? $p."$which"() !! $p."$which"(:enc('latin-1')); $s.tap: { $got ~= $_ }; in-time { await $p.start }; same-str $got, 'Ölé' };
law 'processes killed together from as many starts all end, with the signal they got', [4], -> $n { my @signal = SIGTERM, 'TERM', SIGTERM.value, Nil; my @p = (^$n).map: -> $i { start { my $p = child('sleep'); my $end = $p.start; my $k = start { await $p.ready; @signal[$i].defined ?? $p.kill(@signal[$i]) !! $p.kill }; await $k; (await $end).signal } }; alike in-time({ [await @p] }), [SIGTERM.value, SIGTERM.value, SIGTERM.value, SIGHUP.value] };
law 'a process killed at once, before it is ready, ends', [1], -> $ { my $p = child('sleep'); my $end = $p.start; $p.kill; my $r = in-time { await $end }; $r ~~ Proc && $r.signal != 0 };
law 'spurt gives True, and the file is as long as its bytes', ('', 'abc', "say 1;\nsay 2;\n", 'Привет', 'x' x 5000).list, -> $s { my $dir = $*TMPDIR.add("laws-streams-$*PID"); $dir.mkdir; LEAVE { .unlink for $dir.dir; $dir.rmdir }; my $f = $dir.add('a.txt'); my $n = $s.comb.map({ .ord < 128 ?? 1 !! 2 }).sum; $f.spurt($s) === True && equal($f.s, $n) && $f.slurp eq $s };

done-laws;
