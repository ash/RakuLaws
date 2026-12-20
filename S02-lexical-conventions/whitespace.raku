# Laws behind roast/S02-lexical-conventions/unicode-whitespace.t, unspace.t and minimal-whitespace.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

# The same Str. (`same` of Test::Laws compares with !=, which is for numbers.)
sub str-is($got, $want) { $got.WHAT === Str ?? same-str($got, $want) !! Mismatch.new(:$got, :$want, :how('a Str')) }

# Arithmetic expressions as lists of tokens.
sub expr(Int $depth) {
    return (~rnd(50),) if $depth == 0 || rnd(4) == 0;
    given rnd(4) {
        when 0  { ('(', |expr($depth - 1), ')') }
        when 1  { (|expr($depth - 1), one-of(<max gcd lcm>), |expr($depth - 1)) }
        default { (|expr($depth - 1), one-of(<+ - *>), |expr($depth - 1)) }
    }
}
my @exprs = (^120).map({ expr(1 + rnd(3)).List.item }).grep(*.elems > 1).list;
sub plain($e) { EVAL $e.join(' ') }

# Every character with the White_Space property.
my @spaces = 0x09, 0x0A, 0x0B, 0x0C, 0x0D, 0x20, 0x85, 0xA0, 0x1680, 0x2000, 0x2001, 0x2002, 0x2003, 0x2004, 0x2005, 0x2006, 0x2007, 0x2008, 0x2009, 0x200A,
             0x2028, 0x2029, 0x202F, 0x205F, 0x3000;
my @horizontal = @spaces.grep({ $_ != any(0x0A, 0x0B, 0x0C, 0x0D, 0x85, 0x2028, 0x2029) }).list;
my @expr-gaps  = @exprs.map(-> $e { ($e, $e.map({ (^(1 + rnd(4))).map({ chr one-of(@spaces) }).join }).eager.List) }).List;      # some white space for after each token
my @expr-space = pairs-of(@exprs, @spaces, :n(250));

# ---- white space between tokens ----
law 'any Unicode white space separates tokens as a space does', @expr-space, -> $e, $sp { equal(EVAL($e.join(chr $sp)), plain($e)) };
law 'any amount and mixture of white space is one separator',   @expr-gaps, -> $e, $gaps { equal(EVAL($e.kv.map(-> $i, $t { $t ~ $gaps[$i] }).join), plain($e)) };
law 'white space before and after the program',                 @expr-space, -> $e, $sp { equal(EVAL(chr($sp) x 2 ~ $e.join(' ') ~ chr($sp) x 2), plain($e)) };
law 'a declaration, a call and a block separated by any white space', @spaces, -> $sp { my $s = chr $sp;
    str-is(EVAL("my{$s}\@x{$s}={$s}<a b c>;{$s}sub{$s}y{$s}(\@z){$s}\{{$s}\@z[1]{$s}\};{$s}y(\@x)"), 'b') };
law 'every such character matches \s and is trimmed',           @spaces, -> $sp { ?(chr($sp) ~~ /^ \s $/) && ("x" ~ chr($sp)).trim eq 'x' };
law 'white space inside a string is kept as it is',             @spaces, -> $sp { my $s = chr $sp;
    equal(EVAL("'a{$s}b'").chars, 3) && equal(EVAL("'a{$s}b'").ords[1], $s.ord) };

# ---- unspace ----
my @ints = (0 .. 60).list;
my @int-space = pairs-of(@ints, @spaces, :n(200));
law 'x\ .method is x.method, for any white space after the backslash', @int-space, -> $n, $sp { my $s = chr $sp;
    ('one' => equal(EVAL("{$n}\\{$s}.succ"), $n + 1), 'several' => equal(EVAL("{$n}\\{$s}{$s} {$s}.succ"), $n + 1), 'string' => equal(EVAL("'abc'\\{$s}.chars"), 3)) };
law 'unspace of no width: x\.method',                 @ints, -> $n { equal(EVAL("{$n}\\.succ"), $n + 1) && equal(EVAL("'abc'\\.chars"), 3) };
law 'unspace after the dot: x.\ method',              @int-space, -> $n, $sp { my $s = chr $sp;
    equal(EVAL("{$n}.\\{$s}succ"), $n + 1) && equal(EVAL("{$n}\\{$s}.\\{$s}succ"), $n + 1) };
law 'unspace may hold comments',                      @ints, -> $n {
    ('embedded' => equal(EVAL("{$n}\\#`( comment ).succ"), $n + 1), 'line' => equal(EVAL("{$n}\\ # comment\n .succ"), $n + 1),
     'both' => equal(EVAL("{$n}\\ #`[a] \n # b\n #`(c) .succ"), $n + 1), 'pod' => equal(EVAL("{$n}\\\n=begin comment\nx\n=end comment\n.succ"), $n + 1)) };
law 'unspace before a subscript, an argument list and a postfix', @ints, -> $n {
    my @a = $n, $n + 1; my %h = a => $n; my $i = $n; sub f($x) { $x + 1 }
    ('[]' => equal(EVAL('@a\\ [1]'), $n + 1), '{}' => equal(EVAL('%h\\ {"a"}'), $n), '<>' => equal(EVAL('%h\\ <a>'), $n), '()' => equal(EVAL('f\\ ($n)'), $n + 1),
     '++' => equal(EVAL('$i\\ ++'), $n) && equal($i, $n + 1), 'i' => EVAL("{$n}\\ i") == Complex.new(0, $n), 'pair' => (EVAL(':foo\\ ($n)') eqv (foo => $n))) };
law 'unspace between arguments and around commas',    pairs-of(@ints, @ints, :n(100)), -> $a, $b {
    equal(EVAL("\&infix:<+>(\\ $a, $b)"), $a + $b) && equal(EVAL("\&infix:<+>($a\\ , $b)"), $a + $b) && equal(EVAL("\&infix:<+>($a,\\ $b\\ )"), $a + $b) };
law 'a chain of calls each with unspace',             @ints, -> $n { equal(EVAL("{$n}\\ .succ\\ .succ\\\n.pred\\\t.Str\\ .chars"), ($n + 1).Str.chars) };
law 'a backslash inside a name does not join it',     @ints, -> $n { my $foo = $n; !(try EVAL('$fo\\ o')).defined && !(try EVAL("{$n}\\ {$n}")).defined };

# ---- where white space is not allowed, and where it is ----
law 'white space before a subscript or a postfix is an error', @ints, -> $n { my @a = $n, 1; my %h = a => $n; my $i = $n;
    ('[]' => !(try EVAL('@a [0]')).defined, '<>' => !(try EVAL('%h <a>; 1')).defined, '{}' => !(try EVAL('%h {"a"}')).defined,
     '++' => !(try EVAL('$i ++; 1')).defined, 'i' => !(try EVAL("$n i")).defined, 'unchanged' => equal($i, $n)) };
law 'white space is allowed around the method dot',   @ints, -> $n { my $o = $n;
    ('before' => equal(EVAL('$o .succ'), $n + 1), 'after' => equal(EVAL('$o. succ'), $n + 1), 'type' => EVAL('Int .new') === 0, 'line' => equal(EVAL("\$o\n  .succ\n  .succ"), $n + 2)) };
law 'a reduction needs a space before its operand',   [1], -> $ { EVAL('my @l = 1, 2, 3; [+] @l') == 6 && !(try EVAL('my @l = 1, 2, 3; [+]@l')).defined };
law 'a decimal point must be followed by a digit',    @ints, -> $n { !(try EVAL("$n.,")).defined && !(try EVAL("$n.=")).defined && !(try EVAL("$n.:x")).defined };
law 'infix operators need no space but allow any',    pairs-of(@ints, @ints, :n(100)), -> $a, $b {
    equal(EVAL("$a+$b"), $a + $b) && equal(EVAL("$a   *\n\t$b"), $a * $b) && equal(EVAL("$a-$b"), $a - $b) && equal(EVAL("($a)max($b)"), $a max $b) };
law 'a postfix binds without space, an infix with: $n++ + $m and $n + ++$m', pairs-of(@ints, @ints, :n(100)), -> $a, $b { my ($n, $m) = $a, $b;
    ('n++ + m' => equal(EVAL('$n++ + $m'), $a + $b) && equal($n, $a + 1), 'n + ++m' => equal(EVAL('$n + ++$m'), $a + 1 + $b + 1) && equal($m, $b + 1),
     'n++$m' => !(try EVAL('$n++$m')).defined, 'n+\\ +m' => equal(EVAL('$n+\\ +$m'), $a + 1 + $b + 1)) };

done-laws;
