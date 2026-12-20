# Laws behind roast/S16-io/print.t, say.t, put.t, note.t, bare-say.t, say-and-ref.t and prompt.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use MONKEY-SEE-NO-EVAL;
use Test::Laws;

my $dir = $*TMPDIR.add("rakulaws-s16-print-$*PID"); $dir.mkdir;
END { if $dir { .unlink for $dir.dir; $dir.rmdir } }
my $file = $dir.add('out'); my $in = $dir.add('in');
# What code writes to $*OUT, or to $*ERR. The bytes are decoded here, since slurp reads CR LF as \n.
sub written { $file.slurp(:bin).decode }
sub out(&code, |c) { { my $*OUT = $file.open(:w, |c); code(); $*OUT.close }; written }
sub err(&code, |c) { { my $*ERR = $file.open(:w, |c); code(); $*ERR.close }; written }
# What code writes to a handle it is given.
sub to-handle(&code, |c) { my $fh = $file.open(:w, |c); code($fh); $fh.close; written }

class Shown { has $.v; method gist { "<$!v>" }; method Str { "[$!v]" } }
my @values = (|ints(:n(25)), |rats(:n(15)), |strings(:n(40)), |(1.5e0, Inf, NaN, True, Order::Less, 3+4i, 'a' => 1, 1 .. 5, Int, Str, Any), |(^12).map({ Shown.new(v => rnd(100)) }).eager,
    |int-lists(:n(20), :max(5)), |lists-of(words-domain(:n(20)), :n(20), :max(4)).map({ .List.item }),
    # The values of Roast.
    '', 'a', 'abc', 'flurb', 42, IO, $(), $(<a b c>), $('o', 'k'), $[<o k k>], $[1, 2, 3], $[<a b>, (42, (3, 5))]).list;
# Those that have a string without a warning.
my @printable = @values.grep(*.defined).list;

law 'say writes the gist and a line end',    @values, -> $v { my $want = $v.gist ~ "\n";
    ('sub' => same-str(out({ say $v }), $want), 'method' => same-str(out({ $v.say }), $want), 'handle' => same-str(to-handle({ .say($v) }), $want), 'indirect' => same-str(to-handle(-> $fh { say $fh: $v }), $want)) };
law 'note does that on $*ERR, and writes nothing on $*OUT', @values, -> $v { my $want = $v.gist ~ "\n"; my $other = 'x';
    ('sub' => same-str(err({ note $v }), $want), 'method' => same-str(err({ $v.note }), $want), '$*OUT' => do { $other = do { my $buf; { my $o = $dir.add('o'); my $*OUT = $o.open(:w); err({ note $v }); $*OUT.close; $buf = $o.slurp }; $buf }; same-str($other, '') }) };
law 'print writes the string and nothing more', @printable, -> $v { my $want = $v.Str;
    ('sub' => same-str(out({ print $v }), $want), 'method' => same-str(out({ $v.print }), $want), 'handle' => same-str(to-handle({ .print($v) }), $want)) };
law 'put writes the string and a line end',  @printable, -> $v { my $want = $v.Str ~ "\n";
    ('sub' => same-str(out({ put $v }), $want), 'method' => same-str(out({ $v.put }), $want), 'handle' => same-str(to-handle({ .put($v) }), $want)) };
law 'several arguments are written one after another', (|(('o', 'k', 'k'), (Shown.new(v => 1), 'foo', ''), (Shown.new(v => 1), 'foo', 42)), |triples-of(@printable, @printable, @printable, :n(120))).List, -> $a, $b, $c { my ($g, $s) = ($a, $b, $c).map(*.gist).join, ($a, $b, $c).map(*.Str).join;
    ('say' => same-str(out({ say $a, $b, $c }), "$g\n"), 'note' => same-str(err({ note $a, $b, $c }), "$g\n"), 'print' => same-str(out({ print $a, $b, $c }), $s), 'put' => same-str(out({ put $a, $b, $c }), "$s\n"),
     'handle' => same-str(to-handle({ .say($a, $b, $c) }), "$g\n") && same-str(to-handle({ .print($a, $b, $c) }), $s) && same-str(to-handle({ .put($a, $b, $c) }), "$s\n")) };
law 'writing is in order, and all of it is there at the end', lists-of(strings(:n(40)), :n(60)), -> @l { same-str(out({ print $_ for @l; say @l.elems; put $_ for @l }), @l.join ~ "{+@l}\n" ~ @l.map({ "$_\n" }).join) };
law 'with no argument, say and put write a line end and print nothing', (1 .. 3).list, -> $n {
    ('say()' => same-str(out({ say() for ^$n }), "\n" x $n), 'put()' => same-str(out({ put() for ^$n }), "\n" x $n), 'print()' => same-str(out({ print() for ^$n }), ''),
     'say ()' => same-str(out({ say () }), "()\n"), 'put ()' => same-str(out({ put () }), "\n"), 'print ()' => same-str(out({ print () }), '')) };
law 'all of them give back True',            @printable.head(40), -> $v { my @r; out({ @r.push: (say $v), (print $v), (put $v) }); err({ @r.push: (note $v) }); to-handle({ @r.push: .say($v), .print($v), .put($v) }); so @r.map(* === True).all && @r == 7 };
law 'nl-out ends say and put, and print is as before', pairs-of(@printable, ('', '|', "\r\n", 'END')), -> $v, $nl { my &three = { say $v; put $v; print $v };
    ('$*OUT' => same-str(out(&three, :nl-out($nl)), $v.gist ~ $nl ~ $v.Str ~ $nl ~ $v.Str), 'note' => same-str(err({ note $v }, :nl-out($nl)), $v.gist ~ $nl)) };
law 'printf writes what sprintf makes, with no line end', pairs-of(ints(:n(40)), strings(:n(40))), -> $n, $s { same-str(out({ printf '%s=%d;', $s, $n }), sprintf('%s=%d;', $s, $n)) };

# Which method is asked, and how often
class Counted { has $.g = 0; has $.s = 0; method gist { $!g++; 'gist' }; method Str { $!s++; 'Str' } }
law 'say and note call gist once and Str never; print and put the other way round', <say note print put>, -> $how { my $o = Counted.new; my &call = { $how eq 'say' ?? (say $o) !! $how eq 'note' ?? (note $o) !! $how eq 'print' ?? (print $o) !! (put $o) };
    my $t = $how eq 'note' ?? err(&call) !! out(&call); my $gist = $how eq 'say' | 'note'; ('text' => $t.trim eq ($gist ?? 'gist' !! 'Str'), 'gist' => equal($o.g, +?$gist), 'Str' => equal($o.s, +!$gist)) };
law 'say asks even a Str for its gist',      strings(:n(20)), -> $s { my $odd = $s but role { method gist { 'other' } }; same-str(out({ say $odd }), "other\n") && same-str(err({ note $odd }), "other\n") && same-str(out({ print $odd }), $s) };
law 'a Junction is written whole by say, and eigenstate by eigenstate by print', pairs-of((1 .. 9), (11 .. 19), :n(20)), -> $a, $b { same-str(out({ say any($a, $b) }), "any($a, $b)\n") && out({ print any($a, $b) }) eq "$a$b" | "$b$a" };
law 'a bare say, put or print is an error when compiled', ('say', 'print', 'put', 'say for 1', 'say  for 1', 'put for 1'), -> $c { throws-a({ EVAL $c }, X::Comp) };

# prompt
my @answers = words-domain(:n(40));
law 'prompt writes the string of what it is given and reads a line', pairs-of(@printable, @answers), -> $p, $a { $in.spurt("$a\nsecond\n"); my ($got, $next);
    my $t = do { my $*IN = $in.open; my $o = out({ $got = prompt($p); $next = $*IN.get }); $*IN.close; $o };
    ('written' => same-str($t, $p.Str), 'read' => same-str($got, $a), 'next' => same-str($next, 'second')) };
law 'prompt minds nl-in of the input and not nl-out of the output', @answers, -> $a { $in.spurt("$a;b;"); my $got; my $t = do { my $*IN = $in.open(:nl-in(';')); my $o = out({ $got = prompt('p? ') }, :nl-out('MEOW')); $*IN.close; $o }; same-str($t, 'p? ') && same-str($got, $a) };
law 'prompt with nothing to say writes nothing', @answers.head(20), -> $a { $in.spurt("$a\n"); my $got; my $t = do { my $*IN = $in.open; my $o = out({ $got = prompt() }); $*IN.close; $o }; same-str($t, '') && same-str($got, $a) };

done-laws;
