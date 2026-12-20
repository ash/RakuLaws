# Laws behind roast/S13-overloading/metaoperators.t, operators.t and typecasting-long.t, and S13-syntax/aliasing.t: the spellings and
# the call forms that operators.raku and call-me.raku leave out.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

my @words = flat <OMG BBQ PONIES>, words-domain(:n(30));
my @args  = flat 0, 2, 42, 'a', 2.5, ints(:n(20)), strings(:n(20));
sub infix:<wtf>($a, $b) { $a ~ 'WTF' ~ $b }

law 'a new infix by itself, and between two lists in each of the four hyper forms', (|(('OMG', 'BBQ'), ('BBQ', 'OMG'), ('BBQ', 'PONIES')), |pairs-of(@words, @words)).List, -> $a, $b { my $want = ("{$a}WTF$b", "{$b}WTF$a"); my $w = $a; $w wtf= $b;
    ('infix' => same-str($a wtf $b, "{$a}WTF$b"), '=' => same-str($w, "{$a}WTF$b"), 'R' => same-str($b Rwtf $a, "{$a}WTF$b"), 'X' => alike((($a, $b) Xwtf ($a, $b)).List, ("{$a}WTF$a", "{$a}WTF$b", "{$b}WTF$a", "{$b}WTF$b")),
     '>><<' => alike((($a, $b) >>wtf<< ($b, $a)).List, $want), '<<<<' => alike((($a, $b) <<wtf<< ($b, $a)).List, $want), '>>>>' => alike((($a, $b) >>wtf>> ($b, $a)).List, $want), '<<>>' => alike((($a, $b) <<wtf>> ($b, $a)).List, $want), '[ ]' => same-str(([wtf] $a, $b, $a), "{$a}WTF{$b}WTF$a")) };
law 'a method call written as an infix dot inside a reduction', (0 .. 40).list, -> $n { my $sum = 0; for ^$n -> $k { $sum += $k if $k > 1 && !(2 ..^ $k).grep($k %% *) }; equal([+](^$n .grep: *.is-prime), $sum) };
law 'a sub reduced over a list of words, and as an infix', lists-of(@words, :n(40)), -> $l { my sub foo { $^a ~ $^b }; my sub times($a, $b) { $a * $b }; ($l.elems < 2 || same-str(([[&foo]] $l.list), $l.join)) && equal(2 [&times] 3 [&times] $l.elems, 6 * $l.elems) };
law 'a list of lists reduced with the comma in steps keeps the lists whole', (1 .. 6).list, -> $n { my @l = (^$n).map({ ("a$_", "b$_") }); my $want = (1 .. $n).map({ $n => @l.head($_).map(*.Str).join('|') }).map(*.value).join('-'); same-str(([\,] @l)».join('|').join('-'), $want) };
law 'a hyper assignment to the keys of a variable that was nothing', @args, -> $x { my $a; $a<a b c> »=» $x; ('each' => so(<a b c>.map({ $a{$_} eqv $x }).all), 'a Hash' => $a ~~ Hash && $a.elems == 3) };

# Calls of objects.
class Subs { has @.a is rw; method add(&c) { @.a.push(&c) }; method CALL-ME($self: |c) { @.a>>.(|c) } }
law 'a hyper call with ( ) on a list of subs calls each with the arguments', @args, -> $x { my $*res = 0; my @got; my sub some() { $*res = 42 }; my $f = Subs.new; $f.add(&some); $f(); my $g = Subs.new; $g.add({ @got.push($^v); 'one' }); $g.add({ @got.push($^v); 'two' }); my $r = $g($x); $*res == 42 && alike(@got.List, ($x, $x)) && alike($r.List, ('one', 'two')) };
class OnType  { method CALL-ME(OnType:U:) { 3 } }
class OnType1 { method CALL-ME(OnType1:U: $x) { ('one', $x) } }
law 'a CALL-ME for the type object, with nothing, a named or one argument', @args, -> $x { ('T.()' => OnType.() == 3, 'T(:a)' => OnType(:a) == 3, 'T.(:a)' => OnType.(:a) == 3, 'T(x)' => alike(OnType1($x), ('one', $x)), 'T.(x)' => alike(OnType1.($x), ('one', $x))) };
law 'the same with the wrong number of arguments is refused', ('OnType1(:a)', 'OnType1.()', 'OnType1.(:a)', 'OnType1(3, 4, 5)', 'OnType1.(3, 4, 5)'), -> $call { throws-a({ EVAL $call }) };
role Callable-Role { multi method CALL-ME(::?ROLE:U:) { ::?ROLE }; multi method CALL-ME(::?ROLE:U: \v) { v.raku } }
role Callable-Too does Callable-Role { }
law 'a role with CALL-ME called with nothing and with a value', (flat pi, e, @args), -> $x { ('role' => Callable-Role.() ~~ Callable-Role && same-str(Callable-Role($x), $x.raku) && same-str(Callable-Role.($x), $x.raku), 'a role that does it' => Callable-Too.() ~~ Callable-Role && same-str(Callable-Too.($x), $x.raku)) };
law 'a multi CALL-ME without arguments, with parentheses and with a dot', @args, -> $x { my class T { multi method CALL-ME() { 'none' }; multi method CALL-ME($a) { "one $a" }; multi method CALL-ME($a, $b) { "two $a $b" } }; my $o = T.new; $o() eq 'none' && $o.() eq 'none' && same-str($o.($x), "one $x") && same-str($o.($x, 4), "two $x 4") && same-str($o($x), "one $x") };

# Programs with operators of their own.
my @programs = ('$ = ""; sub postfix:<♥> ($) { "pass" }; "{ 5♥ }"', 'pass'), ('sub postfix:<§> ($x) { $x * 2 }; 3§', 6), ('sub postfix:<!>($arg) { if ($arg == 0) { 1 } else { ($arg-1)! * $arg } }; (5!, 5.!)', (120, 120)), ('sub infix:<times>($a, $b) { $a * $b }; my $s = "3 times 4"; "{ 3 times 4 } $s"', '12 3 times 4');
law 'a program that declares an operator and uses it, in a string too', @programs, -> ($p, $want) { alike(EVAL($p), $want) };

done-laws;
