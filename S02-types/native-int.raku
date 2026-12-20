# Laws behind roast/S02-types/signed-unsigned-native.t, and more of native.t, int-uint.t and declare.t:
# comparing natives of any width and sign, storing, binding and passing them, and typed declarations.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

my @widths = <8 16 32 64>;
my @signed = (|@widths.map({ "int$_" }), 'int').List;
my @plain  = (|@widths.map({ "uint$_" }), 'uint', 'byte').List;
my @ints   = (|@signed, |@plain).List;
my @nums   = <num num32 num64>;
sub bits($t)   { $t eq 'byte' ?? 8 !! +($t.comb(/\d+/)[0] // 64) }
sub signed($t) { $t.starts-with('int') }
sub low($t)    { signed($t) ?? -(2 ** (bits($t) - 1)) !! 0 }
sub high($t)   { 2 ** (bits($t) - signed($t)) - 1 }
sub wrap($t, $v) { my $m = $v mod 2 ** bits($t); signed($t) && $m > high($t) ?? $m - 2 ** bits($t) !! $m }
# One program makes a hash with a routine for each type; T in the text is the type.
sub for-each(@types, $code) { EVAL('my %h; ' ~ @types.map({ '%h<' ~ $_ ~ '> = ' ~ $code.subst(/ << T >> /, $_, :g) ~ ';' }).join("\n") ~ ' %h') }
sub ends($t) { (low($t), low($t) + 1, high($t) - 1, high($t), 0, 1, (signed($t) ?? -1 !! 2 ** (bits($t) - 1))).unique.List }
my @stored = @ints.map(-> $t { |ends($t).map({ ($t, $_) }) }).List;

# Comparing.
# Roast has != between a signed and an unsigned native give False even for -1 and 255, so != is not asked about there.
sub by-hand($a, $b) { my $o = ($a - $b).sign; ($o == 0, $o < 0, $o <= 0, $o > 0, $o >= 0) }
my %self = for-each(@ints, 'sub ($v) { my T $x = $v; ($x == $x, $x != $x, $x < $x, $x <= $x, $x > $x, $x >= $x) }');
law 'a native integer is equal to itself, and neither below nor above', (|@stored, |(@signed X (-1,)).map(*.List)).List, -> $t, $v { alike(%self{$t}($v), (True, False, False, True, False, True)) };
my @both = ((@signed Z @plain), (@plain Z @signed), (@signed Z @signed.rotate), (@plain Z @plain.rotate)).map({ |.map(*.List) }).List;
my %mixed = EVAL('my %h; ' ~ @both.map(-> ($s, $t) { '%h{"' ~ "$s $t" ~ '"} = sub ($a, $b) { my ' ~ $s ~ ' $x = $a; my ' ~ $t ~ ' $y = $b; ($x == $y, $x < $y, $x <= $y, $x > $y, $x >= $y) };' }).join("\n") ~ ' %h');
my @crossed = @both.map(-> ($s, $t) { |(ends($s) X ends($t)).map({ ($s, $t, .[0], .[1]) }) }).List;
law 'signed and unsigned natives of any width compare by their values', @crossed.grep({ .[2 .. 3].all < 2 ** 63 }).List, -> $s, $t, $a, $b { alike(%mixed{"$s $t"}($a, $b), by-hand($a, $b)) };
law 'the largest unsigned and -1, which have the same bits, are not the same number', (|(@signed Z @plain), |(@plain Z @signed)).map(*.List).List, -> $s, $t { my ($a, $b) = ($s, $t).map({ signed($_) ?? -1 !! high($_) }); alike(%mixed{"$s $t"}($a, $b), by-hand($a, $b)) };
law 'an unsigned native from 2**63 up compares by its value too', @crossed.grep({ .[2 .. 3].any >= 2 ** 63 }).List, -> $s, $t, $a, $b { alike(%mixed{"$s $t"}($a, $b), by-hand($a, $b)) };

# Storing.
my %set = for-each(@ints, 'sub ($v) { my T $x = $v; my $made = $x; $x = 0; $x = $v; ($made, $x.Int) }');
law 'a value inside the range is kept, made or assigned',   @stored, -> $t, $v { alike(%set{$t}($v), ($v, $v)) };
law 'a value outside the range of a sized integer wraps around, made or assigned', (@ints.grep(/ 8 | 16 | 32 | byte /) X (-1, -2, 131, 259, 257, 32770, 65540, 24294967280, 4294967299, 2 ** 7, 2 ** 8 - 1, 2 ** 15, 2 ** 16 - 1, 2 ** 31, 2 ** 32 - 1, 2 ** 33, 2 ** 62 + 5)).map(*.List).List, -> $t, $v { alike(%set{$t}($v), (wrap($t, $v), wrap($t, $v))) };
law 'minus one stored in an unsigned native is its largest value', @plain, -> $t { alike(%set{$t}(-1), (high($t), high($t))) && alike(%set{$t}(+^0), (high($t), high($t))) };
law '2**63 in a narrower unsigned native is not negative', <uint8 uint16 uint32>, -> $t { alike(%set{$t}(2 ** 63), (0, 0)) };
law 'a value that needs more than the 64 bits there are cannot be stored', (('int64', 2 ** 63), ('int64', -(2 ** 63) - 1), ('int', 2 ** 63), ('int', -(2 ** 63) - 1), ('uint64', 2 ** 64), ('uint', 2 ** 64), ('int8', 2 ** 70), ('uint16', 10 ** 30)).List, -> $t, $v { throws-a({ %set{$t}($v) }) };
law 'a native integer takes no string, fraction, NaN or type object', @ints, -> $t { so ("'foo'", '42.1', 'NaN', 'Inf', 'Int', 'Nil', '"1"').map({ throws-a({ EVAL "my $t \$var = $_" }) }).all };
law 'a num takes no Num type object, a str no Str type object', (('num', 'Num'), ('num64', 'Num'), ('str', 'Str'), ('int', 'Int')).List, -> $t, $o { throws-a({ EVAL "my $t \$x = $o;" }) };
my %start = for-each((|@ints, |@nums, 'str'), 'sub { my T $x; $x }');
law 'a native variable starts at zero, or empty', (|@ints, |@nums, 'str').List, -> $t { same(%start{$t}(), $t eq 'str' ?? '' !! $t.starts-with('num') ?? 0e0 !! 0) };
my %attribute = for-each((|@ints).List, '(class { has T $.x; has T $.y; has $.z }).new');
law 'a native attribute holds both ends of its range, and starts at zero', @stored.grep(*.[1] < 2 ** 63).List, -> $t, $v { my $o = %attribute{$t}.new(x => $v, z => 'z'); same($o.x, $v) && same($o.y, 0) };
law 'a 64-bit unsigned attribute holds its largest values', (<uint64 uint> X (2 ** 63, 2 ** 64 - 1)).map(*.List).List, -> $t, $v { same(%attribute{$t}.new(x => $v).x, $v) };
law 'an attribute keeps its value in the thousandth object as in the first', (32, 7, 4294967295).List, -> $v { my class Data { has uint32 $.a; has uint32 $.b; has uint32 $.c; has uint32 $.len; has Buf $.salt }; my $wrong = 0;
    for ^1000 { my $d = Data.new(:salt(Buf.new), :len($v)); $wrong++ if $d.len != $v || $d.a != 0 }; equal($wrong, 0) };

# Binding and passing.
my %alias = for-each(@ints, 'sub ($v) { my T $x = $v; my $alias; $alias := $x; $alias++; my $one = $x.Int; $alias = 7; ($one, $x.Int, $alias.Int) }');
law 'a variable bound to a native integer is that integer', @ints, -> $t { alike(%alias{$t}(5), (6, 7, 7)) && alike(%alias{$t}(1), (2, 7, 7)) };
my %nalias = for-each(@nums, 'sub ($v, $w) { my T $x = $v; my $alias; $alias := $x; $alias = $w; ($x + 0e0, $alias + 0e0) }');
law 'a variable bound to a native num is that num', pairs-of(@nums, (-20 .. 20).map(* / 4e0).List, :n(60)), -> $t, $v { alike(%nalias{$t}(1e0, $v), ($v, $v)) };
my %take  = for-each(@ints, '(sub (T $p) { $p })');
my %named = for-each(@ints, '(-> T :$x { $x })');
law 'a native parameter, by place or by name, gets a value that fits as it is', @stored.grep(*.[1] < 2 ** 63).List, -> $t, $v { same(%take{$t}($v), $v) && same(%named{$t}(:x($v)), $v) };
law 'so does an unsigned 64-bit parameter given a value from 2**63 up', @stored.grep(*.[1] >= 2 ** 63).List, -> $t, $v { same(%take{$t}($v), $v) && same(%named{$t}(:x($v)), $v) };
law 'a sized native parameter sees a value that does not fit wrapped', (('int32', 2147483650), ('int16', 32770), ('int8', 257), ('uint8', 256), ('uint16', 65537), ('int8', 128)).List, -> $t, $v { same(%take{$t}($v), wrap($t, $v)) };
law 'a native parameter refuses a value of more than 64 bits', (99999999999999999999, 2 ** 64, -(2 ** 70)).List, -> $v { throws-a({ %take<int>($v) }) && throws-a({ %take<int64>($v) }) && throws-a({ EVAL 'sub (int $x) { $x }(99999999999999999999)' }) };
law 'literals are taken by native parameters',  (1,), -> $ { my sub i8(int8 $i) { $i }; my sub i16(int16 $i) { $i }; my sub i32(int32 $i) { $i }; my sub i64(int64 $i) { $i }; my sub n32(num32 $i) { $i }; my sub n64(num64 $i) { $i };
    ('ints' => so((i8(42), i16(42), i32(42), i64(42)).all === 42), 'nums' => n32(4e2) == 400 && n64(4e2) === 400e0, 'named' => so((1e0, 2.5e0).map(-> $v { (-> num :$x { $x }(:x($v))) === $v && (-> num32 :$x { $x }(:x($v))) == $v && (-> num64 :$x { $x }(:x($v))) === $v }).all)) };
my @kinds = (('int', '42'), ('num', '4e2'), ('str', "'s'")).List;
law 'an int, a num and a str parameter each take only their own kind, native or not', (@kinds X @kinds).map(*.List).List, -> $p, $a { my ($pt, $) = |$p; my ($at, $lit) = |$a; my $fits = $pt eq $at; my $decl = "my sub want($pt \$x) \{ 1 }; ";
    ('native' => (exception-of({ EVAL $decl ~ "my $at \$y = $lit; want(\$y)" }) === Nil) === $fits, 'boxed' => (exception-of({ EVAL $decl ~ "my \$y = $lit; want(\$y)" }) === Nil) === $fits) };
law 'natives passed to a slurpy, pushed to an array or put in a list are their values', (|((42, 'roads'),), |pairs-of((-40 .. 40).list, words-domain(:n(20)), :n(60))).List, -> $k, $w { my sub slurpy(*@a) { @a.join(' ') }; my int $i = $k; my str $s = $w; my num $n = $k / 2e0; my @j; @j.push($i); @j.push($s); my @l = $i, $s, $n; $i = 99; $s = 'gone';
    ('slurpy' => same-str(slurpy($i, $s), '99 gone'), 'push' => alike(@j.List, ($k, $w)), 'list' => alike(@l.List, ($k, $w, $k / 2e0))) };
law 'a method call on a native variable, or on an assignment to one, sees its value', (-40 .. 40).list, -> $k { my int $x = $k; my uint8 $u = $k.abs; my str $s = ~$k; my $g = ($x = $k + 1).gist; same-str($g, ~($k + 1)) && same-str($x.gist, ~($k + 1)) && same($x.succ, $k + 2) && same-str($u.gist, ~$k.abs) && equal($s.chars, $k.Str.chars) };

# Arithmetic with boxed values.
law 'arithmetic on a uint is not itself unsigned', (0, 1, 5, 2 ** 40).List, -> $v { my uint $x; my uint $y = $v; my uint8 $b = $v min 255; ('never set' => $x + 1 == 1 && $x - 1 == -1, 'below zero' => equal($y - $v - 1, -1) && equal($b - 256, ($v min 255) - 256)) };
law 'a native and a boxed value of one kind work together', (|((10, 12), (7, 8)), |pairs-of((-20 .. 20).list, (-20 .. 20).list, :n(80))).List, -> $p, $q { my num $n = $p / 2e0; my Num $N = $q / 2e0; my str $s = ~$p; my Str $S = ~$q; my int $i = $p; my Int $I = $q;
    ('num * Num' => equal($n * $N, $p * $q / 4), 'Num * num' => equal($N * $n, $p * $q / 4), 'str ~ Str' => same-str($s ~ $S, "$p$q"), 'Str ~ str' => same-str($S ~ $s, "$q$p"), 'int * Int' => same($i * $I, $p * $q)) };
law 'adding up an array of num32 with +=',  lists-of((1 .. 40).map(* / 10e0).List, :n(60), :max(6)), -> $l { my num32 @a = $l.list; my num32 $s = 0e0; my num32 $u; for @a { $s += $_; $u += $_ }; near($s + 0e0, $l.sum, :tol(1e-5)) && $u == $s };

# Arrays and the types themselves.
law 'an int array in numeric context is its number of elements', int-lists(:n(60)), -> $l { my int @a = $l.list; my $n = $l.elems; ('+' => equal(+@a, $n), '>' => (@a > 2) === ($n > 2), '<' => (@a < 3) === ($n < 3), '==' => @a == $n) };
law 'a negative index into a native array is out of range', (<int num str uint8> X (1 .. 3)).map(*.List).List, -> $t, $k { throws-a({ EVAL "my $t \@a; my \$i = 0; \@a[\$i - $k]" }, X::OutOfRange) };
law 'the native types are Mu, undefined, and written in parentheses', (|@ints, |@nums, 'str').List, -> $t { my \T = EVAL $t; T.isa(Mu) && !T.defined && same-str(T.gist, "($t)") && same-str(T.^name, $t) };
law 'a native number type does Real and Numeric, str does Stringy', (|@ints, |@nums).List, -> $t { my \T = EVAL $t; T.^does(Real) && T.^does(Numeric) && T ~~ Real && T ~~ Numeric && T !~~ Stringy && str.^does(Stringy) && str ~~ Stringy && str !~~ Numeric };

# Typed declarations.
my @types = <Num Complex Rat FatRat Int Str Bool Regex Set Block List Scalar Array Hash Buf Routine Stash Callable Whatever Mu Failure Exception Range Bag Mix MixHash Signature Capture Blob Instant Duration QuantHash SetHash BagHash Pair
    Map Sub Method Submethod Macro Match Grammar Any Order Proxy Positional Associative HyperWhatever utf8 utf16 utf32 Code Cool Seq Version Date DateTime Junction>;
my @known = @types.grep({ my $name = ''; try { $name = EVAL($_ ~ '.^name') }; $name eq $_ }).List;
my $fresh = EVAL('(' ~ @known.map({ '{ my ' ~ $_ ~ ' $v; my $same = $v =:= ' ~ $_ ~ ' || $v.WHAT =:= ' ~ $_ ~ '; [$same, so(' ~ $_ ~ '.ACCEPTS($v)), $v.DEFINITE] }' }).join(",\n") ~ ')');
law 'a variable declared with a type starts as that type object', @known.keys.List, -> $i { my $got = $fresh[$i](); alike($got.List, (True, True, False)) || Mismatch.new(got => $got, want => [True, True, False], how => @known[$i]) };
law 'the types Roast declares variables of are all there', @types, -> $t { so(@known.grep($t)) };
law 'a typed variable given a value holds the value', (1,), -> $ { my Num $n = 1.1e1; my Complex $c = 1.3 + 0i; my Rat $r = 7 / 4; my sub bar { 'blah' }; my Sub $s = &bar; my Nil $nil; $n ~~ Num:D && $c ~~ Complex:D && $r ~~ Rat:D && $s ~~ Sub:D && $s() eq 'blah' && $nil === Nil };
law 'a sub is called through a & variable bound to it, or a scalar that holds it', (-5 .. 5).list, -> $k { my sub baz { $k }; my sub bar { baz }; my &foo := &bar; my $foo = &bar; my &copy = &bar;
    ('&foo()' => same(&foo(), $k), 'foo()' => same(foo(), $k), '$foo()' => same($foo(), $k), '$($foo())' => same($($foo()), $k), '&$foo()' => same(&$foo(), $k), '&bar()' => same(&bar(), $k), '&copy()' => same(&copy(), $k)) };

done-laws;
