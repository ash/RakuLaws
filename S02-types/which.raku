# Laws behind roast/S02-types/WHICH.t, stash.t, resolved-in-setting.t and unicode.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

my @names = <Any Array Attribute Backtrace Bag BagHash Blob Block Bool Buf Capture Code Complex Cool Date DateTime Duration Exception Failure FatRat Grammar Hash
    Instant Int IntStr IO::Path IO::Handle Junction List Map Match Method Mix MixHash Mu Num NumStr Pair Parameter Proc Promise Range Rat RatStr Regex Routine
    Scalar Seq Set SetHash Signature Slip Stash Str Sub Submethod Supply Version Whatever WhateverCode ObjAt Channel Lock Thread ComplexStr Numeric Real Stringy Positional
    Associative Callable Iterable X::AdHoc X::TypeCheck X::Numeric::DivideByZero X::Str::Numeric X::OutOfRange X::Multi::NoMatch X::Method::NotFound>;
my @values = flat ints(:n(30)), rats(:n(20)), finite-nums(:n(20)), strings(:n(30)), True, False, NaN, Inf, 1+2i, 1 => 2, v1.2, set(1, 2), bag(1, 1);

# Type objects.
law 'the WHICH of a type object is an ObjAt, and its raku is its name', @names, -> $name { my \t = ::($name);
    ('ObjAt' => t.WHICH ~~ ObjAt:D, 'raku' => same-str(t.raku, $name), 'gist' => same-str(t.gist, '(' ~ $name.split('::').tail ~ ')'), 'name' => same-str(t.^name, $name),
     'stable' => t.WHICH === t.WHICH, 'undefined' => !t.defined, '===' => t === t) };
law 'two different types have different WHICHes',     pairs-of(@names, @names, :n(500)), -> $a, $b { (::($a).WHICH === ::($b).WHICH) === ($a eq $b) && (::($a) === ::($b)) === ($a eq $b) };

# Values.
law 'the WHICH of a value is an ObjAt that names its type', @values, -> $v { $v.WHICH ~~ ObjAt:D && $v.WHICH.Str.starts-with($v.^name) && $v.WHICH === $v.WHICH };
law 'a === b iff a.WHICH === b.WHICH',                pairs-of(@values, @values, :n(500)), -> $a, $b { ($a === $b) === ($a.WHICH === $b.WHICH) && ($a.WHICH eq $b.WHICH) === ($a === $b) };
law 'equal values built separately have the same WHICH', pairs-of(ints(:n(40)), strings(:n(40))), -> $n, $s {
    ($n + 0).WHICH === $n.WHICH && ($s ~ '').WHICH === $s.WHICH && ($n / 3).WHICH === ($n / 3).WHICH && ($n => $s).WHICH !=== ($n => $s).WHICH || ($n => $s) === ($n => $s) };
law 'a number and its string, and 1 and 1.0 and 1e0, are all different', small-ints(:max(20)), -> $n { ($n, ~$n, $n + 0.0, $n.Num, $n + 0i).map(*.WHICH.Str).unique.elems == 5 };
law 'every object has its own WHICH; a clone has another', (1 .. 40).list, -> $n { my class Thing { has $.n }; my ($a, $b) = Thing.new(:$n), Thing.new(:$n);
    $a.WHICH ~~ ObjAt && $a.WHICH !=== $b.WHICH && $a.WHICH === $a.WHICH && $a.clone.WHICH !=== $a.WHICH && Thing.WHICH !=== $a.WHICH && !($a === $b) && $a === $a };
law 'arrays and hashes are objects: equal contents, different WHICH', int-lists(:n(40)), -> $l { my @a = $l.list; my @b = $l.list; @a.WHICH !=== @b.WHICH && @a.WHICH === @a.WHICH && !(@a === @b) && @a eqv @b };
law 'ObjAt.raku round trips, and differs when the objects do', pairs-of(@values, @values, :n(300)), -> $a, $b { EVAL($a.WHICH.raku) === $a.WHICH && ($a.WHICH.raku eq $b.WHICH.raku) === ($a === $b) };
law 'a mixin or a clone still has a WHICH',           (Method, Sub, Block, Code, Whatever, Int, Str), -> \t { (t but True).WHICH ~~ ObjAt && Bag.new.clone.WHICH.defined };

# Stash (stash.t) and names resolved in the setting (resolved-in-setting.t).
package Shelf { our $book = 1; our sub read { 'read' }; our @pages = 1, 2; my $hidden = 0; class Cover { } }
law 'a package\'s Stash holds what is our, by name with sigil', <$book &read @pages Cover>, -> $name { Shelf::.WHAT === Stash && (Shelf::{$name}:exists) && Shelf::.keys.grep($name).elems == 1 && !(Shelf::{'$hidden'}:exists)
    && Shelf.WHO =:= Shelf:: && Stash.new ~~ Stash:D && Stash ~~ Hash };
law 'a name looked up through the Stash or by ::() is the thing itself', [1], -> $ { Shelf::<$book> == 1 && Shelf::<&read>() eq 'read' && ::('Shelf::Cover') === Shelf::Cover && @Shelf::pages.elems == 2 && Shelf::<@pages>.elems == 2
    && $Shelf::book == 1 && do { $Shelf::book = 5; my $seen = Shelf::<$book>; $Shelf::book = 1; $seen == 5 } };
law 'a Stash can be given a new symbol at run time',  words-domain(:n(30)), -> $w { my $key = '$' ~ $w; Shelf::{$key} = $w.chars; my $ok = Shelf::{$key} == $w.chars && (Shelf::{$key}:exists); Shelf::{$key}:delete; $ok && !(Shelf::{$key}:exists) };
law 'shadowing a core type name does not break the syntax that uses it', <Parameter Signature Code Block Routine Sub Method Regex Int Str Array Hash Pair Range List>, -> $name {
    EVAL("my class $name \{ \}; my \$b = -> \$x \{ \$x + 1 \}; sub f(\$x) \{ \$x * 2 \}; my \@a = 1, 2; my \%h = a => 1; (\$b(1), f(2), class \{ method m(\$x) \{ \$x \} \}.m(5), ~('abc' ~~ /\\w/), +\@a, +\%h, (1..3).elems, (a => 1).key)")
        eqv (2, 4, 5, 'a', 2, 1, 3, 'a') };

# Characters and code points (unicode.t).
my @marks = "\x[301]", "\x[323]", "\x[308]", "\x[300]";
law 'chars counts graphemes, codes counts code points: codes >= chars', strings, -> $s { $s.codes >= $s.chars && equal($s.codes, $s.ords.elems) && equal($s.chars, $s.comb.elems) && equal($s.NFC.elems, $s.codes) };
law 'a base letter with combining marks is one character', pairs-of(('a' .. 'z').list, lists-of(@marks, :n(40), :max(3)).grep(*.elems)), -> $c, $m { my $s = $c ~ $m.join;
    equal($s.chars, 1) && $s.NFD.elems == 1 + $m.elems && $s.codes <= 1 + $m.elems && equal(($s x 3).chars, 3) && same-str($s.NFD.Str, $s) };
law 'CRLF is one character of two code points',       (0 .. 8).list, -> $n { my $s = "ab\r\n" x $n; equal($s.chars, 3 * $n) && equal($s.codes, 4 * $n) && equal("\r\n".chars, 1) && equal("\n\r".chars, 2) };
law 'composed and decomposed spellings are the same string', pairs-of(<a e i o u A E O U n c>, @marks), -> $c, $m { my $s = $c ~ $m; ($s eq $s.NFC.Str) && ($s eq $s.NFD.Str) && $s.NFC.Str.WHICH === $s.WHICH && ($s.NFD.elems >= $s.NFC.elems) };

table 'which', (1, '1', 1.0, 1e0, 1+0i, True, <1>, <1.0>, 'a', (1 => 2), v1, Int, Str, Any, Mu, Nil, NaN, -0e0, 0e0, 1/3, set(1), bag(1), (1,2).Set, mix(1)), -> $v { $v.WHICH.Str };

done-laws;
