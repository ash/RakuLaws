# Laws behind roast/S03-operators on the syntax of operators: what binds tighter, what is refused and how, names without a sigil. Programs beside what they give; the rules are in the other files.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

# A table of lines 'program ⇒ what it gives', both in Raku. All the programs of a table are compiled together, or each by itself where that fails.
sub cases(Str $text) {
    my @lines = $text.lines.grep(*.contains(' ⇒ ')).map(*.split(' ⇒ ', 2).map(*.trim).List).List;
    my @code = @lines.map(-> ($p, $w) { "(-> \{ $p \}, -> \{ $w \})" });
    my @run = (try EVAL 'no worries; (' ~ @code.join(",\n") ~ ',)') // @code.map({ (try EVAL 'no worries; ' ~ $_) // (-> { die 'does not compile' }, -> { Nil }) });
    (^@lines).map(-> $i { (@lines[$i][0], @run[$i][0], @run[$i][1]).item }).List
}
# The same type and value, all the way down.
sub holds($case) { my Mu $got := $case[1](); my Mu $want := $case[2](); $got := $got.List if $got ~~ Seq; $want := $want.List if $want ~~ Seq; alike($got, $want) }

# A name without a sigil holds the value itself.
my @names =
    (Q[my \foo .= new], Q[foo.^name], 'Mu'),
    (Q[my \foo .= new: :42foo], Q[foo.^name], 'Mu'),
    (Q[my \foo .= new :42foo], Q[foo.^name], 'Mu'),
    (Q[quietly my \foo .= Numeric], Q[foo.raku], '0'),
    (Q[my Int \foo .= new], Q[foo.raku], '0'),
    (Q[my Int \foo .= new: 42], Q[foo.raku], '42'),
    (Q[my class Foo { has $.foo; has $.bar }; my Foo \foo .= new: :42foo, :70bar], Q[(foo.^name, foo.foo, foo.bar).join(q[ ])], 'Foo 42 70'),
    (Q[my class Foo { has $.foo; has $.bar }; my Foo \foo .= new :42foo :70bar], Q[(foo.^name, foo.foo, foo.bar).join(q[ ])], 'Foo 42 70');
law 'a name without a sigil can be made with .=, and not assigned to', @names, -> $make, $ask, $want {
    ('made' => same((EVAL "$make; $ask"), $want), 'kept' => throws-a({ EVAL "$make; foo = 42" }, X::Assignment::RO)) };

law 'which operator takes its operands first', cases(q:to/END/), &holds;
    my @a = 1,2,3; my $r = ++@a[2]; ($r, ++@a.[2], @a) ⇒ (4, 5, [1, 2, 5])
    my $i = 2; my $r = ++$i ** 2; my $s = --$i ** 2; ($r, $s, $i) ⇒ (9, 4, 2)
    -2**2 ⇒ -4
    ~2**4 ⇒ '16'
    !0 * 2 ⇒ 2
    !(0 * 2) ⇒ True
    ?2*2 ⇒ 2
    -2**2 . abs ⇒ 4
    -2**2 . abs + 1 ⇒ 5
    -2**2 . abs.Str.ord ⇒ 52
    -1 * -1 . abs ⇒ -1
    4 + 3 * 2 ⇒ 10
    2 - 2 div 2 ⇒ 1
    2 - 2 / 2 ⇒ 1.0
    1/7 / 1/7 ⇒ Rat.new(1, 49)
    1 ~ 2 * 3 ⇒ '16'
    ?((1 ~ 2 & 12) == 12) ⇒ True
    ?((2 + 2 | 4 - 1) == 4) ⇒ True
    2 x 2 + 3 ⇒ "22222"
    (2 x 2) + 3 ⇒ 25
    2 x 2 ~ 3 ⇒ "223"
    ?((2 ~ 2 | 4 ~ 1) == 41) ⇒ True
    ?((1 & 2 | 3) ==3) ⇒ True
    ?(!(1 & 2 | 3) < 2) ⇒ True
    ?((1 & 2 ^ 3) < 3) ⇒ True
    ?(!(1 & 2 ^ 4) != 3) ⇒ True
    my Mu $b = ((abs -1) ^ -1); ?($b == 1) ⇒ True
    0 < 2 <=> 1 < 2 ⇒ True
    (1 == 3 <=> 2) ⇒ True
    (0 != 1 && "foo") ⇒ "foo"
    (0 || 1 == (2-1) == (0+1) || "foo") ⇒ True
    (1 && 0 ?? 2 !! 3) ⇒ 3
    my $a = 0 ?? "yes" !! "no"; $a ⇒ "no"
    my $c = 1, 2, 3; $c ⇒ 1
    my $a = (1, 3) X (2, 4); $a ⇒ $(1, 3)
    my $x; my $r = (so $x = 42); ($r, $x) ⇒ (True, 42)
    ((not 1,42)[1]) ⇒ 42
    my @d; my $r = ?(@d = 1,3 Z 2,4); ($r, @d.map(|*).List) ⇒ (True, (1, 2, 3, 4))
    my @b; @b = ((1, 3) Z (2, 4)); @b.map(|*).List ⇒ (1, 2, 3, 4)
    my $c = any flat 1, 2 Z 3, 4; ?($c == 3) ⇒ True
    my @c = 1, 2, 3; @c ⇒ [1, 2, 3]
    my @seen; my sub isfive (*@args) { @seen.push: @args[0], +@args; 1 }; isfive(5) and isfive(5); isfive 5  and isfive 5; @seen ⇒ [5, 1, 5, 1, 5, 1, 5, 1]
    -2² ⇒ -4
    ~2⁴ ⇒ '16'
    -2² . abs ⇒ 4
    -2² . abs + 1 ⇒ 5
    -2² . abs.Str.ord ⇒ 52
    (uc "a" eq "A") ⇒ 'FALSE'
    (1 => 2 => 3).key ⇒ 1
    (1 => 2 => 3).value ⇒ (2 => 3)
    my $r; my sub foo($x) { $r = $x }; foo 3 != 3; my $one = $r; $r = True; foo 3 !=3; ($one, $r) ⇒ (False, False)
    my $s = set(); my $e = 5; $s = $s (|) $e; ($s.^name, $s.keys.List) ⇒ ('Set', (5,))
    not(0) + 1 ⇒ 2
    do { try { EVAL 'say and die 73266' }; (~$!).contains('73266') } ⇒ False
    my multi infix:<§>($,$) is tighter(&[+]) { 0 }; (1 + 2 § 3) ⇒ 1
    END

law 'programs about names, junctions, variables without a name and what is thrown away', cases(q:to/END/), &holds;
    (S/a/A/ andthen S/b/B/ given "ab") ⇒ 'AB'
    my $r = infix:<andthen>( %(:42a, :72b) ); $r eqv (:42a.Pair | :72b.Pair) ?? 'a pair' !! $r ⇒ 'a pair'
    my $r = infix:<orelse>( %(:42a, :72b) ); $r eqv (:42a.Pair | :72b.Pair) ?? 'a pair' !! $r ⇒ 'a pair'
    my sub postfix:<!>($n) { return 1 if $n < 2; return $n * ($n-1)! }; my $foo = EVAL q[ 1 ?? 'yay' !! 'nay' ]; ($foo, 5!) ⇒ ("yay", 120)
    my $a = sub { 1 }; my $b; my sub c($code) { if $code and $code() { return 1 }; return 2 }; (c($a), c($b)) ⇒ (1, 2)
    my multi infix:«≃» { $^l lt $^r }; my multi infix:«!≃» { not($^l ≃ $^r) }; "foo" !≃ "bar" ⇒ True
    my $o = (my class Foo { method Str { 'original' } }).new; my $was = $o.Str; $o does 'modded'; ($was, $o.Str) ⇒ ('original', 'modded')
    my $o = (my class Foo { method Str { 'original' } }).new; my $mod = (my class Bars {}).new; $o does $mod; $o.Bars === $mod ⇒ True
    ((~&infix:<+>).contains('infix'), (~&infix:<+>).contains('+')) ⇒ (True, True)
    &infix:<+> === &[+] ⇒ True
    my $x = 2; ("$x =~ b", "$x !~ b", "$x << b", "$x >> b", "$x . b") ⇒ ('2 =~ b', '2 !~ b', '2 << b', '2 >> b', '2 . b')
    my enum A <e1 e2>; my multi infix:<< - >>(e1, e2) { return "AWW" }; e1 - e2 ⇒ "AWW"
    my $a; $a.WHAT.gist ⇒ '(Any)'
    my &z1 = infix:<o>; my $z1 := z1 Failure.new; my $is = $z1.handled; $z1.so; $is ⇒ False
    my &z2 = infix:<∘>; my $z2 := z2 Failure.new; my $is = $z2.handled; $z2.so; $is ⇒ False
    (($).WHAT.gist, (@).WHAT.gist, (%).WHAT.gist) ⇒ ('(Any)', '(Array)', '(Hash)')
    (@).push(42,43) ⇒ [42, 43]
    $_ = "1"; (?(1 ff 1), ?(1 fff 1)) ⇒ (True, True)
    my $is-sunk = 0; my class A { method sink() { $is-sunk++ } }; my @a = A.new xx 10; ($is-sunk, +@a) ⇒ (0, 10)
    my @result = gather { for ^2 { my @b = 1 xx 4; my $ = take (@b.shift xx 2) xx 2; Nil } }; @result.map(*.map(*.List).List).List ⇒ (((1, 1), (1, 1)), ((1, 1), (1, 1)))
    ({ *.raku for ^2 }).WHAT ⇒ Block
    END

# Programs that are refused: the type of the exception, and what it says in its attributes.
my @no-program =
    ('my Mu $a = (1 | 2 ^ 3)', 'X::Syntax::NonListAssociative'), ('my Mu $a = (1 ^ 2 | 3)', 'X::Syntax::NonListAssociative'), ('1 .. 2 .. 3', 'X::Syntax::NonAssociative'), ('1 <=> 2 leg 3', 'X::Syntax::NonAssociative'),
    ('4 X+> 1...2', 'X::Syntax::NonListAssociative'), (Q['08:12:23'.split(':') Z* 60 X** reverse ^3], 'X::Syntax::NonListAssociative'), ('1, 2 Z 3, 4 X 5, 6', 'X::Syntax::NonListAssociative'), ('my $lizmat = 42; ++$lizmat++', 'X::Syntax::NonAssociative'),
    ('my $a = 0; $a ?? $a = 42 !! $a = 43', 'X::Syntax::ConditionalOperator::PrecedenceTooLoose'), ('my $a = 0; $a ?? $a += 42 !! $a = 43', 'X::Syntax::ConditionalOperator::PrecedenceTooLoose'), ('int 4.5', 'X::Syntax::Confused'),
    ('1 ?? 2,3 !! 4,5', 'X::Syntax::ConditionalOperator::PrecedenceTooLoose'), (Q[71704 !! 'bust'], 'X::Syntax::Confused'), ('1 ?? 3 :: 2', 'X::Syntax::ConditionalOperator::SecondPartInvalid', 'second-part', '::'),
    ('1 ?? 3 :foo :: 2', 'X::Syntax::ConditionalOperator::PrecedenceTooLoose', 'operator', ':foo'), ('my @x = ^10; my @y = 2..3; my @z = @y ?? @x[@y] :v !! @x', 'X::Syntax::ConditionalOperator::PrecedenceTooLoose', 'operator', ':v'),
    ('1 ?? (3 :foo) !! 2', 'X::Syntax::Adverb'), ('1 ?? 3 : 2', 'X::Syntax::ConditionalOperator::SecondPartInvalid', 'second-part', ':'), ('1 ?? b\n !! 2', 'X::Syntax::Confused'), ('1 ?? 2', 'X::Syntax::Confused'),
    ('sub rt123115 { 2 }; 1 ?? rt123115 !! 3', 'X::Syntax::ConditionalOperator::SecondPartGobbled'),
    ('.say for (1 , 2, 3)«~» "!"', 'X::Syntax::Confused'), ('1%^^1', 'X::Syntax::DuplicatedPrefix', 'prefixes', '^^'), ('555 ~~!~~ 666', 'X::Syntax::DuplicatedPrefix', 'prefixes', '~~'),
    ('my $scalar = "abcd"; ${$scalar}', 'X::Obsolete'), (Q[my $scalar = "abcd"; "${$scalar}"], 'X::Obsolete'), ('my $array = [1, 2, 3]; @{$array}', 'X::Obsolete'), (Q[my $array = [1, 2, 3]; "@{$array}"], 'X::Obsolete'), ('my $hash = {a => 1}; %{$hash}', 'Exception'),
    ('1< 2', 'Exception'), ('1<2', 'Exception'), ('my $str = "foo"; $str =~ m/bar/', 'Exception'), ('my $str = "foo"; $str !~ m/bar/', 'Exception'),
    (Q['a' x -NaN], 'X::Numeric::CannotConvert'), (Q['a' x NaN], 'X::Numeric::CannotConvert'), (Q['a' x -Inf], 'X::Numeric::CannotConvert'), (Q['a' xx -NaN], 'X::Numeric::CannotConvert'), (Q['a' xx NaN], 'X::Numeric::CannotConvert'), (Q['a' xx -Inf], 'X::Numeric::CannotConvert'),
    ('infix:<xx>()', 'Exception'), (Q['a' x 'b'], 'X::Str::Numeric'), (Q[rand xx '123aaa'], 'X::Str::Numeric'), (Q[42 xx '123aaa'], 'X::Str::Numeric'), (Q[(+'2 foo').self], 'X::Str::Numeric'), (Q[(+'foo 2').self], 'X::Str::Numeric'),
    ('my \seq = 1,2,4...16; sink (list seq)».abs, (list seq)».abs', 'Exception'), ('my \seq = (list 1..5).grep(* > 0); sink (list seq)».abs, (list seq)».abs', 'Exception');
law 'what does not parse, or has no answer, is refused with an exception of its own', @no-program, -> $code, $type, $attr = '', $want = '' { my $e = exception-of({ no worries; my Mu $r := EVAL $code; $r.sink; $r });
    ('type' => $e.defined && ($e ~~ ::($type) || same-str($e.^name, $type)), |('attribute' => same-str(~$e."$attr"(), $want) if $attr)) };

law '< may follow a space without one after it', (('1 <2', True), ('1 < 2', True)).List, -> $code, $want { same((EVAL $code), $want) };

# What is said at run time and at compile time.
sub heard(Str $code) { my @w; { CONTROL { when CX::Warn { @w.push: .message; .resume } }; EVAL $code }; @w.join("\n") }
law 'a repetition count that has no value is warned of', [1], -> $ { my $said = heard(Q[my $r = 'x' x Int]); same(?($said.contains('uninitialized') && $said.contains('numeric')), True) };

# The superscript exponent binds as ** does, after ++ and to the right.
law '++ takes its variable before a superscript exponent does', [1], -> $ { my $i = 2; same((EVAL '++$i²'), 9) && same($i, 3) && same((EVAL '--$i²'), 4) && same($i, 2) };

law 'a superscript exponent goes before ** on its right', [1], -> $ { same((EVAL '2²**3'), 256) };

done-laws;
