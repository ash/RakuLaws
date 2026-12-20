# Laws behind roast/S06-multi/unpackability.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @lists = int-lists;

my multi size([])                { 'none' }
my multi size([$a])              { "one $a" }
my multi size([$a, $b])          { "two $a $b" }
my multi size([$a, $b, $c])      { "three $a $b $c" }
my multi size(@all)              { "many {+@all}" }
my multi whole-first(@all)       { "whole @all[]" }
my multi whole-first([])         { 'empty ' ~ [] }
law 'dispatch on how many elements an array unpacks into', @lists, -> @l {
    my $want = @l.elems > 3 ?? "many {+@l}" !! (<none one two three>[+@l], |@l).join(' ');
    ('array' => same-str(size(@l), $want), 'list' => same-str(size(@l.List), $want), 'the one for any array declared first' => same-str(whole-first(@l), @l.elems ?? 'whole ' ~ @l.join(' ') !! 'empty ') && same-str(whole-first([]), 'empty ')) };
law 'sum by taking an array apart into head and tail', @lists, -> @l {
    my multi total([])          { 0 }
    my multi total([$h, *@t])   { $h + total(@t) }
    equal(total(@l), @l.sum) };
law 'merge sort by unpacking', pairs-of(@lists, @lists, :n(60)), -> @a, @b {
    my multi merge([], @y) { @y.List }
    my multi merge(@x, []) { @x.List }
    my multi merge([$x, *@xs], [$y, *@ys]) { $x <= $y ?? ($x, |merge(@xs, [$y, |@ys])) !! ($y, |merge([$x, |@xs], @ys)) }
    alike(merge([@a.sort], [@b.sort]).List, (|@a, |@b).sort.List) };
law 'optional parts of an unpacked array', @lists, -> @l {
    my multi f([$a, $b?]) { $a ~ '|' ~ ($b // 'none') }
    my multi f(@)         { 'other' }
    same-str(f(@l), @l.elems == 1 ?? "@l[0]|none" !! @l.elems == 2 ?? @l.join('|') !! 'other') };
law 'types and literals inside the unpacked array', @lists.grep(*.elems).list, -> @l {
    my multi f([0, *@])          { 'zero' }
    my multi f([Int $x, *@])     { "Int $x" }
    my multi f([Str $x, *@])     { "Str $x" }
    ('Int' => same-str(f(@l), @l[0] == 0 ?? 'zero' !! "Int @l[0]"), 'Str' => same-str(f(@l.map(~*).List), "Str @l[0]")) };
law 'a hash unpacks by its keys', pairs-of(small-ints, (^4).list, :n(60)), -> $v, $k {
    my multi area(% (:$side!))           { $side ** 2 }
    my multi area(% (:$width!, :$height!)) { $width * $height }
    my multi area(%)                   { 'unknown' }
    my %shape = ({ side => $v }, { width => $v, height => 3 }, { radius => $v }, {})[$k];
    same-str(~area(%shape), ~($v ** 2, $v * 3, 'unknown', 'unknown')[$k]) };
law 'callsame and nextcallee go on from a candidate that unpacks', @lists, -> @l {
    my multi f(@a)             { @a.join(',') }
    my multi f([$x, $y])       { 'two ' ~ callsame }
    my multi f([$x, $y, $z])   { my &next = nextcallee; 'three ' ~ next([$z, $y, $x]) }
    same-str(f(@l), @l.elems == 2 ?? 'two ' ~ @l.join(',') !! @l.elems == 3 ?? 'three ' ~ @l.reverse.join(',') !! @l.join(',')) };

done-laws;
