# Laws behind roast/S03-metaops/cross.t, zip.t, hyper.t, not.t, reduce.t, reverse.t, misc.t and eager-hyper.t:
# small programs beside what they give, what they refuse and with what exception. The general rules are in the other files;
# these are the values and the spellings that Roast fixes.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

# A table of lines 'program ⇒ what it gives', both in Raku. All the programs of a table are compiled together, or each by itself where that fails.
sub cases(Str $text) {
    my @lines = $text.lines.grep(*.contains(' ⇒ ')).map(*.split(' ⇒ ', 2).map(*.trim).List).List;
    my @code = @lines.map(-> ($p, $w) { "(-> \{ $p \}, -> \{ $w \})" });
    my @run = (try EVAL '(' ~ @code.join(",\n") ~ ',)') // @code.map({ (try EVAL $_) // (-> { die 'does not compile' }, -> { Nil }) });
    (^@lines).map(-> $i { (@lines[$i][0], @run[$i][0], @run[$i][1]).item }).List
}
# The same structure, types and values; a Seq at the top counts as the List of its elements.
sub gives(&program, &want) { my Mu $got := program(); my Mu $w := want(); $got := $got.List if $got ~~ Seq; $w := $w.List if $w ~~ Seq; alike($got, $w) }
sub holds($case) { gives($case[1], $case[2]) }

law 'programs that depend on how the metaoperator is read', cases(q:to/END/), &holds;
    (for ^2 { [+] (^5 X ^5) }).List ⇒ (50, 50)
    my %h = %(:a); cross(%h<>:v.map: *.flat) ⇒ ((True,),)
    ([Z](1,2,3;4,5,6;7,8,9)).map(*.List) ⇒ ((1, 4, 7), (2, 5, 8), (3, 6, 9))
    infix:<Z>().raku ⇒ '().Seq'
    my %h = %(:a); zip(%h<>:v.map: *.flat) ⇒ ((True,),)
    [1..3] >>+<< [1..3] >>+<< [1..3] ⇒ [3, 6, 9]
    [>>+<<] ([1..3],[1..3],[1..3]) ⇒ [3, 6, 9]
    my class D { method i { 42 } }; (D.i, D.i()) ⇒ (42, 42)
    4i ⇒ Complex.new(0, 4)
    4\i ⇒ Complex.new(0, 4)
    ([+]) ⇒ 0
    [:a] ⇒ [a => True]
    [:a,] ⇒ [a => True]
    [:!a] ⇒ [a => False]
    $_ = [42]; [.[0]] ⇒ [42]
    [+](1..10) + 0 ⇒ 55
    ([+] 1..10) + 0 ⇒ 55
    [+](1, 2, 3) / 2 ⇒ 3.0
    3 R/ 9 + 5 ⇒ 8.0
    4 R- 5 R/ 10 ⇒ -2.0
    sub r2cf(Rat $x is copy) { gather { $x [R/]= 1 while ($x -= take $x.floor) > 0 } }; r2cf(1.4142136).join(' ') ⇒ '1 2 2 2 2 2 2 2 2 2 6 1 2 4 1 1 2'
    END

law 'assignments inside assignments, and what else a metaoperator may assign to', cases(q:to/END/), &holds;
    my $a; ($a //= 42) += 10; my $once = $a; ($a //= 42) += 10; ($once, $a) ⇒ (52, 62)
    my $a; 10 R+= ($a ||= 42); my $once = $a; 10 R+= ($a ||= 42); ($once, $a) ⇒ (52, 62)
    my $a = 12; ((10 R+= ($a [R-]= 42)) //= 100) += 1000; $a ⇒ 1040
    my @a = 20; (@a ||= 42) += 10; @a ⇒ [11]
    my class Foo { has @.a is rw; has %.h is rw }; my $o := Foo.new: :h{:42foo}; my $r = ($o.a += <a b c>); ($r<>, $o.a) ⇒ ([3], [3])
    my class Foo { has @.a is rw; has %.h is rw }; my $o := Foo.new: :h{:42foo}; my $r = ($o.h ,= :100bar); ($r<>, $o.h) ⇒ ((my % = foo => 42, bar => 100), (my % = foo => 42, bar => 100))
    my $a = []; $a ,= 42; $a.elems ⇒ 2
    my @a; my @b; @a [R,]= @b; @a.elems ⇒ 2
    my $c = 0; my $t := eager gather { for 1 .. 5 { $c++; take $_ } }; ($t[0], $c) ⇒ (1, 5)
    END

# What is refused, with the type of the exception and what it holds.
law 'a program that a metaoperator makes wrong is refused, with the exception that says why', (
    ('3 X. list', 'X::Syntax::CannotMeta', %( :operator<.> )), ('3 X. "foo"', 'X::Obsolete', %()), ('3 Z. note', 'X::Syntax::CannotMeta', %( :operator<.> )), ('3 Z. "foo"', 'X::Obsolete', %()),
    ('3 R. foo', 'X::Syntax::CannotMeta', %( :operator<.> )), ('3 R. "foo"', 'X::Obsolete', %()), ('3 !. "foo"', 'X::Obsolete', %()), ('3 !. foo', 'X::Syntax::CannotMeta', %()), ('"a" !!eq "a"', 'X::Syntax::Confused', %()),
    ('<1 2> Xcmp <1 2> Xcmp <1 2>', 'Exception', %()), ('3 «.» foo', 'Exception', %()), ('my $x; 5 R:= $x', 'X::Syntax::CannotMeta', %( :message('Cannot reverse the args of := because list assignment operators are too fiddly') )), ('4.i', 'X::Method::NotFound', %( :method<i>, :typename<Int> )),
    ("EVAL '(1, 2, 3) »+« (4, 3, 2)'.encode('ISO-8859-1')", 'Exception', %()),
    ('my $a; $a R[and]= 42', 'X::Syntax::CannotMeta', %( :meta('reverse the args of'), :operator<=>, :reason('too fiddly') )),
    ('(1,2,3) >>~<< <A B C D E>', 'X::HyperOp::NonDWIM', %( :3left-elems, :5right-elems )), ('with ^1 .hyper { .iterator; .iterator.pull-one }', 'X::Seq::Consumed', %( :kind(HyperSeq) )),
    ).List, -> $code, $type, %has { my $e = exception-of({ (EVAL $code).eager }); my $want = ::($type); ('type' => $e.defined && $e ~~ $want || same-str($e.^name, $type), |%has.map({ my $k = .key; $k => alike((try $e."$k"()), .value) })) };

done-laws;
