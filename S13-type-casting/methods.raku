# Laws behind roast/S13-type-casting/methods.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @strings = strings(:n(60));
my @nums    = (^80).map({ (rnd(2001) - 1000) / (1 + rnd(8)) }).List;

# Objects whose conversions give what they are told to.
class Text   { has $.s; method Str()     { $!s } }
class Ish    { has $.s; method Stringy() { $!s } }
class Number { has $.n; method Numeric() { $!n } }
class Whole  { has $.n; method Int()     { $!n }; method Num() { $!n.Num } }

law 'the prefix ~ calls Stringy',                 @strings, -> $s { same-str(~Ish.new(:$s), $s) };
law 'the prefix + calls Numeric',                 @nums,    -> $n { same(+Number.new(:$n), $n) && same(-Number.new(:$n), -$n) };
law 'arithmetic and == call Numeric', pairs-of(@nums, @nums, :n(120)), -> $a, $b { my $x = Number.new(n => $a); my $y = Number.new(n => $b);
    ('+' => same($x + $y, $a + $b), '*' => same($x * 2, $a * 2), '==' => ($x == $y) === ($a == $b)) };
law 'Str(x) is x.Str, and an interpolated object as well', @strings, -> $s { my $o = Text.new(:$s); ('method' => same-str($o.Str, $s), 'Str(x)' => same-str(Str($o), $s), '"$x"' => same-str("<$o>", "<$s>"), '~' => same-str('' ~ $o, $s)) };
law 'Int(x) is x.Int, Num(x) is x.Num',           (-50 .. 50).list, -> $n { my $o = Whole.new(:$n); same(Int($o), $n) && same(Num($o), $n.Num) };
law 'T(x) is x.T for the built-in types',         @nums, -> $n { ('Int' => same(Int($n), $n.Int), 'Num' => same(Num($n), $n.Num), 'Str' => same(Str($n), $n.Str), 'Rat' => same(Rat($n), $n.Rat), 'Complex' => same(Complex($n), $n.Complex), 'Bool' => same(Bool($n), $n.Bool)) };
law 'Str of a string is the string, however often', (|@strings, 'hello').List, -> $s { same($s.Str, $s) && same($s.Str.Str, $s) && same(Str($s), $s) && same($s.chars.Str.Str, "{$s.chars}") };
law 'a class may be a Cool with a Str of its own', @nums, -> $n { my class C is Cool { has $.a; method Str() { ~$!a } }; my $o = C.new(a => $n); ('attribute' => same($o.a, $n), 'Str' => same-str($o.Str, ~$n) && same-str(Str($o), ~$n), 'as a string' => equal($o.chars, $n.chars) && same-str($o.flip, $n.flip)) };
law 'a class that is a Str is one',               words-domain(:n(30)), -> $w { my class S is Str { has $.a }; my $o = S.new(value => $w, a => 1); ('type' => $o ~~ S && $o ~~ Str, 'value' => $o eq $w && equal($o.chars, $w.chars), 'attribute' => equal($o.a, 1), 'Str' => $o.Str ~~ Str, 'made with nothing' => S.new.WHAT === S && S.new ~~ S && S.new ~~ Str && S.new.isa(Str) && S.new.defined) };
law 'a parameter with a coercion type converts its argument', @nums, -> $n { my sub i(Int() $x) { $x }; my sub s(Str() $x) { $x }; my sub f(Int(Rat) $x) { $x }; same(i($n), $n.Int) && same(s($n), $n.Str) && same(f($n), $n.Int) && same(i(~$n), (~$n).Int) };
law 'T() without an argument has the number 0',    (Int(), Num(), Rat(), Numeric(), Cool()), -> \t { quietly { t == 0 && !t.defined } };
law 'Str of an object of a child of Str is the object itself', (flat words-domain(:n(20)), '').List, -> $w { my class S is Str { has $.a }; my $o = S.new(value => $w, a => 7); my $s = $o.Str; ('type' => $s.WHAT === S && $s ~~ Str, 'attribute' => equal($s.a, 7), 'text' => $s eq $w, 'empty' => S.new.Str.WHAT === S && S.new.Str eq '') };

law 'a Cool with a Str and an attribute of its own, made with and without a value', (|@nums, 'RT', '', True), -> $n { my class C is Cool { has $.a; method Str() { ~$!a } }; my class D is Cool { has $.a = $n; method Str() { ~$!a } }; my $o = C.new(a => $n); my $d = D.new;
    ('attribute' => same($o.a, $n) && same($d.a, $n), 'Str' => same-str($o.Str, ~$n) && same-str($d.Str, ~$n), 'Str( )' => same-str(Str($o), ~$n) && same-str(Str(D.new), ~$n)) };

done-laws;
