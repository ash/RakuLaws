# Laws behind roast/S02-literals/*.t: programs that must be refused, or must die, each with its own kind of error and what that
# error says about itself.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

law 'programs refused, each with its own kind of error', (
    ('"\x[6211"', X::Comp), ('"\o[6211"', X::Comp), ('"\c[6211"', X::Comp), (｢"\123"｣, X::Comp), (｢"\10"｣, X::Comp), ('<>', X::Obsolete), ('<STDIN>', X::Obsolete), (":7\x[308]a", X::Syntax::Malformed), ('my @a = 1; "@a<"', X::Comp),
    ('0b1.1e10', X::Syntax::Malformed), (':2()', X::Numeric::Confused), (':2', X::Syntax::Malformed), ('2.e123', X::Method::NotFound), ('2.foo', X::Method::NotFound), ('2._123', X::Method::NotFound), ('10._0', X::Method::NotFound), (':2<2>', X::Str::Numeric), (':10<3a>', X::Str::Numeric), (':0<0>', X::Syntax::Number::RadixOutOfRange),
    ('_10', X::Undeclared::Symbols), ('2._foo', X::Method::NotFound), ('2._e23', X::Method::NotFound), ('10_', X::Syntax::Confused), ('10_.0', X::Syntax::Confused), ('10_e1', X::Syntax::Confused), ('10e_1', X::Syntax::Confused), ('10_E1', X::Syntax::Confused), ('10E_1', X::Syntax::Confused), ('my %hash = ("foo", "bar"); %hash <foo>; 1', X::Comp),
    (｢caffeine(EVAL('sub caffeine($a){~$a}'))｣, X::Undeclared::Symbols), ('my $c = <a b c>; $c.push: "d"', X::Immutable),
    |('f2("a"=>42)', 'f2(("a")=>42)', 'f2((a=>42))', 'f2(("a"=>42))', 'f2((:a(42)))', 'f2((:a))').map({ ("sub f2 (:\$a!) \{ \$a.WHAT }; $_", Exception) }), ('sub f3 ($a) { $a.WHAT }; my $pair = (a => 42); f3(|$pair)', Exception)).List, -> $src, $type { throws-a({ EVAL $src }, $type) };
law 'two underscores in a number are a group of errors', ('1__0', '12__34', '0__1').List, -> $src { my $e; { EVAL $src; CATCH { default { $e = $_ } } }; $e.^name eq 'X::Comp::Group' };
law 'a number in :N(...) is refused with the number and the base', ((':10(42)', 42, 10), (':12(42.2)', 42.2, 12), (':16(6.02e23)', 6.02e23, 16), (':2(0)', 0, 2)).List, -> $src, $num, $base { my $e = exception-of({ EVAL $src }); $e ~~ X::Numeric::Confused && ('num' => same($e.num, $num), 'base' => equal($e.base, $base)) || throws-a({ EVAL $src }, X::Numeric::Confused) };
# A bad digit, its place counted from the start of the digits, the point being one of them.
law 'a digit the radix lacks is an X::Str::Numeric with its position', (('a11', 0), ('1a1', 1), ('11a', 2), ('a11.111', 0), ('1a1.111', 1), ('11a.111', 2), ('111.a11', 4), ('111.1a1', 5), ('111.11a', 6), ('a11.a11', 0), ('1a1.1a1', 1), ('11a.1a1', 2)).List, -> $digits, $pos {
    my $e = exception-of({ EVAL ":3<$digits>" }); $e ~~ X::Str::Numeric && equal($e.pos, $pos) || throws-a({ EVAL ":3<$digits>" }, X::Str::Numeric) };
my $known = 'my $aref = ["value"]; my $href = {:value}; my $cref = {42}; my @arry = 42; my %hash = :foo; my &code = &exp; ';
law 'sigils before a variable that does not exist: the error names the variable', (
    |(('$', '@', '%') X ('@', '%', '&')).map(-> ($s, $o) { ("\"$o$s" ~ "whoopsies{ %('@' => '[]', '%' => '{}', '&' => '()'){$o} }\"", $s ~ 'whoopsies') }),
    ('"$$aref $$aref[] $$whoopsies[]"', '$whoopsies'), ('"@$aref @$aref[] @$whoopsies[]"', '$whoopsies'), ('"%$href %$href{} %$whoopsies{}"', '$whoopsies'), ('"&$cref &$cref() &$whoopsies()"', '$whoopsies'), ('"$@arry $@arry[] $@whoopsies[]"', '@whoopsies'), ('"$%hash $%hash{} $%whoopsies{}"', '%whoopsies')).List,
    -> $src, $symbol { my $e = exception-of({ EVAL $known ~ $src }); $e ~~ X::Undeclared && same-str($e.symbol, $symbol) || throws-a({ EVAL $known ~ $src }, X::Undeclared) };
law 'and for a sub it is the error for undeclared names', ('"@&whoopsies[]"', '"%&whoopsies{}"', '"&&whoopsies()"', '"$&code $&code() $&whoopsies()"').List, -> $src { throws-a({ EVAL $known ~ $src }, X::Undeclared::Symbols) };

done-laws;
