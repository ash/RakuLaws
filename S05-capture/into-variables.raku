# Laws behind roast/S05-capture/{alias,array-alias,hash,named}.t, S05-metachars/closure.t and S05-match/raku.t: a capture that
# goes to a variable of the program, $foo=(..) and @foo=(..)+, an assignment to $<name> in a pattern, and <Grammar::rule>.
# The programs are text, as an implementation without one form cannot compile the file.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

my @words = flat 'bc', 'xy', (^12).map({ (^(1 + rnd(6))).map({ <b c e f x y>[rnd(6)] }).join }).eager;
law '$foo=(...) puts what the group matched into $foo', @words, -> $w { alike(EVAL('my $foo; my $ok = ?("a{$w}d" ~~ m/a $foo=(<-[d]>+) d/); ($ok, ~$foo)'), (True, $w)) };
law '$foo=[<rule>] too, and the rule keeps its own name', @words, -> $w { alike(EVAL('my regex two { <-[d]>+ }; my $foo; my $ok = ?("a{$w}d" ~~ m/a $foo=[<two>] d/); ($ok, ~$/<two>, ~$foo)'), (True, $w, $w)) };
my @dna = flat 'GATTACA', 'A', (^12).map({ (^(1 + rnd(9))).map({ <A C G T>[rnd(4)] }).join }).eager;
law '@foo=(...)+ puts one element for every round into @foo, and nothing into $/', @dna, -> $s { alike(EVAL('my @bases; my $ok = ?($s ~~ m/^ @bases=(A|C|G|T)+ $/); ($ok, @bases.map(*.Str).List, %$/.elems)'), (True, $s.comb.List, 0)) };
law 'which can be used further on in the same pattern', @dna.grep(*.chars >= 2).List, -> $s { my $n = $s.chars div 2; my $set = $s.substr(0, $n).comb.Set; my $more = $s.substr($n).comb.toggle({ $_ (elem) $set }).join;
    alike(EVAL('my @bases; my $ok = ?($s ~~ m/^ @bases=(A|C|G|T) ** { $n } (@bases+)/); ($ok, @bases.map(*.Str).List, $ok ?? ~$0 !! "")'), $more ?? (True, $s.substr(0, $n).comb.List, $more) !! (False, (), '')) };
law '%<foo>=[<rule>] has no keys, as the brackets capture nothing, and the rule has its own', @words, -> $w { alike(EVAL('my regex two { <-[d]>+ }; my $ok = ?("a{$w}d" ~~ m/a %<foo>=[<two>] d/); ($ok, ~$/<two>, $/<foo>.keys.elems)'), (True, $w, 0)) };
law 'a block in a pattern can give a capture a name, or another value', @words, -> $w { ('name' => alike(EVAL('("a$w" ~~ m/a(.+){ $<caught> = $0 }/); (~$/, ~$<caught>)'), ("a$w", $w)), 'value' => alike(EVAL('("a$w" ~~ m/a(.+){ $0 = uc $0 }/); (~$/, ~$0)'), ("a$w", $w.uc))) };
law 'so it can say which alternative of a rule was taken', (<I II III IV 1 2 3 4>), -> $s { alike(EVAL('my regex roman { I | II | III | IV }; my regex arabic { 1 | 2 | 3 | 4 }; my regex number { [ $<numeral>=<&roman> { $<notation> = "roman" } | $<numeral>=<&arabic> { $<notation> = "arabic" } ] }; $s ~~ /^ <number> $/; (~$<number><numeral>, ~$<number><notation>)'), ($s, $s ~~ /\d/ ?? 'arabic' !! 'roman')) };
law '<G::rule> is the rule of the grammar G, and .raku of its match makes it again', ('say <OH HAI>', 'a', 'two words'), -> $s { my \m = EVAL 'my grammar LawsG { token TOP { <word>+ % " " { make ~$/ } }; token word { <-[\s]>+ } }; $s ~~ /<LawsG::TOP>/; $/'; ('type' => m ~~ Match, 'Str' => same-str(m, $s), 'raku' => (EVAL m.raku) eqv m) };

done-laws;
