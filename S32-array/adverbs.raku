# Laws behind roast/S32-array/adverbs.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

# Whether the code throws, or returns a Failure of, the given exception type.
sub dies-with($type, &code) {
    my $ok = False;
    { my $r = code(); if $r ~~ Failure { $ok = $r.exception ~~ $type; $r.defined } ; CATCH { default { $ok = $_ ~~ $type } } }
    $ok
}

my @lists = lists-of(<a b c d e>);

# An array with an index that may be past its end, and with a few such indices.
my @one  = (^300).map({ my $l = one-of(@lists); ($l, rnd($l.elems + 3)) });
my @many = (^300).map({ my $l = one-of(@lists); ($l, [ (^rnd(6)).map({ rnd($l.elems + 3) }) ]) });

# ---- one element ----

law 'the adverbs on an element that exists or not', @one, -> $l, $i { my @a = @$l; my $e = $i < @a.elems; my $v = @a[$i];
    ('k'  => alike(@a[$i]:k,  $e ?? $i !! ()),         '!k'  => alike(@a[$i]:!k,  $i),
     'v'  => alike(@a[$i]:v,  $e ?? $v !! ()),         '!v'  => alike(@a[$i]:!v,  $v),
     'kv' => alike(@a[$i]:kv, $e ?? ($i, $v) !! ()),   '!kv' => alike(@a[$i]:!kv, ($i, $v)),
     'p'  => alike(@a[$i]:p,  $e ?? ($i => $v) !! ()), '!p'  => alike(@a[$i]:!p,  ($i => $v))) };
law 'an adverb takes its truth as an argument',     @one, -> $l, $i { my @a = @$l; my $ok = True; my $no = False;
    ('k'  => alike(@a[$i]:k($ok),  @a[$i]:k)  && alike(@a[$i]:k($no),  @a[$i]:!k),
     'v'  => alike(@a[$i]:v($ok),  @a[$i]:v)  && alike(@a[$i]:v($no),  @a[$i]:!v),
     'kv' => alike(@a[$i]:kv($ok), @a[$i]:kv) && alike(@a[$i]:kv($no), @a[$i]:!kv),
     'p'  => alike(@a[$i]:p($ok),  @a[$i]:p)  && alike(@a[$i]:p($no),  @a[$i]:!p)) };
law ':kv and :p are made of :k and :v',             @one, -> $l, $i { my @a = @$l;
    ('kv' => alike(@a[$i]:!kv, (@a[$i]:!k, @a[$i]:!v)), 'p' => alike(@a[$i]:!p, (@a[$i]:!k) => (@a[$i]:!v))) };
law 'the adverbs do not create the element',        @one, -> $l, $i { my @a = @$l;
    @a[$i]:k; @a[$i]:!k; @a[$i]:v; @a[$i]:!v; @a[$i]:kv; @a[$i]:!kv; @a[$i]:p; @a[$i]:!p; alike(@a, [@$l]) };

# ---- slices ----

law 'a slice with an adverb keeps the indices that exist', @many, -> $l, $idx { my @a = @$l; my @i = @$idx; my @e = @i.grep(* < @a.elems);
    ('k'  => alike((@a[@i]:k).List,  @e.List),
     'v'  => alike((@a[@i]:v).List,  @e.map({ @a[$_] }).List),
     'kv' => alike((@a[@i]:kv).List, @e.map({ |($_, @a[$_]) }).List),
     'p'  => alike((@a[@i]:p).List,  @e.map({ $_ => @a[$_] }).List)) };
law 'a slice with a negated adverb keeps every index',     @many, -> $l, $idx { my @a = @$l; my @i = @$idx;
    ('!k'  => alike((@a[@i]:!k).List,  @i.List),
     '!v'  => alike((@a[@i]:!v).List,  @i.map({ @a[$_] }).List),
     '!kv' => alike((@a[@i]:!kv).List, @i.map({ |($_, @a[$_]) }).List),
     '!p'  => alike((@a[@i]:!p).List,  @i.map({ $_ => @a[$_] }).List)) };
law 'a slice with an adverb is the elements with that adverb, flattened', @many, -> $l, $idx { my @a = @$l; my @i = @$idx;
    ('k'  => alike((@a[@i]:k).List,  @i.map({ |(@a[$_]:k).List }).List),
     'v'  => alike((@a[@i]:v).List,  @i.map({ |(@a[$_]:v).List }).List),
     'kv' => alike((@a[@i]:kv).List, @i.map({ |(@a[$_]:kv).List }).List),
     'p'  => alike((@a[@i]:p).List,  @i.map({ |(@a[$_]:p).List }).List)) };
law 'a slice without an adverb is its :!v',                @many, -> $l, $idx { my @a = @$l; my @i = @$idx; alike(@a[@i].List, (@a[@i]:!v).List) };
law 'a one-index slice is a list, also where the element is not', @one, -> $l, $i { my @a = @$l; my @i = $i,; my $e = $i < @a.elems;
    ('k' => alike((@a[@i]:k).List, $e ?? ($i,) !! ()), 'kv' => alike((@a[@i]:kv).List, $e ?? ($i, @a[$i]) !! ()),
     'p' => alike((@a[@i]:p).List, $e ?? ($i => @a[$i],) !! ()), 'v' => alike((@a[@i]:v).List, $e ?? (@a[$i],) !! ())) };
law 'the whole array: [*] and the zen slice with adverbs',  @lists, -> $l { my @a = @$l;
    ('*:k' => alike((@a[*]:k).List, @a.keys.List), '*:v' => alike((@a[*]:v).List, @a.List), '*:kv' => alike((@a[*]:kv).List, @a.kv.List),
     '*:p' => alike((@a[*]:p).List, @a.pairs.List), 'zen:k' => alike((@a[]:k).List, @a.keys.List), 'zen:kv' => alike((@a[]:kv).List, @a.kv.List),
     'zen:p' => alike((@a[]:p).List, @a.pairs.List), 'zen:v' => alike((@a[]:v).List, @a.List)) };
law 'a range slice with adverbs is the slice of its indices', @many, -> $l, $idx { my @a = @$l; my $to = $idx.elems;
    ('k' => alike((@a[0 .. $to]:k).List, (@a[(0 .. $to).list]:k).List), 'kv' => alike((@a[0 .. $to]:kv).List, (@a[(0 .. $to).list]:kv).List),
     'p' => alike((@a[0 ..^ $to]:p).List, (@a[(0 ..^ $to).list]:p).List), 'v' => alike((@a[0 .. $to]:v).List, (@a[(0 .. $to).list]:v).List)) };

# ---- a typed array ----

law 'a typed array gives its type where the element is not', @one, -> $l, $i { my Str @a = @$l; my $e = $i < @a.elems; my $v = $e ?? @a[$i] !! Str;
    ('!v' => alike(@a[$i]:!v, $v), '!kv' => alike(@a[$i]:!kv, ($i, $v)), '!p' => alike(@a[$i]:!p, ($i => $v)),
     'k' => alike(@a[$i]:k, $e ?? $i !! ()), 'v' => alike(@a[$i]:v, $e ?? $v !! ())) };

# ---- adverbs that do not go together ----

my @kinds = <k v kv p>;
my @clashes = (@kinds X @kinds).grep(-> ($x, $y) { $x ne $y }).map(-> ($x, $y) { "$x:$y" }).list;
law 'two of :k, :v, :kv and :p together throw X::Adverb', @clashes, -> $pair { my @a = <a b c d>; my @i = 1, 2;
    ('element' => dies-with(X::Adverb, { EVAL "\@a[1]:$pair" }), 'slice' => dies-with(X::Adverb, { EVAL "\@a[\@i]:$pair" })) };
law 'an unknown adverb throws', <zorp kabam zip>, -> $name { my @a = <a b c d>; my @i = 1, 2;
    ('element' => dies-with(Exception, { EVAL "\@a[1]:$name" }), 'slice' => dies-with(Exception, { EVAL "\@a[\@i]:$name" })) };

done-laws;
