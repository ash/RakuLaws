# Laws behind roast/S16-unfiled/rebindstdhandles.t
# Roast skips both of its tests for Rakudo, as a regression; the laws that bind with := are broken there for that reason.
# Not covered: getpeername.t, which connects to a server on the internet
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my $dir = $*TMPDIR.add("rakulaws-s16-rebind-$*PID"); $dir.mkdir;
END { if $dir { .unlink for $dir.dir; $dir.rmdir } }
my ($o, $e) = $dir.add('out'), $dir.add('err');
my @s = strings(:n(40));

law 'a lexical $*OUT does the same for its scope, and calls made from it', pairs-of(@s, @s), -> $a, $b { my sub speak($x) { print $x }; my $fh = $o.open(:w); { my $*OUT = $fh; speak($a); { my $*OUT = $e.open(:w); speak('elsewhere'); $*OUT.close }; speak($b) }; $fh.close;
    ('outer' => same-str($o.slurp, $a ~ $b), 'inner' => same-str($e.slurp, 'elsewhere')) };
law 'the two are apart',                     @s.head(20), -> $s { { my $*OUT = $o.open(:w); my $*ERR = $e.open(:w); say "o$s"; note "e$s"; $*OUT.close; $*ERR.close }; same-str($o.slurp, "o$s\n") && same-str($e.slurp, "e$s\n") };
law '$*IN can be a file for a scope',           @s.grep({ !.contains(/\v/) }).list, -> $s { $o.spurt("$s\nmore\n"); my ($l, $r); my $fh = $o.open; { temp $*IN = $fh; $l = $*IN.get; $r = $*IN.slurp }; $fh.close; same-str($l, $s) && same-str($r, "more\n") };

law 'what is printed goes where $*OUT is bound, and to the old place once it is bound back', @s, -> $s { my $old := $*OUT; my $fh = $o.open(:w); $*OUT := $fh; print $s; say $s; my $there = $*OUT === $fh; $*OUT := $old; $fh.close;
    ('bound' => $there, 'back' => $*OUT === $old, 'text' => same-str($o.slurp, $s ~ $s ~ "\n")) };
law 'what is noted or warned goes where $*ERR is bound', @s, -> $s { my $old := $*ERR; my $fh = $e.open(:w); $*ERR := $fh; note $s; warn "careful"; $*ERR := $old; $fh.close; my $t = $e.slurp;
    ('note' => $t.starts-with("$s\n"), 'warn' => $t.substr($s.chars + 1).starts-with('careful'), 'back' => $*ERR === $old) };
law 'once $*OUT is bound back, a lexical one is seen by what is called, as before', @s.head(10), -> $s { my sub speak($x) { print $x }; my $old := $*OUT; $*OUT := $*ERR; $*OUT := $old;
    my $fh = $o.open(:w); { my $*OUT = $fh; speak($s); print '!' }; $fh.close; same-str($o.slurp, "$s!") };

done-laws;
