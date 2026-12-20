# Laws behind roast/S03-binding/scalars.t, arrays.t, hashes.t, nested.t, closure.t, attributes.t and ro.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

sub fails(&code) { my $r = try code(); my $e = $!; $e = $r.exception if !$e && $r ~~ Failure; $r.defined; ?$e }
my @x = flat ints(:n(50)), small-rats(:n(30)), strings(:n(30));
my @xx = pairs-of(@x, @x);
my @l = int-lists(:n(100), :max(6));
my @ne = @l.grep(*.elems).list;
my @keys = <a b c d>;

# Scalars.
law 'binding makes one container of two names', @xx, -> $v, $w { my $a = $v; my $b := $a; my $ok = $b =:= $a && $b === $v; $b = $w; $ok && $a === $w && $a =:= $b };
law 'assignment through either name is seen through the other', @xx, -> $v, $w { my $a = $v; my $b := $a; $a = $w; my $first = $b === $w; $b = $v; $first && $a === $v };
law 'assignment makes a copy: the names stay apart', @xx, -> $v, $w { my $a = $v; my $b = $a; $b = $w; $a === $v && !($a =:= $b) };
law 'binding is transitive, and rebinding lets go', @xx, -> $v, $w { my $a = $v; my $b := $a; my $c := $b; my $t = $c =:= $a; my $other = $w; $b := $other; $b = $v; $t && $a === $v && $c =:= $a && !($b =:= $a) && $other === $v };
law 'binding to a value gives a name that cannot be assigned to', @xx, -> $v, $w { my $a := $v; $a === $v && fails({ $a = $w }) && $a === $v };
law 'binding returns the bound container',   @x, -> $v { my $a = $v; my $b; ($b := $a) =:= $a && (my $c := $a) =:= $a };
law 'a sigilless name is bound, never a container of its own', @xx, -> $v, $w { my $a = $v; my \b = $a; b = $w; my \c = $v; $a === $w && b =:= $a && fails({ c = $w }) };
law 'swapping by binding swaps the containers', @xx, -> $v, $w { my $a = $v; my $b = $w; my $ca := $a; my $cb := $b; ($a, $b) = ($b, $a); $ca === $w && $cb === $v };
law '++ and op= on a bound name change the original', (-50 .. 50).list, -> $n { my $a = $n; my $b := $a; $b++; $b += 10; $b *= 2; $a == ($n + 11) * 2 };
law 'a parameter is bound to its argument: is rw writes back, is copy does not', @xx, -> $v, $w { my $a = $v; my $b = $v; my $c = $v;
    (sub ($p is rw) { $p = $w })($a); (sub ($p is copy) { $p = $w })($b); my $ro = fails({ (sub ($p) { $p = $w })($c) }); $a === $w && $b === $v && $ro && $c === $v };
law 'a block parameter in a for loop is bound to the element: <-> writes back', @ne, -> @src { my @a = @src.list; for @a <-> $e { $e = $e * 2 }; my @b = @src.list; $_ += 1 for @b; my @c = @src.list; my $ro = fails({ for @c -> $e { $e = 0 } });
    alike(@a, [@src.map(* * 2)]) && alike(@b, [@src.map(* + 1)]) && $ro && alike(@c, [@src.list]) };

# Arrays.
law 'binding an array makes one array of two names', @ne, -> @src { my @a = @src.list; my @b := @a; @b.push: 99; @b[0] = 7; @b =:= @a && alike(@a, [7, |@src.skip, 99]) && equal(+@a, @src + 1) };
law 'assigning an array copies it',          @l, -> @src { my @a = @src.list; my @b = @a; @b.push: 99; equal(+@a, +@src) && !(@b =:= @a) && alike(@a, [@src.list]) };
law 'binding an element to a variable ties them', pairs-of(@ne, @x), -> @src, $v { my @a = @src.list; my $i = +@a div 2; my $e := @a[$i]; $e = $v; my $first = @a[$i] === $v; @a[$i] = 0; $first && $e === 0 && $e =:= @a[$i] };
law 'binding a variable into an element ties them', pairs-of(@ne, @x), -> @src, $v { my @a = @src.list; my $s = $v; @a[0] := $s; $s = 42; my $first = @a[0] === 42; @a[0] = $v; $first && $s === $v && @a[0] =:= $s };
law 'binding one element to another makes them one', @ne.grep(*.elems > 1).list, -> @src { my @a = @src.list; @a[0] := @a[1]; @a[1] = 77; @a[0] == 77 && @a[0] =:= @a[1] && equal(+@a, +@src) };
law 'binding an element to a value makes that element read-only', pairs-of(@ne, @x), -> @src, $v { my @a = @src.list; @a[0] := $v; @a[0] === $v && fails({ @a[0] = 1 }) && @a[0] === $v };
law 'an array bound to a List is read-only in its structure', @ne, -> @src { my @a := @src.List; equal(+@a, +@src) && fails({ @a.push: 1 }) && @a ~~ List && !(@a ~~ Array) };
law 'binding a slice of names from a list', triples-of(@x, @x, @x), -> $a, $b, $c { my ($p, $q, $r) := ($a, $b, $c); $p === $a && $q === $b && $r === $c && fails({ $p = 0 }) };
law 'an element bound beyond the end extends the array', pairs-of(@l, (0 .. 9).list), -> @src, $i { my @a = @src.list; my $s = 5; @a[$i] := $s; equal(+@a, max(+@src, $i + 1)) && @a[$i] =:= $s };

# Hashes.
law 'binding a hash makes one hash of two names', pairs-of(@keys, @x), -> $k, $v { my %h = a => 1; my %g := %h; %g{$k} = $v; %g =:= %h && %h{$k} === $v && equal(+%h, $k eq 'a' ?? 1 !! 2) };
law 'assigning a hash copies it',            pairs-of(@keys, @x), -> $k, $v { my %h = a => 1; my %g = %h; %g{$k} = $v; %g<zz> = 0; equal(+%h, 1) && %h<a> === 1 && !(%g =:= %h) };
law 'binding a hash value to a variable ties them', pairs-of(@keys, @xx), -> $k, ($v, $w) { my %h = $k => $v; my $e := %h{$k}; $e = $w; my $first = %h{$k} === $w; %h{$k} = $v; $first && $e === $v && $e =:= %h{$k} };
law 'binding a variable into a hash value ties them', pairs-of(@keys, @xx), -> $k, ($v, $w) { my %h; my $s = $v; %h{$k} := $s; $s = $w; my $first = %h{$k} === $w; %h{$k} = $v; $first && $s === $v && (%h{$k}:exists) && equal(+%h, 1) };
law 'a bound hash value survives deleting the key', pairs-of(@keys, @x), -> $k, $v { my %h = $k => $v; my $e := %h{$k}; %h{$k}:delete; $e === $v && !(%h{$k}:exists) };
law 'binding a hash value to a value makes it read-only', pairs-of(@keys, @x), -> $k, $v { my %h; %h{$k} := $v; %h{$k} === $v && fails({ %h{$k} = 1 }) };

# Nested structures and closures.
law 'binding reaches into nested structures', pairs-of(@keys, @xx), -> $k, ($v, $w) { my %h = $k => [$v, { inner => $v }]; my $e := %h{$k}[1]<inner>; my @row := %h{$k}; $e = $w; @row[0] = $w;
    %h{$k}[1]<inner> === $w && %h{$k}[0] === $w && @row === %h{$k} };
law 'an inner array bound into two places is shared', @l, -> @src { my @inner = @src.list; my @outer; @outer[0] := @inner; @outer[1] := @inner; @inner.push: 5; equal(+@outer[0], @src + 1) && @outer[0] =:= @outer[1] && @outer[1] =:= @inner };
law 'a closure sees later changes to a variable; a bound name in it sees them too', @xx, -> $v, $w { my $a = $v; my &get = { $a }; my $b := $a; my &get-b = { $b }; $a = $w; get() === $w && get-b() === $w };
law 'each call of a closure maker binds a fresh variable', (1 .. 9).list, -> $n { my @subs = (^$n).map(-> $i { my $count = $i; sub { $count++ } }); my @first = @subs.map({ $_() }); my @second = @subs.map({ $_() });
    alike(@first, [^$n]) && alike(@second, [(^$n).map(* + 1)]) };
law 'closures made in a loop over a bound variable each keep their own value', (1 .. 9).list, -> $n { my @subs; for ^$n -> $i { @subs.push: { $i * 10 } }; alike(@subs.map({ $_() }).List, (^$n).map(* * 10).List) };

# Attributes.
class Holder { has $.value is rw; has @.items; has $!hidden = 1; method bind-to($v is rw) { $!value := $v }; method hidden is rw { $!hidden } }
law 'an attribute bound to a variable is tied to it', @xx, -> $v, $w { my $o = Holder.new; my $s = $v; $o.bind-to($s); $s = $w; my $first = $o.value === $w; $o.value = $v; $first && $s === $v };
law 'an is rw accessor gives the container of the attribute', @xx, -> $v, $w { my $o = Holder.new(value => $v); my $c := $o.value; $c = $w; $o.hidden = $w; $o.value === $w && $o.hidden === $w };
law 'objects do not share attributes',       @xx, -> $v, $w { my $p = Holder.new(value => $v); my $q = Holder.new(value => $v); $q.value = $w; $q.items.push: 1; $p.value === $v && equal(+$p.items, 0) };

# Read-only bindings.
law 'a constant and a value-bound name cannot be assigned or incremented', (-20 .. 20).list, -> $n { my $a := $n; my \b = $n; constant C = 5; fails({ $a++ }) && fails({ $a = 1 }) && fails({ b = 1 }) && fails({ C = 1 }) && $a == $n && C == 5 };
law 'a literal cannot be bound into a writable place, but a container can replace it', @x, -> $v { my $a := $v; my $box = $v; $a := $box; $a = 99; $box === 99 };

# Added in the recheck: Roast's own words and shapes, and the ties followed through a second change.
use MONKEY-SEE-NO-EVAL;
my @words = 'Just Another', 'Raku Hacker', 'd', 'e', 'f', 'x', 42, 23, 19;
my @trio  = (|(('d', 'e', 'f'), ('Just Another', 'Raku Hacker', 1), (42, 23, 19), (42, 43, 44)), |triples-of((|@words, |@x), (|@words, |@x), (|@words, |@x), :n(200))).List;
law 'a variable bound into an element, followed both ways and through a second name of the array', @trio, -> $v, $w, $u { my @a = <a b c>; my $s = $v; @a[1] := $s; my $one = same(@a[1], $v); $s = $w; my $two = same(@a[1], $w); my @b := @a; $s = $u; my $three = same(@b[1], $u) && same(@a[1], $u); @a[1] = $v;
    ('bound' => $one, 'variable changed' => $two, 'second name' => $three, 'element changed' => same($s, $v) && same(@b[1], $v), 'the rest' => same-str(~@a, "a $v c") && same-str(~@b, ~@a)) };
law 'binding into an element or a key that does not exist yet makes it', @trio, -> $v, $w, $u { my @a; my %h; my $s = $v; my $t = $v; @a[1] := $s; %h<b> := $t; my $one = same(@a[1], $v) && same(%h<b>, $v); $s = $w; $t = $w; my $two = same(@a[1], $w) && same(%h<b>, $w);
    ('bound' => $one, 'changed' => $two, 'size' => equal(+@a, 2) && equal(+%h, 1) && !@a[0].defined, 'kept' => same($s, $w) && same($t, $w)) };
law 'a variable bound into a hash of three, followed both ways and through a second name of the hash', @trio, -> $v, $w, $u { my %h = :a<x>, :b<y>, :c<z>; my $s = $v; %h<b> := $s; my $one = same(%h<b>, $v); $s = $w; my $two = same(%h<b>, $w); my %g := %h; $s = $u; my $three = same(%g<b>, $u) && same(%h<b>, $u); %h<b> = $v;
    ('bound' => $one, 'variable changed' => $two, 'second name' => $three, 'element changed' => same($s, $v) && same(%g<b>, $v), 'the rest' => same-str(~%h.values.sort, ~("$v", 'x', 'z').sort) && same-str(~%g.values.sort, ~%h.values.sort)) };
law 'bound, copied, changed, rebound: every name by its value after every step', @trio, -> $v, $w, $u { my $x = $v; my $y := $x; my $z = $x; my $start = same($x, $v) && same($y, $v) && same($z, $v); my $who = same($y =:= $x, True) && same($z =:= $x, False); $y = $w; my $after = same($y, $w) && same($x, $w) && same($z, $v);
    my $lit = $v; my $old := $lit; $lit := $u; ('start' => $start, 'identity' => $who, 'assigned' => $after, 'rebound to a value' => same($old, $v) && same($lit, $u), 'cannot write it' => fails({ $lit = 1 })) };
law 'binding takes the whole comma list, as list assignment does', (|((1, 2),), |pairs-of(@x, @x)).List, -> $v, $w { my $b := 1, 2; my $c := $v, $w, 'end'; same-str($b.join, '12') && equal($c.elems, 3) && same($c[0], $v) && same($c[1], $w) && $c ~~ List };
law 'a sub that binds an outer name to the value it has leaves it with that value', (|@x, 5), -> $v { my $o = $v; my sub f($y) { $o := $v }; f($o); my $first = same($o, $v); my $p = 5; my sub g($y) { $p := 5 }; g($p); $first && same($p, 5) };
law 'what cannot be bound to @, % and & is a type check error that holds what it got', (('@', 1, 'Int'), ('@', '"a"', 'Str'), ('@', '1.5', 'Rat'), ('%', 1, 'Int'), ('%', '"a"', 'Str'), ('&', 1, 'Int')).map({ $_.List }).List, -> ($sigil, $code, $type) { my $e = exception-of({ EVAL "my {$sigil}rt := $code" }); throws-a({ EVAL "my {$sigil}rt := $code" }, X::TypeCheck::Binding) && same-str($e.got.^name, $type) };
law 'a Failure bound to an array name is a type check error that holds the Failure', ('plain', 'typed', 'method'), -> $how { my sub foo { fail }; my sub bar { fail X::AdHoc.new(payload => 'why') }; my class C { method m { fail } }; my $e = exception-of({ my @a := $how eq 'plain' ?? foo() !! $how eq 'typed' ?? bar() !! C.m; 1 });
    $e ~~ X::TypeCheck::Binding && $e.got ~~ Failure };
law 'a variable cannot be declared "is readonly"', ('my $a is readonly = 5;', '(my $a is readonly) = 5;', 'my $a is readonly;', 'my @a is readonly;', 'my %h is readonly = a => 1;'), -> $code { my $e = exception-of({ EVAL $code }); throws-a({ EVAL $code }, X::Comp::Trait::Unknown) && same-str($e.type, 'is') && same-str($e.subtype, 'readonly') };
role Barred { method bar { 42 } }
class Mixed { has $.scalar does Barred; has @.array does Barred; has %.hash does Barred; has &.code does Barred }
law 'does on an attribute of any sigil mixes the role into what it holds', <scalar array hash code>, -> $a { equal(Mixed.new."$a"().bar, 42) && Mixed.new."$a"() ~~ Barred };
class Sealed { has $x; has $.y; method bind($v is rw) { $x := $v; $!y := $v }; method get-x { $x }; method set-x($n) { $x = $n } }
law 'a private and a public attribute bound to one variable follow it, and a write to the private one reaches it', @trio, -> $v, $w, $u { my $s = $v; my $o = Sealed.new; $o.bind($s); my $one = same($o.y, $v) && same($o.get-x, $v); $s = $w; my $two = same($o.y, $w) && same($o.get-x, $w); $o.set-x($u); ('bound' => $one, 'variable changed' => $two, 'attribute changed' => same($s, $u) && same($o.y, $u)) };
law 'a name bound deep in a structure: read, written both ways, and let go by a second binding', @trio, -> $v, $w, $u { my $s = ['ignored', { key => { ignored => 23, subkey => ['ignored', $v] }, ignored => 19 }]; my $sane = same($s[1]<key><subkey>[1], $v); my $e := $s[1]<key><subkey>[1]; my $one = same($e, $v); $s[1]<key><subkey>[1] = $w; my $two = same($e, $w); $e = $u; my $three = same($s[1]<key><subkey>[1], $u); $e := 45;
    ('read' => $sane, 'bound' => $one, 'written below' => $two, 'written by name' => $three, 'let go' => same($e, 45) && same($s[1]<key><subkey>[1], $u)) };
law 'a list of names is bound to a list of containers: a swap, one container twice, and they stay writable', @trio.head(40), -> $v, $w, $u { my @s = (EVAL 'sub ($v, $w, $u) { my $a = $v; my $b = $w; ($a, $b) := ($b, $a); my @r = $a, $b; $a = $u; @r.push: $a; my $c = $v; my ($p, $q); ($p, $q) := ($c, $c); @r.push: $p, $q; $c = $w; @r.push: $p, $q; @r }')($v, $w, $u); ('swapped' => alike(@s[0, 1].List, ($w, $v)), 'still writable' => same(@s[2], $u), 'one container twice' => alike(@s[3, 4].List, ($v, $v)), 'and it is followed' => alike(@s[5, 6].List, ($w, $w))) };
law 'a signature before := takes a named and a slurpy', <foo bar 7>, -> $v { my @r = (EVAL 'sub ($v) { my $a; :(:$a) := (:a($v)); my $n = $a; my @tail; :($a, *@tail) := (1, 2, 3); ($n, $a, ~@tail) }')($v); alike(@r.List, ($v, 1, '2 3')) };

done-laws;
