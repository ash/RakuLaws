# Laws behind roast/S16-io/print.t, words.t, comb.t, eof.t, lines.t and supply.t: how a Junction is printed, what a slice of the words of a
# file reads, and what spurt and an empty file answer. What is printed goes to files of one's own.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my $dir = $*TMPDIR.resolve.add("rakulaws-s16-junctions-$*PID"); $dir.mkdir;
END { if $dir { .unlink for $dir.dir; $dir.rmdir } }
my $n = 0;
sub fresh { $dir.add("p{ $n++ }") }
sub made($x) { my $f = fresh(); $f.spurt($x); $f }

# What something prints, on the output and among the errors
sub printed(&do) { my ($o, $e) = fresh(), fresh(); { my $*OUT = $o.open(:w); my $*ERR = $e.open(:w); do(); $*OUT.close; $*ERR.close }; my @t = $o.slurp, $e.slurp; $_.unlink for $o, $e; @t.List }
# Things that count how often their text was asked for, and say it
class Counted is Cool { has $.name; has $.strs = 0; has $.gists = 0; method Str { "<{$!name}s{ $!strs++ }>" }; method gist { "<{$!name}g{ $!gists++ }>" } }
# Junctions of one to four of them, some inside another
sub some-of($k) { (^$k).map({ Counted.new(:name(('a' .. 'd')[$_])) }).List }
my @shapes = (<all any one none> X (1 .. 4) X (False, True)).List;
sub junction-of($kind, @them, $nested) { my &of = { my @l = $^l.list; $kind eq 'all' ?? all(@l) !! $kind eq 'any' ?? any(@l) !! $kind eq 'one' ?? one(@l) !! none(@l) }; $nested ?? of((@them.head, any(|@them.skip, @them.head))) !! of(@them) }
sub texts($t) { $t.comb(/'<' <-[<>]>+ '>'/).List }

law 'print, printf and sprintf of a Junction are done once for each of its states, and ask each for its Str once', (@shapes X <sub method handle> X <print printf sprintf>).map({ (|.[0], .[1], .[2]) }).grep({ !(.[4] eq 'sprintf' && .[3] eq 'handle') }).List, -> $kind, $k, $nested, $form, $what { my @them = some-of($k); my \j = junction-of($kind, @them, $nested); my $states = $nested ?? $k + 1 !! $k;
    my ($out, $err) = printed({ $what eq 'print' ?? ($form eq 'sub' ?? print(j) !! $form eq 'method' ?? j.print !! $*OUT.print(j)) !! $what eq 'printf' ?? ($form eq 'sub' ?? printf(j) !! $form eq 'method' ?? j.printf !! $*OUT.printf(j)) !! ($form eq 'sub' ?? print(sprintf(j)) !! print(j.sprintf)) }).list;
    my @want = @them.map({ "<{.name}s0>" }); @want.push('<as1>') if $nested; alike(texts($out).sort.List, @want.sort.List) && same-str($out, texts($out).join) && same-str($err, '') && equal(@them.map(*.strs).sum, $states) && equal(@them.map(*.gists).sum, 0) };
law 'say and note of a Junction write it whole, on one line, with the gist of each state', (@shapes X <sub method handle> X <say note>).map({ (|.[0], .[1], .[2]) }).grep({ !(.[4] eq 'note' && .[3] eq 'handle') }).List, -> $kind, $k, $nested, $form, $what { my @them = some-of($k); my \j = junction-of($kind, @them, $nested);
    my ($out, $err) = printed({ $what eq 'say' ?? ($form eq 'sub' ?? say(j) !! $form eq 'method' ?? j.say !! $*OUT.say(j)) !! ($form eq 'sub' ?? note(j) !! j.note) }).list; ($out, $err) = ($err, $out) if $what eq 'note';
    my @want = @them.map({ "<{.name}g0>" }); @want.push('<ag1>') if $nested; same-str($err, '') && equal($out.lines.elems, 1) && $out.starts-with("$kind\(") && $out.ends-with(")\n") && alike(texts($out).sort.List, @want.sort.List) };

# Words of a file
my @words = <I ♥ Raku one two three 0 a.b x>;
my @texts = (|(^12).map({ (^(4 + rnd(8))).map({ one-of(@words) }).join(one-of((' ', "\n", "  \t", "\n\n"))) ~ one-of(('', "\n", '  ')) }), 'a b c').List;
law 'a slice of the words of a file or a handle is that slice of them all; a place past a limit is Any; the handle stays open', (@texts X ((1, 2), (0,), (2, 0), (0, 1, 2)) X (Any, 2, 100) X (False, True)).List, -> $x, @at, $limit, $close { my $p = made($x); my @all = $x.words; my @seen = $limit.defined ?? @all.head($limit) !! @all; my @want = @at.map({ @seen[$_] // Any }); my @a = $limit.defined ?? ($limit,) !! (); my %o = $close ?? { :close } !! {};
    my $h = $p.open; my @m = $h.words(|@a, |%o)[|@at]; my $open = $h.opened; $h.close; my $g = $p.open; my @s = words($g, |@a, |%o)[|@at]; $g.close; my @p = $p.words(|@a)[|@at]; my $all = $p.words.elems; $p.unlink;
    ('method' => alike(@m.List, @want.List), 'sub' => alike(@s.List, @want.List), 'path' => alike(@p.List, @want.List), 'open' => $close || $open, 'elems' => equal($all, +@all)) };
law 'comb of a file by a regex is a Seq of its matches, up to a limit, and :close closes the handle when they are all taken', (('abc', "a b\ncd♥", '', 'xyz ' x 5) X (Any, 2, 0, 100) X (False, True)).List, -> $x, $limit, $close { my $p = made($x); my @all = $x.comb.grep({ $_ ~~ /\w/ }); @all = @all.head($limit) if $limit.defined; my $h = $p.open; my \got = $h.comb(/\w/, |($limit.defined ?? ($limit,) !! ()), |($close ?? { :close } !! {})); my $seq = got ~~ Seq; my @got = got.List; my $open = $h.opened; $h.close; $p.unlink; $seq && alike(@got.List, @all.List) && same($open, !$close) };

# What they answer
law 'spurt gives True, by sub or method, for text or bytes, over, after or in place of nothing', (('some text', '', Blob.new(1, 2, 200)) X ({ }, { :append }, { :createonly })).List, -> $what, %o { my ($p, $q) = fresh(), fresh(); my $ok = same($p.spurt($what, |%o), True) && same(spurt(~$q, $what, |%o), True) && same(spurt($q, $what), True); .unlink for $p, $q; $ok };
law 'a handle on an empty file is not at its end until something was read', ({ }, { :bin }), -> %o { my $p = made(''); my $h = $p.open(|%o); my $before = $h.eof; %o<bin> ?? $h.read(42) !! $h.get; my $after = $h.eof; $h.close; same($before, False) && same($after, True) };

done-laws;
