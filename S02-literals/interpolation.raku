# Laws behind roast/S02-literals/string-interpolation.t, array-interpolation.t, hash-interpolation.t,
# misc-interpolation.t, fmt-interpolation.t, sub-calls.t and subscript.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

# The same Str. (`same` of Test::Laws compares with !=, which is for numbers.)
sub str-is($got, $want) { $got.WHAT === Str ?? same-str($got, $want) !! Mismatch.new(:$got, :$want, :how('a Str')) }

my @values = flat strings(:n(60)), ints(:n(30)), rats(:n(30)), tame-nums(:n(20)), True, False;
my @arrays = flat int-lists(:n(60)), lists-of(words-domain(:n(30)), :n(60), :max(5));
my @full   = @arrays.grep(*.elems).list;
sub twice($v) { "$v$v" }
sub bracket($a, $b) { "[$a][$b]" }

# ---- scalars ----
law 'interpolation is concatenation of the stringified value', @values, -> $x { str-is("a $x b", 'a ' ~ $x.Str ~ ' b') };
law 'a string that is only a variable is the value as a Str',   @values, -> $x { str-is("$x", ~$x) };
law 'two variables side by side',                               pairs-of(@values, @values, :n(150)), -> $x, $y { str-is("$x$y", $x ~ $y) };
law '{ } interpolates the value of any expression',             @values, -> $x {
    ('var' => str-is("{$x}", ~$x), 'concat' => str-is("a{$x ~ 'q'}b", 'a' ~ $x ~ 'qb'), 'chars' => str-is("{$x.Str.chars}", ~$x.Str.chars)) };
law '$( ) interpolates the value of any expression',            @values, -> $x { str-is("a$($x)b", 'a' ~ $x ~ 'b') && str-is("$($x ~ $x)", $x ~ $x) };
law 'a method call interpolates only with its parentheses',     @values, -> $x {
    ('()' => str-is("$x.Str()", ~$x), 'args' => str-is("$x.Str.substr(0, 1)", $x.Str.substr(0, 1)), 'chain' => str-is("$x.Str.chars()", ~$x.Str.chars),
     'none' => str-is("$x.Str", $x ~ '.Str'), 'dot' => str-is("$x.", $x ~ '.'), 'bang' => str-is("$x!", $x ~ '!')) };
law 'what follows a variable and is not part of its name is text', @values, -> $x {
    (':' => str-is("$x: y", $x ~ ': y'), ',' => str-is("$x, y", $x ~ ', y'), '-' => str-is("$x-", $x ~ '-'), ')' => str-is("($x)", '(' ~ $x ~ ')'),
     '=' => str-is("x=$x;", 'x=' ~ $x ~ ';'), 'space' => str-is("$x y", $x ~ ' y'), 'quote' => str-is("'$x'", "'" ~ $x ~ "'")) };
law 'an escaped sigil or brace is that character',             @values, -> $x {
    ('$' => str-is("\$x", '$x'), '{' => str-is("\{$x\}", '{' ~ $x ~ '}'), '@' => str-is("\@values[]", '@values[]'), '&' => str-is("\&twice($x)", '&twice(' ~ $x ~ ')')) };
law 'single quotes do not interpolate',                        [1], -> $ { str-is('$x @arrays[] %h{} &twice(1) {1}', '$' ~ 'x @' ~ 'arrays[] %' ~ 'h{} &' ~ 'twice(1) {' ~ '1}') };
law 'a sub call interpolates with & and parentheses',          @values, -> $x {
    ('one' => str-is("a&twice($x)b", 'a' ~ twice($x) ~ 'b'), 'two' => str-is("&bracket($x, 'q'))", bracket($x, 'q') ~ ')'), 'bare &' => str-is("&twice", '&' ~ 'twice'),
     'space' => str-is("&twice ($x)", '&' ~ 'twice (' ~ $x ~ ')')) };
law 'a closure has its own scope; the string sees the outer variable', @values, -> $x { str-is("$x {my $x = 2} $x", "$x 2 $x") };
law 'an interpolated value is not interpolated again',         ('$x', '@a[]', '{1}', '&twice(1)', '\\n', '"', "'"), -> $x { str-is("<$x>", '<' ~ $x ~ '>') };

# ---- arrays ----
law '@a[] is the elements joined by a space',  @arrays, -> @a { str-is("@a[]", @a.join(' ')) && str-is("<@a[]>", '<' ~ @a.Str ~ '>') };
law '@a without brackets is text',             @arrays, -> @a { str-is("@a and @a.", '@' ~ 'a and @' ~ 'a.') };
law 'an element, a slice and a method call interpolate', @full, -> @a { my $i = @a.end;
    ('[0]' => str-is("@a[0]", ~@a[0]), '[$i]' => str-is("@a[$i]", ~@a[$i]), '[*-1]' => str-is("@a[*-1]", ~@a[*-1]), 'slice' => str-is("@a[0, $i]", ~@a[0, $i]),
     'elems' => str-is("@a.elems()", ~@a.elems), 'join' => str-is("@a.join('-')", @a.join('-')), 'range' => str-is("@a[^1]", ~@a[^1]),
     'after' => str-is("@a[0]x", @a[0] ~ 'x'), 'expr' => str-is("@a[$i - $i]", ~@a[0])) };
law 'a scalar holding an array interpolates with a subscript', @full, -> @a { my $r = @a;
    ('[]' => str-is("$r[]", @a.join(' ')), '[0]' => str-is("$r[0]", ~@a[0]), 'whole' => str-is("$r", @a.join(' ')), '@$r' => str-is("@$r[]", @a.join(' '))) };
law 'an interpolated array is one string',     @arrays, -> @a { ("@a[]",).elems == 1 && "@a[]".WHAT === Str };
law 'nested arrays interpolate by subscript chains', @full, -> @a { my @n = [@a, [@a]];
    str-is("@n[0][0]", ~@a[0]) && str-is("@n[1][0][0]", ~@a[0]) && str-is("@n[0]", @a.join(' ')) };

# ---- hashes ----
my @keyed = pairs-of(words-domain(:n(50)), @values, :n(150));
law '%h<k> and %h{$k} interpolate the value', @keyed, -> $k, $v { my %h = $k => $v, zzzz => 1;
    ('{$k}' => str-is("%h{$k}", ~$v), '{"k"}' => str-is("%h{'zzzz'}", '1'), '<k>' => str-is("%h<zzzz>", '1'), 'after' => str-is("%h{$k}!", $v ~ '!')) };
law '%h without a subscript is text; %h{} is the whole hash', @keyed, -> $k, $v { my %h = $k => $v;
    ('bare' => str-is("%h", '%' ~ 'h'), '{}' => str-is("%h{}", %h.Str), 'one pair' => str-is("%h{}", "$k\t$v"), 'percent' => str-is("100% sure", '100' ~ '% sure')) };
law 'methods on a hash interpolate with parentheses', @keyed, -> $k, $v { my %h = $k => $v;
    ('keys' => str-is("%h.keys()", $k), 'elems' => str-is("%h.elems()", '1'), 'none' => str-is("%h.keys", '%' ~ 'h.keys')) };
law 'a scalar holding a hash interpolates with a subscript', @keyed, -> $k, $v { my $r = { $k => $v, zzzz => 1 };
    str-is("$r<zzzz>", '1') && str-is("$r{$k}", ~$v) };
law 'an object attribute interpolates through its accessor', @values, -> $x { my $p = (key => $x);
    str-is("$p.key() is $p.value()", 'key is ' ~ $x) };

# ---- .fmt and sprintf in a string ----
law '$x.fmt(...) in a string is the formatted value', ints(:n(60)), -> $n {
    ('%d' => str-is("<$n.fmt('%d')>", '<' ~ $n ~ '>'), '%5s' => str-is("$n.fmt('%5s')|", sprintf('%5s', $n) ~ '|'), '%x' => str-is("{$n.abs.fmt('%x')}", $n.abs.base(16).lc)) };
law '@a.fmt(format, separator) in a string',  @arrays, -> @a { str-is("@a.fmt('<%s>', ',')", @a.map({ "<$_>" }).join(',')) };

# ---- calling subs: the forms agree (sub-calls.t) ----
sub nxt($n) { $n + 1 }
sub one($a = 'none', :$bar) { $bar ?? "$a+bar" !! "$a" }
law 'f(x), f x, &f(x) and &f.(x) are the same call', @values.grep(Str).grep({ !.contains("'") && !.contains("\\") }).list, -> $x {
    my $want = one($x);
    ('f x' => str-is(EVAL("one '$x'"), $want), 'f(x)' => str-is(EVAL("one('$x')"), $want), '&f(x)' => str-is(EVAL("&one('$x')"), $want),
     '&f.(x)' => str-is(EVAL("&one.('$x')"), $want), '&f\\ .(x)' => str-is(EVAL("&one\\ .('$x')"), $want),
     ':bar' => str-is(EVAL("one '$x', :bar"), "$x+bar"), '(:bar)' => str-is(EVAL("one('$x', :bar)"), "$x+bar"), '():bar' => str-is(EVAL("one('$x'):bar"), "$x+bar")) };
law 'f (a) * b takes the product as the argument; f(a) * b does not', pairs-of((1 .. 20).list, (2 .. 20).list, :n(100)), -> $a, $b {
    ('space' => same(EVAL("nxt ($a + 1) * $b"), ($a + 1) * $b + 1), 'none' => same(EVAL("nxt($a + 1) * $b"), ($a + 2) * $b)) };
law 'obj.method: args is the call with those args',  pairs-of(strings(:n(40)), (0 .. 5).list, :n(100)), -> $s, $k { my $n = $k min $s.chars;
    str-is(($s.substr: $n), $s.substr($n)) && str-is(($s.substr: 0, $n), $s.substr(0, $n)) };

table 'interpolations', (｢"$x[]"｣, ｢"$x<a>"｣, ｢"@a"｣, ｢"@a[]"｣, ｢"@a[1]"｣, ｢"@a[5]"｣, ｢"@a.elems"｣, ｢"@a.elems()"｣, ｢"%h"｣, ｢"%h{}"｣, ｢"%h<a>"｣, ｢"%h<a b>"｣, ｢"%h<zz>"｣, ｢"%h{'a'}"｣,
    ｢"$x.uc.lc"｣, ｢"$x.uc().lc"｣, ｢"$x.uc.lc()"｣, ｢"$x.'uc'()"｣, ｢"$x.&f()"｣, ｢"$x.^name()"｣, ｢"$x.?uc()"｣, ｢"$x>>.uc()"｣, ｢"$x:foo"｣, ｢"$x::y"｣, ｢"{$x}{$x}"｣, ｢"{ }"｣, ｢"{ 1; 2 }"｣,
    ｢"@a[0]:exists"｣, ｢"@a[*]"｣, ｢"@a[1..*]"｣, ｢"$x@a[]"｣, ｢"me@a.b"｣, ｢"me@a.b()"｣, ｢"$($x, $x)"｣, ｢"@($x, $x)"｣, ｢"%(a => 1)"｣, ｢"&f"｣, ｢"&f()"｣, ｢"&f.()"｣, ｢"$x.chars"｣, ｢"$x .uc()"｣,
    ｢"@a[0] [1]"｣, ｢"@a[0][1]"｣, ｢"$n.5"｣, ｢"$n.fmt('%03d')"｣, ｢"$n%"｣, ｢"$n$n"｣, ｢"${n}"｣, ｢"\x41$n"｣, ｢"$x\.uc()"｣),
    -> $s { my $x = 'Xy'; my $n = 7; my @a = 1, 2, 3; my %h = a => 'A', b => 'B'; sub f($v = 'F') { "f$v" }; EVAL $s };

done-laws;
