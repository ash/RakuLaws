# Laws behind roast/S02-literals/autoref.t
# (format.t is about the Format class of 6.e; types.t is error messages for undeclared and redeclared types.)
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @lists = flat int-lists(:n(60)), lists-of(words-domain(:n(30)), :n(40), :max(5));
my @two   = pairs-of(@lists, @lists, :n(150));
sub as-hash($l) { my %h = $l.kv.map(-> $i, $v { "k$i" => $v }); %h }

law 'an array assigned to a scalar is the same array, as one item', @lists, -> $l { my @a = $l.list; my $r = @a;
    ('str' => ~$r eq ~@a, 'elems' => +$r == +@a, 'same' => $r === @a, 'one item' => ($r,).elems == 1 && ($r, $r).elems == 2, 'writes through' => do { $r.push('x'); @a.elems == $l.elems + 1 }) };
law 'a hash assigned to a scalar is the same hash, as one item', @lists, -> $l { my %h = as-hash($l); my $r = %h;
    ('elems' => +$r == +%h, 'same' => $r === %h, 'values' => $r.values.sort eqv %h.values.sort, 'one item' => ($r,).elems == 1, 'writes through' => do { $r<new> = 1; %h<new>:exists }) };
law 'an array or hash assigned to an element stays whole', @two, -> $p, $q { my @a = $p.list; my %h = as-hash($q); my @other; my %other;
    @other[1] = @a; @other[2] = %h; %other<a> = @a; %other<h> = %h;
    ('array elems' => +@other == 3, 'in array' => +@other[1] == +@a && +@other[2] == +%h, 'hash elems' => +%other == 2, 'in hash' => +%other<a> == +@a && +%other<h> == +%h,
     'str' => ~@other[1] eq ~@a, 'same' => @other[1] === @a && %other<h> === %h) };
law 'an array or hash as the value of a pair stays whole', @two, -> $p, $q { my @a = $p.list; my %h = as-hash($q);
    ('=>' => (k => @a).value === @a, ':k()' => (:k(@a)).value === @a, 'hash =>' => (k => %h).value === %h, ':@a' => (:@a).value === @a && (:%h).value === %h,
     'literal' => +(k => [|$p]).value == +$p, 'key' => (@a => 1).key === @a, 'elems' => (k => @a).value.elems == +$p) };
law 'a literal [ ] or { } in a scalar is one item',     @lists, -> $l { my $a = [|$l]; my $h = { a => $l, b => 1 }; my @holder = $a, $h;
    +@holder == 2 && +@holder[0] == +$l && +@holder[1] == 2 && $a ~~ Array && $h ~~ Hash };
law 'an array in a list assignment flattens; a scalar holding one does not', @two, -> $p, $q { my @a = $p.list; my @b = $q.list; my $r = @b;
    my @flat = @a, @b; my @kept = @a, $r; my @both = |@a, |@b;
    ('two arrays' => +@flat == 2, 'array and item' => +@kept == 2, 'slips' => +@both == +@a + +@b, 'one array' => (my @one = @a).elems == +@a, 'one item' => (my @item = $r,).elems == 1) };
law 'a sub gets an array argument whole, a slip of it apart', @lists, -> $l { my @a = $l.list; my $r = @a; sub count(*@x) { +@x }; sub first-arg($x) { $x }; sub args(**@x) { +@x }
    ('whole' => first-arg(@a) === @a, 'slurpy flattens' => count(@a) == +@a, 'item not' => count($r) == 1, '**' => args(@a, @a) == 2, 'slip' => args(|@a) == +@a) };
law '@$r, $r[] and $r.list give the array back for flattening', @lists, -> $l { my $r = [|$l]; my @x = @$r; my @y = $r[]; my @z = $r.list; my @w = |$r;
    alike(@x, [|$l]) && alike(@y, [|$l]) && alike(@z, [|$l]) && alike(@w, [|$l]) };
law '%$r and $r{} give the hash back',                  @lists, -> $l { my $r = as-hash($l); my %x = %$r; my %y = $r{}; my %z = $r.hash; alike(%x, $r) && alike(%y, $r) && alike(%z, $r) };

done-laws;
