# Laws behind roast/S03-binding/arrays.t, hashes.t, nested.t, scalars.t, closure.t and attributes.t:
# what loosens the tie between a variable and the element it is bound to, what keeps it, and ties deep in a structure.
# Not covered: ro.t (binding with ::= is not implemented)
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

my @x = flat ints(:n(20)), strings(:n(20), :max(8));
my @five = (^200).map({ [(^5).map({ one-of(@x) })] }).List;          # an initial value and four to assign
my @l = lists-of(@x, :n(60), :max(6)).grep(*.elems).List;
my @at = (|((<a b c>.List, 1, ['d', 'new_value', 'e', 'f', 'B']), (<a b c>.List, 1, ['d', 'e', 'f', 'B', 'c']), (<x y z>.List, 1, ['d', 'new_value', 'e', 'f', 'c']), (<x y z>.List, 1, ['e', 'f', 'd', 'c', 'B']), (<a b c>.List, 1, ['B', 'c', 'd', 'e', 'f']), (<a b>.List, 1, ['c', 'B', 'd', 'e', 'f'])), |triples-of(@l, (0 .. 5).list, @five, :n(300))).List.map(-> ($l, $k, $v) { ($l, $k % $l.elems, $v) }).List;       # a list, an index in it, values
sub keyed(@l) { my %h = @l.kv.map(-> $i, $v { "k$i" => $v }); %h }
sub with-at(@l, $i, $v) { my @c = @l.list; @c[$i] = $v; @c }                # a copy with one element changed

# Loosened. After each of these the variable keeps its value, and neither side sees the other.
sub apart(@a, $i, $var is rw, $v, $w) { my $kept = $var; $var = $v; my $other = @a[$i]; my $first = !($other === $v) || $other === $kept || $v === $kept; @a[$i] = $w; $var === $v && @a[$i] === $w && !(@a[$i] =:= $var) }
my %loosen-array =
    ':delete'         => -> @a, $i, @l { @a[$i]:delete; my @want = @l.list; @want[$i]:delete; alike(@a, @want) },
    'an empty list'   => -> @a, $i, @l { @a = (); equal(+@a, 0) },
    'splice'          => -> @a, $i, @l { @a.splice($i, 1, ()); alike(@a, [|@l.head($i), |@l.skip($i + 1)]) },
    'sub splice'      => -> @a, $i, @l { splice @a, $i, 1, (); alike(@a, [|@l.head($i), |@l.skip($i + 1)]) },
    'another binding' => -> @a, $i, @l { my $else = 'else'; @a[$i] := $else; @a[$i] === 'else' };
law 'a variable bound into an array is let go by delete, by emptying, by splice and by another binding', pairs-of(@at, %loosen-array.keys.sort.List), -> ($l, $i, $v), $how { my @a = $l.list; my $var = $v[0]; @a[$i] := $var; $var = $v[1];
    my $tied = @a[$i] === $v[1] && @a[$i] =:= $var; my @now = $l.list; @now[$i] = $v[1]; my $left = %loosen-array{$how}(@a, $i, @now); my $kept = $var === $v[1]; ('tied' => $tied, 'what is left' => $left, 'kept' => $kept, 'apart' => apart(@a, $i, $var, $v[2], $v[3])) };
law 'binding the array to another one leaves the variable with the old one', pairs-of(@at, @l), -> ($l, $i, $v), $m { my @a = $l.list; my $var = $v[0]; @a[$i] := $var; my @old := @a; my @other = $m.list; @a := @other; my $same = alike(@a, [$m.list]); $var = $v[1]; my $still = alike(@a, [$m.list]); @a[$i] = $v[2];
    $same && $still && $var === $v[1] && @old[$i] === $v[1] && @other[$i] === $v[2] };
my %loosen-hash =
    ':delete'         => -> %h, $k, %l { %h{$k}:delete; my %want = %l; %want{$k}:delete; alike(%h, %want) },
    'an empty list'   => -> %h, $k, %l { %h = (); equal(+%h, 0) },
    'another binding' => -> %h, $k, %l { my $else = 'else'; %h{$k} := $else; %h{$k} === 'else' && equal(+%h, +%l) };
law 'a variable bound into a hash is let go by delete, by emptying and by another binding', pairs-of(@at, %loosen-hash.keys.sort.List), -> ($l, $i, $v), $how { my $k = "k$i"; my %h = keyed($l); my $var = $v[0]; %h{$k} := $var; $var = $v[1]; my $tied = %h{$k} === $v[1] && %h{$k} =:= $var; my %now = keyed(with-at($l, $i, $v[1]));
    my $left = %loosen-hash{$how}(%h, $k, %now); my $kept = $var === $v[1]; $var = $v[2]; %h{$k} = $v[3]; ('tied' => $tied, 'what is left' => $left, 'kept' => $kept, 'apart' => $var === $v[2] && %h{$k} === $v[3] && !(%h{$k} =:= $var)) };
law 'binding the hash to another one leaves the variable with the old one', pairs-of(@at, @l), -> ($l, $i, $v), $m { my $k = "k$i"; my %h = keyed($l); my $var = $v[0]; %h{$k} := $var; my %old := %h; my %other = keyed($m); %h := %other; $var = $v[1]; my $same = alike(%h, keyed($m)); %h{$k} = $v[2]; $same && $var === $v[1] && %old{$k} === $v[1] && %other{$k} === $v[2] };
law 'a copy has containers of its own, a second name has the same ones', @at, -> $l, $i, $v { my $k = "k$i"; my @a = $l.list; my %h = keyed($l); my $var = $v[0]; my $val = $v[0]; @a[$i] := $var; %h{$k} := $val; my @copy = @a; my @name := @a; my %copy = %h; my %name := %h; $var = $v[1]; $val = $v[1];
    my @old = with-at($l, $i, $v[0]); my @new = with-at($l, $i, $v[1]); ('array' => alike(@a, @new), 'its copy' => alike(@copy, @old), 'its name' => alike(@name, @new), 'hash' => alike(%h, keyed(@new)), 'its copy ' => alike(%copy, keyed(@old)), 'its name ' => alike(%name, keyed(@new))) };

# Kept.
law 'an array with a bound element given to a sub: the sub writes into the variable, but a slurpy gets a copy', @at, -> $l, $i, $v { my @new = with-at($l, $i, $v[1]); my %by = '@' => sub (@p) { @p[$i] = $v[1] }, 'Array' => sub (Array $p) { $p[$i] = $v[1] }, '$' => sub ($p) { $p[$i] = $v[1] };
    |%by.keys.sort.map(-> $how { my @a = $l.list; my $var = $v[0]; @a[$i] := $var; %by{$how}(@a); $how => $var === $v[1] && alike(@a, @new) }),
    '*@' => do { my @a = $l.list; my $var = $v[0]; @a[$i] := $var; (sub (*@p) { @p.push: 'new'; @p[$i] = $v[1] })(@a); $var === $v[0] && alike(@a, with-at($l, $i, $v[0])) } };
law 'a hash with a bound value given to a sub: the sub writes into the variable', @at, -> $l, $i, $v { my $k = "k$i"; my %new = keyed(with-at($l, $i, $v[1])); my %by = '%' => sub (%p) { %p{$k} = $v[1] }, 'Hash' => sub (Hash $p) { $p{$k} = $v[1] };
    %by.keys.sort.map(-> $how { my %h = keyed($l); my $var = $v[0]; %h{$k} := $var; %by{$how}(%h); $how => $var === $v[1] && alike(%h, %new) }).List };
law '@a bound to a scalar with an array in it is that array, and %h that hash', @at, -> $l, $i, $v { my $k = "k$i"; my $array = [$l.list]; my @a := $array; my $hash = keyed($l); my %h := $hash; my $sizes = equal(+@a, +$l) && equal(+%h, +$l); @a[$i] = $v[0]; %h{$k} = $v[0]; my @new = with-at($l, $i, $v[0]);
    $sizes && alike($array<>, @new) && alike(@a, @new) && alike($hash<>, keyed(@new)) && alike(%h, keyed(@new)) };
law 'a parameter bound to an outer variable: read-only, it is cut off from the argument and cannot be written; is rw, it is the argument', @five, -> $v { my ($ro, $rw); my &bind-ro = sub ($p) { $ro := $p }; my &bind-rw = sub ($p is rw) { $rw := $p }; my $a = $v[0]; my $b = $v[0]; bind-ro($a); bind-rw($b);
    my $first = $ro === $v[0] && $rw === $v[0]; $a = $v[1]; $b = $v[1]; my $second = $ro === $v[0] && $rw === $v[1]; my $refused = throws-a({ $ro = $v[2] }, X::AdHoc); $rw = $v[2]; ('bound' => $first, 'argument changed' => $second, 'refused' => $refused, 'ro' => $ro === $v[0] && $a === $v[1], 'rw' => $rw === $v[2] && $b === $v[2]) };
law 'binding a name to itself changes nothing, and a sub that binds an outer name to a value leaves the argument alone', @five, -> $v { my $a := $v[0]; $a := $a; my $b = $v[1]; $b := $b; my $kept = $b === $v[1]; $b = $v[2]; my $c = $v[3]; my $d := $c; (sub ($p) { $c := $v[4] })($c); $a === $v[0] && $kept && $b === $v[2] && $d === $v[3] && $c === $v[4] };
law 'a dynamic variable bound to another is seen through CALLER', @five, -> $v { my sub seen { ($CALLER::p, $CALLER::q) }; my sub caller { my $p is dynamic = $v[0]; my $q is dynamic := $p; my @first = seen(); $p = $v[1]; (|@first, |seen()) }; my @s = caller(); @s[0] === $v[0] && @s[1] === $v[0] && @s[2] === $v[1] && @s[3] === $v[1] };
law 'a class can bind its own lexical or package variable to a variable outside it', @five, -> $v { my $var = $v[0];
    my class WithMy  { my  $x; method tie($v is rw) { $x := $v }; method get { $x }; method set($n) { $x = $n } }
    my class WithOur { our $x; method tie($v is rw) { $x := $v }; method get { $x }; method set($n) { $x = $n } }
    (WithMy, WithOur).map(-> $c { $var = $v[0]; $c.tie($var); my $a = $c.get; $var = $v[1]; my $b = $c.get; $c.set($v[2]); $c.^name => $a === $v[0] && $b === $v[1] && $var === $v[2] }).List };
law 'a block bound to an &name is called like a sub', pairs-of((-9 .. 9).list, (-9 .. 9).list), -> $n, $m { my &zero := { $n }; my &add := { $^a + $n }; my &two := { $^a * $n + $^b }; my &arrow := -> $p, :$q = 1 { $p - $q };
    same(zero, $n) && same(zero(), $n) && same(add($m), $m + $n) && same((add $m), $m + $n) && same(two($m, 3), $m * $n + 3) && same((two 3, $m), 3 * $n + $m) && same(arrow($m, :q(2)), $m - 2) };
law 'nothing can be bound to a literal, at compile time', <0 42 1.5 1e0 'a' "b" True 1i (1+2) -1>.List, -> $lit { throws-a({ EVAL "sub never \{ $lit := 1 \}" }, X::Bind) };

# Deep in a structure. The same paths are used for reading and for binding.
my $inner;
sub inner-hash() is raw { $inner }
sub build($v) { $inner = { ignored => 23, subkey => ['ignored', $v] }; ['ignored', { key => { ignored => 23, subkey => ['ignored', $v] }, call => &inner-hash, ignored => 19 }] }
my %paths =
    'plain' => ({ $^s[1]<key><subkey>[1] }, -> $s, $x is rw { $s[1]<key><subkey>[1] := $x }, -> $s, $v { $s[1]<key><subkey>[1] = $v }, { $^s[1]<key><subkey>:delete }),
    'a sub' => ({ $^s[1]<call>()<subkey>[1] }, -> $s, $x is rw { $s[1]<call>()<subkey>[1] := $x }, -> $s, $v { $s[1]<call>()<subkey>[1] = $v }, { inner-hash()<subkey>:delete });
law 'a name bound to an element deep in a structure, also through an is raw sub, is that element', pairs-of(@five, ('plain', 'a sub')), -> $v, $path { my ($read, $bind, $write, $cut) = %paths{$path}.list; my $s = build($v[0]); my $e := $path eq 'plain' ?? $s[1]<key><subkey>[1] !! $s[1]<call>()<subkey>[1];
    my $first = $e === $v[0]; $write($s, $v[1]); my $second = $e === $v[1]; $e = $v[2]; my $third = $read($s) === $v[2]; $e := $v[3]; ('bound' => $first, 'written below' => $second, 'written by name' => $third, 'rebound' => $e === $v[3] && $read($s) === $v[2]) };
law 'an element deep in a structure, also through an is raw sub, can be bound to a variable', pairs-of(@five, ('plain', 'a sub')), -> $v, $path { my ($read, $bind, $write, $cut) = %paths{$path}.list; my $s = build('old'); my $e = $v[0]; $bind($s, $e);
    my $first = $read($s) === $v[0] && $e === $v[0]; $write($s, $v[1]); my $second = $e === $v[1]; $e = $v[2]; ('bound' => $first, 'written below' => $second, 'written by name' => $read($s) === $v[2]) };
law 'when a part of the structure is replaced, what was bound to an element in it lives on', pairs-of(@five, <name element>), -> $v, $side { my $s = build($v[0]); my $e = $v[0]; if $side eq 'name' { $e := $s[1]<key><subkey>[1] } else { $s[1]<key><subkey>[1] := $e };
    $s[1]<key><subkey>[1] = $v[1]; my $tied = $e === $v[1]; $s[1] = 'foo'; my $kept = $s[1] eq 'foo' && $e === $v[1]; $e = $v[2]; ('tied' => $tied, 'kept' => $kept, 'apart' => $e === $v[2] && $s[1] eq 'foo') };
law 'an element can be bound to an element of another structure, and the part is shared', @five, -> $v { my $foo = build($v[0]); my $bar = build($v[1]); $bar[1]<key><subkey> := $foo[1]<key>; my $first = $bar[1]<key><subkey><subkey>[1] === $v[0]; $foo[1]<key><subkey>[1] = $v[2]; my $second = $bar[1]<key><subkey><subkey>[1] === $v[2]; $bar[1]<key><subkey><subkey>[1] = $v[3];
    $first && $second && $foo[1]<key><subkey>[1] === $v[3] && $bar[1]<key><ignored> == 23 };
law 'an element bound to a part of its own structure goes round and round', @five, -> $v { my $s = build($v[0]); $s[1]<key><foo> = $v[0]; $s[1]<key><subkey>[1] := $s[1]<key>; my $first = $s[1]<key><subkey>[1]<foo> === $v[0] && $s[1]<key><subkey>[1]<subkey>[1]<foo> === $v[0]; $s[1]<key><subkey>[1]<foo> = $v[1]; my $second = $s[1]<key><foo> === $v[1];
    $s[1]<key><foo> = $v[2]; my $third = $s[1]<key><subkey>[1]<foo> === $v[2]; $s[1]<key><subkey>[1] = 23; ('read' => $first, 'written inside' => $second, 'written outside' => $third, 'replaced' => $s[1]<key> === 23) };

done-laws;
