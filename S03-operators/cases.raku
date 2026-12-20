# Laws behind roast/S03-operators that state no rule: programs each with a result or a refusal of its own. The rules on numbers, strings, comparisons, buffers and assignment are in the other files.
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

law 'programs with a result of their own', cases(q:to/END/), &holds;
    my role orig-string[$o] { method Str() { $o.Str } }; my $a = 7 but orig-string['7']; ($a - 3).Str ⇒ '4'
    sub rotr(uint32 $n, uint32 $b) { $n +> $b +| $n +< (32 - $b) }; my $first = rotr(1652322944, 18); my $last; for ^2000 { $last = rotr(1652322944, 18) }; ($first, $last) ⇒ (27071659120799, 27071659120799)
    my $a = (0,2).hyper; my $b = (0,2).hyper; ($a eqv $b).WHAT ⇒ Bool
    my @a //= (3); @a ⇒ []
    my @b ||= (3); @b ⇒ [3]
    my $r = state $i++; ($r, $i) ⇒ (0, 1)
    my $r = my $j.++; ($r, $j) ⇒ (0, 1)
    my $k.defined ⇒ False
    END

law '.= where a thing is made: in a declaration, after notandthen and orelse, on a constant', cases(q:to/END/), &holds;
    my $seen; my class Foo { method STORE ($x) { $seen = $x }; method foo { 42 } }; my $r = (Foo.new).=foo; ($r.^name, $seen) ⇒ ('Foo', 42)
    my Pair $p .= new :key<foo> :value<bar>; $p ⇒ (foo => 'bar')
    my Pair $p .= new :key<foo> :value<bar>; my $p2; ($p2 = $p.self.antipair.antipair).=new :key<foo> :value<bar>; $p2 ⇒ (foo => 'bar')
    my class Foo { has $.z }; my Foo $o .= new; ($o.^name, $o.defined, $o.z) ⇒ ('Foo', True, Any)
    my class Foo { has $.z; method foos { self }; method meows { $!z = 42; self } }; my Foo $o .= new; my $o2; ($o2 = $o.self.foos.foos).=meows; ($o2.^name, $o2.z) ⇒ ('Foo', 42)
    my class Foo { has Array[Numeric] $.foo .= new: 1, 2, 3 }; Foo.new.foo ⇒ Array[Numeric].new(1, 2, 3)
    my Int $x1; $x1 notandthen .=new; $x1 ⇒ 0
    my Int $x2; $x2 notandthen .=self :42moews :100foos notandthen .=new: 42; $x2 ⇒ 42
    my Int $x3; $x3 orelse .=new andthen .=new: 43; $x3 ⇒ 43
    my class Meow { has $.a; has $.b; method zzu { self.WHAT }; }; my Meow $x4; $x4 orelse .=new :42a :70b andthen .=new andthen .=new: :100b andthen .=new: :10a, :20b; ($x4.^name, $x4.a, $x4.b) ⇒ ('Meow', 10, 20)
    my $c = 0; (my Int $x .=new).="{$c++; "new"}"(42); ($x, $c) ⇒ (42, 1)
    my $c = 0; my $b = 0; my Int $x; do { $b++; ($x .=new) }.="{$c++; "new"}"(42); ($x, $b, $c) ⇒ (42, 1, 1)
    my constant foo1 .= new; (foo1.DEFINITE, foo1.^name) ⇒ (True, 'Mu')
    my Int constant foo2 .= new: 42; foo2 ⇒ 42
    my class Ber { has $.a; has $.b; has $.c; method new ($a?, :$b, :$c) { self.bless: :$a, :$b, :$c } }; my Ber constant foo3 .= new; (foo3.^name, foo3.a, foo3.b, foo3.c) ⇒ ('Ber', Any, Any, Any)
    my class Ber { has $.a; has $.b; has $.c; method new ($a?, :$b, :$c) { self.bless: :$a, :$b, :$c } }; my Ber constant foo4 .= new: 10, :20b, :30c; (foo4.a, foo4.b, foo4.c) ⇒ (10, 20, 30)
    my package Foo { class Bar::Ber { has $.a; method new ($a?) { self.bless: :$a } } }; my Foo::Bar::Ber constant foo4 .= new: 10; (foo4.^name.ends-with('Bar::Ber'), foo4.a) ⇒ (True, 10)
    my Array[Numeric] constant foo7 .=new: 1, 2, 3; foo7 ⇒ Array[Numeric].new(1, 2, 3)
    END

# What is refused, and with what.
law 'a comparison without an answer dies when it is used', (('say ’a‘ <=> ’b‘', X::Str::Numeric), ('1 min 2 max 3', X::Syntax::NonAssociative), ('1 max 2 min 3', X::Syntax::NonAssociative),
    ('Failure.new.min', Exception), ('Failure.new.max', Exception), ('Failure.new.min: &infix:<cmp>', Exception), ('Failure.new.max: &infix:<cmp>', Exception)).List,
    -> $code, $type { throws-a({ EVAL 'no worries; use fatal; ' ~ $code }, $type) };

# What is refused: the program, the type of the exception, and what it was got and wanted.
my @outside = ('Buf.new(1).subbuf(-1, 1)', X::OutOfRange, -1, '0..1'), ('Buf.new(0xFF).subbuf(2, 1)', X::OutOfRange, 2, '0..1'), ('Buf.new(0xFF).subbuf(*-2, 1)', X::OutOfRange, Any, '0..1'), ('Buf.new().subbuf(0, -1)', X::OutOfRange, -1, '0..0'),
    ('my $a = buf8.new([]); "Foo: $a"', X::Buf::AsStr, Any, Any);
law 'a part outside a buffer, and a buffer in a string', @outside, -> $code, $type, $got, $range { my $e = exception-of({ EVAL $code });
    ('type' => $e ~~ $type, 'got' => !$got.defined || same($e.got, $got), 'range' => !$range.defined || same-str(~$e.range, $range)) };

law 'what was got from a part counted from the end is the code that counts', [1], -> $ { my $e = exception-of({ Buf.new(0xFF).subbuf(*-2, 1) }); $e.got ~~ Callable || same-str(~$e.got, '-1') };

law '.= WHAT puts the type in the variable', cases(q:to/END/), &holds;
    my $b = "a_string"; $b .= WHAT; $b ⇒ Str
    my $c = 42; $c .= WHAT; $c ⇒ Int
    my $d = 42.23; $d .= WHAT; $d ⇒ Rat
    my @e = <a b c d>; @e .= WHAT; @e[0] ⇒ Array
    END

# What is refused, and with what.
my @not-assignable = (Q[my $foo = 'foo'; $foo R~= 'foo'], 'X::Assignment::RO'), (Q[sub called($i) { }; called pi = 4], 'X::Assignment::RO'), ('6 >== 2', 'X::Syntax::CannotMeta'), ('6 ~~= 2', 'X::Syntax::CannotMeta'),
    (Q[my $foo = Failure.new(); $foo += 1], 'Exception'), (Q[use fatal; my $b; $b %= 2], 'Exception'), (Q[my $a; $a++ ++;], 'Exception'), (Q[my $x = 0; ++++$x], 'X::Multi::NoMatch'),
    |(' 4++ ', ' ++4 ', ' 4-- ', ' --4 ', ' "x"++ ', ' ++"x" ', ' "x"-- ', ' --"x" ').map({ ($_, 'X::Multi::NoMatch') }), (Q[{ our $sa2 = my $sb2 = 42; }; ($sa2, $sb2)], 'X::Undeclared');
law 'what cannot be assigned to or counted up is refused', @not-assignable, -> $code, $type { throws-a({ EVAL $code }, ::($type)) };

law 'a sub is not called when the assignment to its argument is refused', [1], -> $ { my $called = 0; my sub called($ignored) { $called = 1 }; my $e = exception-of({ EVAL 'called pi = 4' }); $e ~~ X::Assignment::RO && same($called, 0) };

law 'the operands of xor that are thrown away are named, and no others', ((Q[uc 'f♥oo' xor 'b♥ar'], <b♥ar>, <f♥oo>), (Q[uc 'f♥oo' xor 'b♥ar' xor 'b♥er' xor 'b♥az'], <b♥ar b♥er b♥az>, <f♥oo>), (Q[uc 'f♥oo' xor 'b♥ar'.uc xor 'b♥er'.uc xor 'b♥az'], <b♥az>, <f♥oo b♥ar b♥er>)).List, -> $code, $named, $not {
    my $p = run($*EXECUTABLE, '-e', $code, :out, :err); my $err = $p.err.slurp(:close).lines.grep(*.contains('Useless')).join("\n"); $p.out.slurp(:close);
    ('named' => same($named.list.map({ $err.contains($_) }).List.all.so, True), 'not named' => same($not.list.grep({ $err.contains($_) }).elems, 0)) };

law 'hyper marks after a list are not a subscript: two terms in a row', [1], -> $ { my $e = exception-of({ EVAL Q[.say for (1 , 2, 3)«~» "!"] }); $e ~~ X::Syntax::Confused && same($e.message.contains('Two terms in a row'), True) };

law 'a range of ranges is refused',              (('1..2..3', X::Syntax::NonAssociative), ('0 .. ^10', Exception)).List, -> $code, $type { throws-a({ EVAL $code }, $type) };

done-laws;
