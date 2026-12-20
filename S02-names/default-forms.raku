# Laws behind roast/S02-names/is_default.t: is default on lists of declarations, on array and hash attributes, with typed keys
# and values, the defaults Nil, Mu and Failure, what a constraint says about a default, and a role that takes it as its argument.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

my @ints = ints(:n(50)).grep(*.abs < 2 ** 60).List;
my @keys = words-domain(:n(20)).grep({ $_ ne 'zz' }).List;
my @dv   = (|((42, 5), (42, 768), (42, 314)), |pairs-of(@ints, @ints, :n(12))).List;
my $serial = 0;

# ---- several at once ----
law 'is default on a list of variables gives it to each of them', @dv, -> $d, $v { EVAL("my (\$a, \$b, \$c) is default($d); my \@was = \$a, \$b, \$c; \$b = $v; my \$set = \$b; \$b = Nil; (|\@was, \$set, \$b, \$a.VAR.default, \$c.VAR.default)") eqv ($d, $d, $d, $v, $d, $d, $d) };
law 'is default on a list of attributes gives it to each of them', @dv, -> $d, $v { EVAL("my class A \{ has (\$.x, \$.y, \$.z) is default($d) \}; my \$o = A.new(x => $v); (\$o.x, \$o.y, \$o.z)") eqv ($v, $d, $d) };

# ---- an element with a default, wherever the array or hash lives ----
my @array-types = '', 'Int ', 'Int:D ';
law 'an array attribute: its elements start as the default, change, and come back to it with Nil', (|(|('', 'Int ').map(-> $t { |((0, $t, (42, 768)), (0, $t, (42, 314))) })), |triples-of((0, 1, 7).List, @array-types, @dv, :n(24))).List, -> $i, $t, $dv { my ($d, $v) = $dv.list;
    EVAL("my class A \{ has {$t}@.a is rw is default($d); has {$t}@.b is rw is default($d) = $v; method va \{ @!a.VAR.default \}; method vb \{ @!b.VAR.default \} \}; my \$o = A.new; (\$o.a[$i]<>, \$o.va, do \{ \$o.a[$i]++; \$o.a[$i]<> \}, do \{ \$o.a[$i] = Nil; \$o.a[$i]<> \}, do \{ \$o.a[$i] = $v; \$o.a[$i]<> \}, \$o.b[0]<>, \$o.vb, \$o.b[1]<>)")
        eqv ($d, $d, $d + 1, $d, $v, $v, $d, $d) };
law 'an array or an array attribute with default Nil', (|((0, 353),), |pairs-of((0, 1, 5).List, @ints, :n(12))).List, -> $i, $v {
    EVAL('my class A { has @.c is rw is default(Nil); has @.d is rw is default(Nil) = $v; method vc { @!c.VAR.default }; method vd { @!d.VAR.default } }; my $o = A.new; my @c is default(Nil); my @d is default(Nil) = $v;
        [$o.vc === Nil, $o.vd === Nil, @c.VAR.default === Nil, do { $o.c[$i]++; $o.c[$i]<> }, do { $o.c[$i] = Nil; $o.c[$i] === Nil }, $o.d[0], do { @c[$i]++; @c[$i]<> }, do { @c[$i] = Nil; @c[$i] === Nil }, @d[0]]') eqv [True, True, True, 1, True, $v, 1, True, $v] };

# Value type, key type.
my @hash-types = ('', ''), ('', '{Str:D}'), ('Int ', ''), ('Int ', '{Str:D}'), ('Int ', '{Any}');
sub hash-life($h, $default, $k, $v) { my $e = "$h\{'$k'\}"; "($e\<>, $default, do \{ $e++; $e\<> \}, do \{ $e = Nil; $e\<> \}, do \{ $e = $v; $e\<> \}, {$e}:delete, {$e}:delete, $h\<zz>:delete, {$e}:exists)" }
law 'a hash, with any types of value and key: missing, updated, reset and deleted elements', triples-of(@hash-types, @keys, @dv, :n(24)), -> $t, $k, $dv { my ($of, $key) = $t.list; my ($d, $v) = $dv.list;
    EVAL("my {$of}\%h{$key} is default($d); " ~ hash-life('%h', '%h.VAR.default', $k, $v)) eqv ($d, $d, $d + 1, $d, $v, $v, $d, $d, False) };
law 'the same for a hash that is an attribute',        (|(|@hash-types.map({ ($_, 'o', (42, 314)) })), |triples-of(@hash-types, @keys, @dv, :n(24))).List, -> $t, $k, $dv { my ($of, $key) = $t.list; my ($d, $v) = $dv.list;
    EVAL("my class A \{ has {$of}\%.h{$key} is rw is default($d); method vh \{ \%!h.VAR.default \} \}; my \$o = A.new; " ~ hash-life('$o.h', '$o.vh', $k, $v)) eqv ($d, $d, $d + 1, $d, $v, $v, $d, $d, False) };
law 'a hash with a default and an initial value keeps the value and tells the default', (|(|@hash-types.map({ ($_, 'o', (42, 768)) })), |triples-of(@hash-types, @keys, @dv, :n(24))).List, -> $t, $k, $dv { my ($of, $key) = $t.list; my ($d, $v) = $dv.list;
    EVAL("my class A \{ has {$of}\%.h{$key} is rw is default($d) = $k => $v; method vh \{ \%!h.VAR.default \} \}; my \$o = A.new; my {$of}\%h{$key} is default($d) = $k => $v; (\%h\<$k>, \%h.VAR.default, \%h\<zz>, \$o.h\<$k>, \$o.vh, \$o.h\<zz>)") eqv ($v, $d, $d, $v, $d, $d) };
law 'a hash with default Nil: its elements can be incremented, reset, deleted', (|(|(('', ''), ('', '{Str:D}'), ('IntOrNil ', ''), ('IntOrNil ', '{Str:D}')).map({ ($_, 'o', 353) })), |triples-of((('', ''), ('', '{Str:D}'), ('IntOrNil ', ''), ('IntOrNil ', '{Str:D}')).List, @keys, @ints, :n(20))).List, -> $t, $k, $v { my ($of, $key) = $t.list; my $type = "my subset IntOrNil where \{ \$_ ~~ Int || \$_ =:= Nil || \$_ === Nil \}; ";
    EVAL("{$type}my {$of}\%h{$key} is default(Nil); my {$of}\%i{$key} is default(Nil) = $k => $v; my \@r = \%h.VAR.default === Nil, do \{ \%h\<$k>++; \%h\<$k><> \}, do \{ \%h\<$k> = Nil; \%h\<$k> === Nil \}, (\%h\<zz>:delete) === Nil, \%i\<$k>, \%i.VAR.default === Nil; \@r") eqv [True, 1, True, True, $v, True] };

# ---- the default and the type ----
my @wrong = ('"foo"', 'Int'), ('1.5', 'Int'), ('3', 'Str'), ('Nil', 'Int'), ('Str', 'Int'), ('"3"', 'Num');
law 'a default that is not of the type is an error, in every way to write the type', @wrong, -> $d, $t {
    ('attribute, Type first' => throws-a({ EVAL "my class A \{ has $t \$.a is default($d) \}" }, X::TypeCheck::Attribute::Default), 'attribute, private' => throws-a({ EVAL "my class A \{ has $t \$!a is default($d) \}" }, X::TypeCheck::Attribute::Default),
     'variable' => throws-a({ EVAL "my $t \$a is default($d)" }, X::Parameter::Default::TypeCheck), '|' => $t.contains(':') || (throws-a({ EVAL "my class A \{ has \$.a is default($d) of $t \}" }, X::TypeCheck::Attribute::Default) && throws-a({ EVAL "my class A \{ has \$.a of $t is default($d) \}" }, X::TypeCheck::Attribute::Default)
        && throws-a({ EVAL "my \$a is default($d) of $t" }, X::Parameter::Default::TypeCheck) && throws-a({ EVAL "my \$a of $t is default($d)" }, X::Parameter::Default::TypeCheck))) };
law 'a definite type takes a default of that type and not Nil', @ints.head(8).List, -> $v { EVAL("my class A \{ has Int:D \$.a is rw is default($v) \}; my \$o = A.new; my \@r = \$o.a; \$o.a = 5; \@r.push: \$o.a; \$o.a = Nil; \@r.push: \$o.a; \@r") eqv [$v, 5, $v] && do { my $e = exception-of({ EVAL 'class N { has Int:D $.a is rw is default(Nil) }' }); ($e, |($e ~~ X::Comp::Group ?? $e.sorrows !! ())).first(X::TypeCheck::Attribute::Default).defined } };
law 'the error tells what was expected and what it got', ((Int, 'foo'), (Str, 'x'), (Num, 'y')).map(-> ($t, $g) { ($t, $g) }).grep({ .[0] !=== Str }).List, -> $t, $got { my $e = exception-of({ EVAL "my class A \{ has {$t.^name} \$!a is default('$got') \}" }); my $f = exception-of({ EVAL "my {$t.^name} \$a is default('$got')" });
    $e.expected === $t && $e.got eqv $got && $f.expected === $t && $f.got eqv $got };
law 'a default of a narrower type than the constraint is fine', (('3', 'Any'), ('3', 'Real'), ('3', 'Cool'), ('"a"', 'Cool'), ('True', 'Int'), ('3', 'Int:D'), ('Int', 'Any'), ('Int', 'Cool')).List, -> $d, $t { my $want = EVAL $d;
    EVAL("my $t \$a is default($d); my class A \{ has $t \$.a is rw is default($d); method reset \{ \$!a = Nil; \$!a \} \}; my \$o = A.new; my \@r = \$a, \$o.a, \$o.reset; \@r.map(*.item).List") eqv ($want, $want, $want) };
law 'a typed attribute without a value is its type, and is so again after Nil', ('Int', 'Str', 'Num', 'Array', 'Rat', 'Cool').List, -> $t { my $type = ::($t); EVAL("my class A \{ has $t \$.a is rw; has $t \$.b \}; my \$o = A.new; my \@r := (\$o.a, \$o.b, do \{ \$o.a = {$t eq 'Array' ?? '[1]' !! $t ~ '.new'}; \$o.a.defined \}, do \{ \$o.a = Nil; \$o.a \}); \@r") eqv ($type, $type, True, $type) };

# ---- defaults that are no ordinary value ----
law 'Mu is a default like any other, for a variable and for an attribute', @ints.head(10).List, -> $v { my ($a, $b, $o, $p, $q) = |EVAL("my \$a is default(Mu); my \$was = \$a.WHAT =:= Mu; \$a = $v; my \$set = \$a; \$a = Nil; my class C \{ has \$.a is default(Mu); has \$.b is rw is default(Mu) \}; my \$o = C.new(b => $v); my \$b = \$o.b; \$o.b = Nil;
        (\$was, \$set === $v && \$a.WHAT =:= Mu, C.new.a.WHAT =:= Mu, C.new(a => $v).a === $v && \$b === $v, \$o.b.WHAT =:= Mu)"); $a && $b && $o && $p && $q };
law 'a Failure may be a default and does not go off when it is declared', ('my $a is default(Failure.new)', 'my class N { has $!a is default(Failure.new) }', 'my class N { has $.a is default(Failure.new) }', 'my class N { has $!a is default(Failure.new) }; N.new').List, -> $src { EVAL($src ~ '; 1') == 1 };
law 'is default(T) in a role is the argument of the role',  ('Str:D', 'Int', 'Array', 'Str', 'Rat:D').List, -> $t { EVAL("my role R[::T] \{ has \$.v is default(T); has \%.h is default(T); has \@.a is default(T) \}; my class C does R[$t] \{ \}; my \$o = C.new; (\$o.v === $t) && (\$o.h\<any-key> === $t) && (\$o.a[42] === $t)") };

done-laws;
