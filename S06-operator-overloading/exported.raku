# Laws behind roast/S06-operator-overloading/imported-subs.t, methods.t and workout.t: operators that come from a
# module file, and the vectors of workout.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

my $dir = $*TMPDIR.add("laws-exported-$*PID");
$dir.mkdir;
$dir.add('OpsOfLaws.rakumod').spurt: q:to/MODULE/;
    unit module OpsOfLaws;
    sub postfix:<!>(Int $x)      is export(:DEFAULT) { [*] 1..$x }
    sub infix:<yadayada>($a, $b) is export(:DEFAULT) { $a ~ ".." ~ $b }
    sub prefix:<¢>($a)           is export(:DEFAULT) { "$a cent" }
    sub infix:<±>($a, $b)        is export(:DEFAULT) { $a - $b .. $a + $b }
    class NotANumber is export { has $.number; }
    sub infix:<NAN+>(NotANumber $a, NotANumber $b) is export(:DEFAULT) { NotANumber.new(:number($a.number + $b.number)) }
    multi sub infix:<+>(NotANumber $a, NotANumber $b) is export(:DEFAULT) { NotANumber.new(:number($a.number + $b.number)) }
    sub infix:<notthere>($a, $b) { $a + $b }
    sub circumfix:<answer[ ]>("Life, the Universe, and Everything") is export(:DEFAULT) { 42 }
    MODULE

# Every program is tried in one process: in a block that uses the module, and the last ones outside it.
my @uses =
    ('postfix', '5!', '120'), ('infix', '"a" yadayada "b"', 'a..b'), ('infix=', 'my $a = "a"; $a yadayada= "b"; $a', 'a..b'), ('prefix of a string', '¢"foo"', 'foo cent'),
    ('prefix', '¢4', '4 cent'), ('infix to a Range', '(3 ± 4).raku', '-1..7'), ('infix with a sign', '(N(4) NAN+ N(-1)).number', '3'), ('multi of a builtin', '(N(4) + N(-1)).number', '3'),
    ('infix= with a sign', 'my $a = N(4); $a NAN+= N(-1); $a.number', '3'), ('+=', 'my $a = N(4); $a += N(-1); $a.number', '3'), ('the builtin', '4 + 2', '6'),
    ('not exported', '3 notthere 4', 'X::Syntax::Confused Two terms in a row'), ('circumfix', 'answer["Life, the Universe, and Everything"]', '42'), ('outside', '5!', 'X::Syntax::Confused');
$dir.add('uses.raku').spurt: q:to/PROGRAM/;
    use MONKEY-SEE-NO-EVAL;
    my @lines = $*PROGRAM.parent.add('list').lines;
    my @out;
    sub of($r, $e, $outside = False) { @out.push: $r.defined ?? ~$r !! $e.^name ~ ($outside ?? '' !! " {$e.?reason // ''}") }
    {
        use OpsOfLaws;
        my sub N($n) { NotANumber.new(:number($n)) }
        for @lines.head(*-1) -> $code { my $r = try EVAL $code; of($r, $!) }
    }
    { my $r = try EVAL @lines.tail; of($r, $!, True) }
    print @out.join("\n");
    PROGRAM
$dir.add('list').spurt: @uses.map(*[1]).join("\n");
sub ran(*@args) { my $p = run $*EXECUTABLE, |@args, :out, :err; my $out = $p.out.slurp(:close); my $err = $p.err.slurp(:close); %( :$out, :$err, code => $p.exitcode ) }
my %ran = ran("-I$dir", $dir.add('uses.raku').Str);
my @got = %ran<out>.lines;
law 'what a module exports as an operator is one where the module is used, and only there', (^@uses).list, -> $i {
    (@got[$i] // '') eq @uses[$i][2] || Mismatch.new(got => @got[$i] // %ran<err>, want => @uses[$i].List) };
sub clear($d) { for $d.dir { .d ?? clear($_) !! .unlink }; $d.rmdir }
clear($dir);

# ---- a program that must stay silent ----

law 'a method named after a postcircumfix gives no warnings', [1], -> $ {
    my %r = ran('-e', "class A \{ method postcircumfix:<\{ \}>() \{\} \}; my &r = \{\nmy \$a \}; if 0 \{ if 0 \{ my \$a \} \}");
    ('silent' => same-str(%r<err>, ''), 'code' => equal(%r<code>, 0)) };

# ---- precedence of the imported, in the order of the calls ----

my @results;
module Ordered {
    sub infix:<o1>($a, $b) is looser(&infix:<+>) is export { push @results, 1 }
    sub infix:<o2>($a, $b) is tighter(&infix:<+>) is export { push @results, 2 }
    our sub inside { 1 o1 1 o2 1 }
}
import Ordered;
law 'the tighter of two operators is called first, in the module and where it is imported', <inside outside>, -> $where {
    @results = ();
    $where eq 'inside' ?? Ordered::inside() !! (1 o1 1 o2 1);
    alike(@results, [2, 1]) };

# ---- the vectors of workout.t ----

my class Vector {
    has @.coords;
    multi method new(*@x where { @x.elems == 3 }) { self.bless(coords => @x) }
    multi method new(@x where { @x.elems == 3 })  { self.bless(coords => @x) }
    multi method abs() { sqrt([+](self.coords »*« self.coords)) }
    multi method Num() { die "Can't get Num from Vector" }
}
my multi sub infix:<+>(Vector $a, Vector $b) { Vector.new($a.coords »+« $b.coords) }
my multi sub infix:<->(Vector $a, Vector $b) { Vector.new($a.coords »-« $b.coords) }
my multi sub prefix:<->(Vector $a) { Vector.new(0 «-« $a.coords) }
my multi sub infix:<*>(Vector $a, $b) { Vector.new($a.coords »*» $b) }
my multi sub infix:<*>($a, Vector $b) { Vector.new($a «*« $b.coords) }
my multi sub infix:</>(Vector $a, $b) { Vector.new($a.coords »/» $b) }
my sub infix:<⋅>(Vector $a, Vector $b) { [+]($a.coords »*« $b.coords) }
my @triples = (3, -3/2, 5.4), (0.1, 1/5, 0.3), (-1/2, 2, 34), (1.0, 1/5, 0.3), (1, 2, 3), (0, 1, 0), (0, .99999999, 0), |(^30).map({ (^3).map({ (rnd(401) - 200) / (1 + rnd(9)) }).eager.List });
law 'a vector is made of three numbers, one by one or in a list, and of no other number of them', @triples, -> $t {
    my @list = $t.list;
    my ($one, $all) = Vector.new(|@list), Vector.new(@list);
    ('type' => $one.WHAT === Vector && $all.WHAT === Vector, 'coords' => alike($one.coords.List, @list.List) && alike($all.coords.List, @list.List),
     'four' => throws-a({ Vector.new(|@list, 4) }), 'two in a list' => throws-a({ Vector.new([@list.head(2)]) })) };
law 'the operators of vectors, coordinate by coordinate', (((-1/2, 2, 34), (1.0, 1/5, 0.3)), |pairs-of(@triples, @triples, :n(60))).List, -> $s, $t {
    my @s = $s.list; my @t = $t.list;
    my ($v, $w) = Vector.new(|@s), Vector.new(|@t);
    my $dot = (^3).map({ @s[$_] * @t[$_] }).sum;
    sub each(&f) { (^3).map({ f(@s[$_], @t[$_]) }).List }
    ('+' => alike(($v + $w).coords.List, each(-> $a, $b { $a + $b })), '-' => alike(($v - $w).coords.List, each(-> $a, $b { $a - $b })), 'prefix -' => alike((-$v).coords.List, each(-> $a, $ { 0 - $a })),
     'k * v' => alike(((3/2) * $v).coords.List, each(-> $a, $ { 1.5 * $a })), 'v * k' => alike(($v * (3/2)).coords.List, each(-> $a, $ { $a * 1.5 })), 'v / k' => alike(($v / (2/3)).coords.List, each(-> $a, $ { $a * 1.5 })),
     '⋅' => equal($v ⋅ $w, $dot), 'abs' => near($v.abs, @s.map(* ** 2).sum.sqrt),
     '+=' => alike(do { my $x = $v; $x += $w; $x.coords.List }, each(-> $a, $b { $a + $b })), '-=' => alike(do { my $x = $v; $x -= $w; $x.coords.List }, each(-> $a, $b { $a - $b })),
     '*=' => alike(do { my $x = 3/2; $x *= $v; $x.coords.List }, each(-> $a, $ { 1.5 * $a })), '/=' => alike(do { my $x = $v; $x /= (2/3); $x.coords.List }, each(-> $a, $ { $a * 1.5 })), '⋅=' => equal(do { my $x = $v; $x ⋅= $w; $x }, $dot),
     'R-' => alike(($w R- $v).coords.List, each(-> $a, $b { $a - $b })), 'R*' => alike(((3/2) R* $v).coords.List, each(-> $a, $ { 1.5 * $a })) && alike(($v R* (3/2)).coords.List, each(-> $a, $ { 1.5 * $a })),
     'R/' => alike(((2/3) R/ $v).coords.List, each(-> $a, $ { $a * 1.5 })), 'R⋅' => equal($v R⋅ $w, $dot)) };
law 'reductions and hyperoperators of a list of vectors', (((-1/2, 2, 34), (1.0, 1/5, 0.3)), |pairs-of(@triples, @triples, :n(30))).List, -> $s, $t {
    my ($v, $w) = Vector.new(|$s.list), Vector.new(|$t.list);
    my @vectors = $v, $w, $v + $w, $v - $w, $w - $v;
    my @plain = @vectors.map(*.coords.List);
    sub same-vectors($got, &want) { alike($got.map(*.coords.List).List, @plain.map(-> $c { $c.map(&want).List }).List) }
    sub at($got, &want) { $got.elems == 3 && so (^3).map(-> $i { so equal($got[$i], want($i)) }).all or Mismatch.new(:$got, want => (^3).map(&want).List) }
    ('[+]' => at(([+] @vectors).coords, -> $i { 2 * $s[$i] + 2 * $t[$i] }), '[-]' => at(([-] @vectors).coords, -> $i { -2 * $t[$i] }),
     '»*»' => same-vectors((@vectors »*» 2), * * 2), '»+«' => same-vectors((@vectors »+« @vectors), * * 2), '»*» twice' => same-vectors(((@vectors »*» 2) »*» 2), * * 4),
     '«*«' => same-vectors((2 «*« @vectors), * * 2), '«*« twice' => same-vectors((2 «*« (2 «*« @vectors)), * * 4), '»+« thrice' => same-vectors((@vectors »+« @vectors »+« @vectors »+« @vectors), * * 4),
     '».sqrt and ».abs' => so ((@vectors »⋅« @vectors)».sqrt.list Z @vectors».abs.list).map(-> ($a, $b) { so near($a, $b) }).all) };

done-laws;
