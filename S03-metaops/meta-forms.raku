# Laws behind roast/S03-metaops/cross.t, zip.t, reverse.t, reduce.t, not.t and hyper.t:
# X, Z and R on every infix operator, metaoperators by their names (&infix:<X+>, &[Z+], prefix:<[**]>), and on operators of one's own.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

my @x = (1 .. 9).list;
my @l = lists-of(@x, :n(60), :max(4)).grep(*.elems).List;
# Infix operators that take two small positive numbers, each with its sub; and what X, Z and R make of it, compiled from source.
my @infixes = '+ - * / % ** div mod gcd lcm x xx ~ cmp leg <=> == != < > <= >= === !== eq ne lt gt eqv min max +& +| +^ => , before after && || // and or'.words.List;
# Sources compiled to one hash of what they give, all at once, or each by itself where that fails.
sub compiled(@pairs) { (try EVAL '%(' ~ @pairs.map({ "'{.key}' => ({.value})" }).join(', ') ~ ')') // %(@pairs.map({ .key => ((try EVAL "({.value})") // (-> |c { die 'does not compile' })) })) }
my %plain = compiled @infixes.map({ $_ => "-> \$a, \$b \{ \$a $_ \$b \}" });
my %meta  = compiled @infixes.map(-> $o { |<X Z R>.map(-> $m { "$m$o" => "-> \\a, \\b \{ a $m$o b \}" }) });
sub text(Mu \v) { v ~~ Iterable ?? '(' ~ v.map(-> Mu \x { text(x) }).join(' ') ~ ')' !! v.raku }
law 'X, Z and R with any infix operator: that operator on every pair, on each pair, and turned round', triples-of(@infixes, @l, @l, :n(300)), -> $o, $p, $q { my &op = %plain{$o}; my $n = min(+$p, +$q);
    ('X' => same-str(text(%meta{"X$o"}($p.List, $q.List).List), text($p.map(-> $a { |$q.map(-> $b { op($a, $b).item }) }).List)), 'Z' => same-str(text(%meta{"Z$o"}($p.List, $q.List).List), text((^$n).map({ op($p[$_], $q[$_]).item }).List)),
     'R' => same-str(text(%meta{"R$o"}($p[0], $q[0])), text(op($q[0], $p[0])))) };

# A metaoperator has a name, and the name is a sub.
my %named = compiled <+ - ~>.map(-> $o { |<X Z »« »» «« «»>.map(-> $m { my ($l, $r) = $m.chars == 2 ?? $m.comb !! ($m, ''); my $name = $l ~ $o ~ $r;
    ("$m$o" => "\&infix:<$name>, \&[$name], -> \\a, \\b \{ infix:<$name>(a, b) \}, -> \\a, \\b \{ a $name b \}") }) });
law 'the sub of X, Z and the hyper forms gives what the operator gives, under each of its names', triples-of(<+ - ~>, <X Z »« »» «« «»>, @l, :n(250)), -> $o, $m, $p { my \l = $p.List; my \r = $m eq '»«' ?? l.reverse.List !! $m eq '»»' ?? (3,) !! (|l, l[0]);
    my @subs = %named{"$m$o"}.list; my $want = @subs[3](l, r).List; ('&infix:<>' => alike(@subs[0](l, r).List, $want), '&[]' => alike(@subs[1](l, r).List, $want), 'infix:<>()' => alike(@subs[2](l, r).List, $want)) };
law 'a list in an item is one element for the subs too', pairs-of(@l, @l), -> $p, $q { my \l = $p.List; my $i = $q.List; my $n = l[0] + $i.elems; alike(&infix:<Z+>(l, $i).List, ($n,)) && alike(infix:<Z+>(l, $i).List, ($n,)) && alike(infix:<X+>(l, $i).List, l.map(* + $i.elems).List) };
law 'the same with one value on the side that fits itself', pairs-of(@l, @x), -> $p, $v { my $l := $p.List; alike(&infix:<»+»>($l, $v), $l.map(* + $v).List) && alike(infix:<«+«>($v, $l), $l.map(* + $v).List) && alike(&[«+»]($l, $v), $l.map(* + $v).List) };
law 'the sub of X and Z takes any number of lists', triples-of(@l, @l, @l), -> $p, $q, $r { my \a = $p.List; my \b = $q.List; my \c = $r.List; my $n = min(+$p, +$q, +$r);
    ('Z+' => alike(&infix:<Z+>(a, b, c).List, (^$n).map({ $p[$_] + $q[$_] + $r[$_] }).List) && alike(&[Z+](a, b, c).List, infix:<Z+>(a, b, c).List), 'X+' => alike(&infix:<X+>(a, b, c).List, $p.map(-> $x { |$q.map(-> $y { |$r.map(-> $z { $x + $y + $z }) }) }).List),
     'Z of nothing' => alike(infix:<Z>(), ().Seq)) };
law 'the subs of R, of ! and of a prefix or postfix hyper', pairs-of(@x, @x), -> $a, $b {
    ('R/' => same(&infix:<R/>($a, $b), $b / $a) && same(infix:<R/>($a, $b), $b / $a) && same(&[R/]($a, $b), $b / $a), 'RR/' => same(&infix:<RR/>($a, $b), $a / $b),
     '!===' => same(&infix:<!===>($a, $b), $a != $b) && same(infix:<!===>($a, $b), $a != $b) && same(&[!===]($a, $b), $a != $b), '!%%' => same(&infix:<!%%>($a, $b), $a % $b != 0), '![!%%]' => same(&infix:<![!%%]>($a, $b), $a % $b == 0),
     '-«' => alike(&prefix:<-«>(($a, $b)), (-$a, -$b)) && alike(prefix:<-«>(($a, $b)), (-$a, -$b)), '»i' => alike(&postfix:<»i>(($a, $b)), ($a * 1i, $b * 1i))) };
law 'the sub of a reduction folds its arguments', triples-of((1 .. 5).list, (1 .. 3).list, (0 .. 3).list), -> $a, $b, $c {
    ('[**]' => same(&prefix:<[**]>($a, $b, $c), $a ** ($b ** $c)) && same(prefix:<[**]>($a, $b, $c), $a ** ($b ** $c)), '[R**]' => same(&prefix:<[R**]>($a, $b, $c), $c ** ($b ** $a)) || same(&prefix:<[R**]>($a, $b, $c), ($c ** $b) ** $a),
     '[-]' => same(&prefix:<[-]>($a, $b, $c), $a - $b - $c)) };
law '[R**] of 2, 3 and 4 is 4 ** 3 ** 2 taken from the other end', [1], -> $ { same(&prefix:<[R**]>(2, 3, 4), 262144) && same(&prefix:<[**]>(2, 3, 4), 2417851639229258349412352) };
law '![!op] is op again',                    pairs-of(<a b c>, <a b c>), -> $a, $b { same($a ![!eq] $b, $a eq $b) && same($a !eq $b, $a ne $b) };
law 'an operator of one\'s own takes the metaoperators, and the one nearest wins', (|(((1, 2, 3), (1,)),), |pairs-of(@l.grep(*.elems > 1).List, @l)).List, -> $p, $q { sub infix:<op>($a, $b) { $a - $b }; my $outer = &infix:<Rop>(2, 3); my $inner; { sub infix:<op>($a, $b) { $a ** $b }; $inner = &infix:<Rop>(2, 3) };
    sub infix:<more-than-plus>($a, $b) { $a + $b + 1 }
    ('own' => same($outer, 1) && same($inner, 9), 'R' => same($p[0] Rop $q[0], $q[0] - $p[0]), 'X' => alike(($p.List Xop $q.List).List, ($p.List X- $q.List).List), 'Z' => alike(($p.List Zop $q.List).List, ($p.List Z- $q.List).List),
     '[ ]' => same(([more-than-plus] $p.list), $p.sum + $p.elems - 1), '[\\ ]' => alike(([\more-than-plus] $p.list).List, (^$p).map({ $p.head($_ + 1).sum + $_ }).List)) };
law 'an operator that chains, reduced, is tried on all neighbours', @l.map({ [|$_, .tail - 1, .tail - 2] }).List, -> $l { sub infix:<eog>($a, $b) is assoc<chain> { so $a == $b + 1 }; same(([eog] $l.list), so $l.rotor(2 => -1).map(-> ($a, $b) { $a == $b + 1 }).all) && ([eog] $l.tail(3)) };

law 'a metaoperator on a metaoperator has a name too', pairs-of(@l, @l), -> $p, $q { my \l = $p.List; my \r = $q.List; my $n = min(+$p, +$q);
    ('Xxx' => &infix:<Xxx> ~~ Block && same-str(text(&infix:<Xxx>(l, r)), text(l.map(-> $a { |r.map(-> $b { $a xx $b }) }))), 'ZXxx' => &infix:<ZXxx> ~~ Block && same-str(text(&infix:<ZXxx>(l, r)), text((^$n).map({ ((l[$_] xx r[$_]),) }))),
     'XXXXXxx' => &infix:<XXXXXxx> ~~ Block, 'XZX~' => &infix:<XZX~> ~~ Block && same-str(text(&infix:<XZX~>(l, r)), text(l.map(-> $a { |r.map(-> $b { (($a ~ $b,),) }) })))) };

done-laws;
