# Laws behind roast/S02-types/array-shapes.t, multi_dimensional_array.t and mixed_multi_dimensional.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @dims  = (1 .. 5).list;
my @rc    = pairs-of(@dims, @dims, :n(60));
my @rcd   = triples-of((1 .. 3).list, (1 .. 3).list, (1 .. 4).list, :n(40));

# One fixed dimension.
law 'a shaped array has its shape and that many elements, all undefined at first', @dims, -> $n { my @a[$n];
    alike(@a.shape, ($n,)) && equal(@a.elems, $n) && so(@a.map({ !.defined }).all) && @a ~~ Array && @a ~~ Positional };
law 'an index inside the shape works, one outside throws', pairs-of(@dims, (-2 .. 7).list), -> $n, $i { my @a[$n];
    ?(try { @a[$i] = 1; 1 }) === (0 <= $i < $n) && ?(try { my $x = @a[$i]; 1 }) === (0 <= $i < $n) };
law 'a shaped array cannot grow or shrink',          @dims, -> $n { my @a[$n] = ^$n;
    !(try { @a.push(1); 1 }) && !(try { @a.pop; 1 }) && !(try { @a.shift; 1 }) && !(try { @a.unshift(1); 1 }) && !(try { @a.splice(0, 1); 1 }) && !(try { @a.append(1); 1 }) && equal(@a.elems, $n) };
law 'assigning exactly the shape fills it; too many is refused', pairs-of(@dims, (0 .. 7).list), -> $n, $k { my @a[$n];
    ?(try { @a = ^$k; 1 }) === ($k <= $n) && ($k > $n || alike(@a[^$k].List, (^$k).List)) };
law 'a shaped array lists, maps, sorts and joins as a plain one', @dims, -> $n { my @a[$n] = (1 .. $n).reverse; my @plain = (1 .. $n).reverse;
    alike(@a.List, @plain.List) && alike(@a.sort.List, @plain.sort.List) && alike(@a.map(* * 2).List, @plain.map(* * 2).List) && same-str(@a.join(','), @plain.join(',')) && equal(@a.sum, @plain.sum)
    && alike(@a.reverse.List, @plain.reverse.List) && same-str(@a.gist, @plain.gist) };
law 'my @a[*] has no fixed size',                     (0 .. 30).list, -> $n { my @a[*]; @a[$n] = 1; equal(@a.elems, $n + 1) && ?(try { @a.push(2); 1 }) };
law 'a typed shaped array checks its elements',       @dims, -> $n { my Int @a[$n] = ^$n; my @b[$n] of Int;
    @a[$n - 1] == $n - 1 && !(try { @a[0] = 'x'; 1 }) && ?(try { @a[0] = 7; 1 }) && @a.of === Int && !(try { @b[0] = 1.5; 1 }) };
law '.[n] and unspace before [ ] are subscripts, not shapes', (0 .. 10).list, -> $n { my @a; @a.[$n] = 1; equal(@a.elems, $n + 1) && alike(@a.shape, (*,)) };

# Several dimensions.
law 'a 2-D array has rows × columns elements, reached by [r; c]', @rc, -> $r, $c { my @a[$r; $c]; @a[$_ div $c; $_ mod $c] = $_ for ^($r * $c);
    alike(@a.shape, ($r, $c)) && equal(@a.elems, $r) && so((^$r X ^$c).map(-> ($i, $j) { @a[$i; $j] == $i * $c + $j }).all) };
law 'an index outside either dimension throws',       triples-of(@dims, @dims, (-1 .. 6).list), -> $r, $c, $i { my @a[$r; $c];
    ?(try { @a[$i; 0] = 1; 1 }) === (0 <= $i < $r) && ?(try { @a[0; $i] = 1; 1 }) === (0 <= $i < $c) };
law 'too few subscripts on a shaped array are refused for writing', @rc, -> $r, $c { my @a[$r; $c]; !(try { @a[0] = 1; 1 }) };
law 'keys of a 2-D array are the index tuples; values and flat are the cells', @rc, -> $r, $c { my @a[$r; $c]; @a[$_ div $c; $_ mod $c] = $_ for ^($r * $c);
    alike(@a.keys.List, (^$r X ^$c).List) && alike(@a.values.List, (^($r * $c)).List) && alike(@a.flat.List, (^($r * $c)).List) && equal(@a.kv.elems, 2 * $r * $c) && equal(@a.pairs.elems, $r * $c) };
law 'assigning a list of rows fills a 2-D array',     @rc, -> $r, $c { my @a[$r; $c] = (^$r).map({ my $i = $_; (^$c).map({ $i * 10 + $_ }).List });
    so((^$r X ^$c).map(-> ($i, $j) { @a[$i; $j] == $i * 10 + $j }).all) && equal(@a.values.elems, $r * $c) && equal(@a.elems, $r) };
law 'a 3-D array: shape, and each cell is its own',   @rcd, -> $r, $c, $d { my @a[$r; $c; $d]; my $n = 0; for ^$r X ^$c X ^$d -> ($i, $j, $k) { @a[$i; $j; $k] = $n++ };
    $n = 0; alike(@a.shape, ($r, $c, $d)) && so((^$r X ^$c X ^$d).map(-> ($i, $j, $k) { @a[$i; $j; $k] == $n++ }).all) };
law 'Array.new with :shape is the same thing',        @rc, -> $r, $c { my @a := Array.new(:shape($r, $c)); my @b[$r; $c]; @a[$r - 1; $c - 1] = 1;
    alike(@a.shape, @b.shape) && !(try { @a[$r; 0] = 1; 1 }) && @a[$r - 1; $c - 1] == 1 };
law ':exists and :delete on a cell',                  @rc, -> $r, $c { my @a[$r; $c]; my $before = @a[0; 0]:exists; @a[0; 0] = 5; my $after = @a[0; 0]:exists; my $gone = @a[0; 0]:delete;
    !$before && $after && $gone == 5 && !(@a[0; 0]:exists) };
law 'a native shaped array starts at zero and wraps like its type', @rc, -> $r, $c { my int @a[$r; $c]; my uint8 @b[$r; $c]; @b[0; 0] = 255; @b[0; 0]++;
    @a[$r - 1; $c - 1] == 0 && @b[0; 0] == 0 && alike(@a.shape, ($r, $c)) };

# Arrays of arrays, and [;] on them.
law 'on a plain array of arrays, [i; j] is [i][j]',   @rc, -> $r, $c { my @a = (^$r).map({ my $i = $_; [(^$c).map({ $i * 10 + $_ })] });
    so((^$r X ^$c).map(-> ($i, $j) { @a[$i; $j] === @a[$i][$j] && @a[$i][$j] == $i * 10 + $j }).all) && equal(@a.elems, $r) && equal(@a[0].elems, $c) };
law '[i; *] is a row and [*; j] a column',            @rc, -> $r, $c { my @a = (^$r).map({ my $i = $_; [(^$c).map({ $i * 10 + $_ })] });
    alike(@a[0; *].List, @a[0].List) && alike(@a[*; 0].List, (^$r).map(* * 10).List) && equal(@a[*; *].elems, $r * $c) && alike(@a[^$r; 0].List, @a[*; 0].List) };
law 'writing [i; j] on an empty array makes the rows', @rc, -> $r, $c { my @a; @a[$r; $c] = 1; equal(@a.elems, $r + 1) && @a[$r] ~~ Array && equal(@a[$r].elems, $c + 1) && @a[$r][$c] == 1 };
law 'arrays and hashes nest in any order',            pairs-of(@dims, words-domain(:n(20))), -> $i, $k { my %h; %h{$k}[$i]<x> = 1; my @a; @a[$i]{$k}[1] = 2; my $s; $s[$i]{$k} = 3;
    %h{$k} ~~ Array && %h{$k}[$i] ~~ Hash && %h{$k}[$i]<x> == 1 && equal(%h{$k}.elems, $i + 1) && @a[$i] ~~ Hash && @a[$i]{$k}[1] == 2 && $s ~~ Array && $s[$i]{$k} == 3 };
law 'a jagged array keeps each row\'s own length',    lists-of((0 .. 4).list, :n(60)), -> $lens { my @a = $lens.map({ [^$_] });
    alike(@a.map(*.elems).List, $lens.List) && equal(@a.map(*.elems).sum, $lens.sum) && equal(@a.elems, $lens.elems) };

table 'shaped-gist', ((1, 1), (2, 2), (2, 3), (3, 1)), -> $r, $c { my @a[$r; $c]; @a[0; 0] = 1; @a.gist ~ ' | ' ~ @a.raku ~ ' | ' ~ @a.elems };

done-laws;
