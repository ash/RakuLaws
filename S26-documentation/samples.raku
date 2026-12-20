# Laws behind roast/S26-documentation: the Pod of Roast's own files (01-delimited.t to 15-numbered-alias.t), each block
# with everything that it becomes. The other files here make their own blocks; this one has the ones that Roast asks about.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

sub pod-of(Str $text) { EVAL "\n$text\n\$=pod" }
# A block as text. P is a paragraph, C I O # are code, input, output and a comment, T is a table; a block with a name is
# name[...], a formatting code X<...;meta>, and the parts of anything are divided by |. The options follow in braces.
sub value($v) { given $v { when Bool { ~$_ }; when Allomorph { .^name ~ ' ' ~ .Str }; when Str { "'$_'" }; when Numeric { .^name ~ ' ' ~ $_ }; when Map { .keys.sort.map(-> $k { "$k => {value($v{$k})}" }).join(', ') }; when Positional { .map(&value).join(', ') }; default { .raku } } }
sub options($b) { my %c = $b.config.grep(*.key ne 'header-row'); %c ?? '{' ~ %c.keys.sort.map(-> $k { ":$k\({$k eq 'numbered' && %c{$k} === 1 ?? 'True' !! value(%c{$k})})" }).join(' ') ~ '}' !! '' }
sub parts($b) { $b.contents.map(&tree).join('|') }
# The lines of a code block may be one string or several.
sub lines-of($b) { my $t = ''; my $str = True; for $b.contents { my $now = $_ ~~ Str; $t ~= '|' if $t && !($now && $str); $t ~= tree($_); $str = $now }; $t }
sub row($r) { $r.map(*.Str).join(' ¦ ') }
sub tree($b) {
    given $b {
        when Str                 { .subst("\r\n", "\n", :g).subst("\n", '⏎', :g) }
        when Pod::FormattingCode { .type ~ '<' ~ parts($_) ~ (.meta ?? ';' ~ .meta.join(',') !! '') ~ '>' }
        when Pod::Config         { "config {.type}" ~ options($_) }
        when Pod::Heading        { "head{.level}[{parts($_)}]" ~ options($_) }
        when Pod::Defn           { "defn <{.term}>[{parts($_)}]" ~ options($_) }
        when Pod::Item           { "item{.level}[{parts($_)}]" ~ options($_) }
        when Pod::Block::Table   { "T[{.headers ?? row(.headers) ~ ' === ' !! ''}{.contents.map(&row).join(' ¦¦ ')}]" ~ options($_) }
        when Pod::Block::Para    { "P({parts($_)})" ~ options($_) }
        when Pod::Block::Code    { "C({lines-of($_)})" ~ options($_) }
        when Pod::Block::Input   { "I({lines-of($_)})" ~ options($_) }
        when Pod::Block::Output  { "O({lines-of($_)})" ~ options($_) }
        when Pod::Block::Comment { "#({parts($_)})" ~ options($_) }
        when Pod::Block::Named   { "{.name}[{parts($_)}]" ~ options($_) }
        default                  { .^name }
    }
}
# Samples are written one after the other, each followed by a line >>>> with what it becomes.
sub samples($text) { my @l; my @s; for $text.lines { if .starts-with('>>>> ') { @s.push((@l.join("\n") ~ "\n", .substr(5)).List); @l = () } else { @l.push($_) } }; @s.List }
sub becomes($text, $want) { my $p = pod-of($text); ('one block' => equal($p.elems, 1), 'tree' => same-str(tree($p[0]), $want)) }

# roast/S26-documentation/01-delimited.t
law 'delimited blocks: their name, and the paragraphs and blocks in them', samples(Q:to/END-OF-SAMPLES/), -> $text, $want { becomes($text, $want) };
=begin foo
=end foo
>>>> foo[]
=begin foo
some text
=end foo
>>>> foo[P(some text)]
=begin foo
some
spaced   text
=end foo
>>>> foo[P(some spaced text)]
=begin foo
paragraph one

paragraph
two
=end foo
>>>> foo[P(paragraph one)|P(paragraph two)]
=begin something
    =begin somethingelse
    toot tooot!
    =end somethingelse
=end something
>>>> something[somethingelse[P(toot tooot!)]]
=begin foo
and so,  all  of  the  villages chased
Albi,   The   Racist  Dragon, into the
very   cold   and  very  scary    cave

and it was so cold and so scary in
there,  that  Albi  began  to  cry

    =begin bar
    Dragon Tears!
    =end bar

Which, as we all know...

    =begin bar
    Turn into Jelly Beans!
    =end bar
=end foo
>>>> foo[P(and so, all of the villages chased Albi, The Racist Dragon, into the very cold and very scary cave)|P(and it was so cold and so scary in there, that Albi began to cry)|bar[P(Dragon Tears!)]|P(Which, as we all know...)|bar[P(Turn into Jelly Beans!)]]
=begin pod

someone accidentally left a space
 
between these two paragraphs

=end pod
>>>> pod[P(someone accidentally left a space)|P(between these two paragraphs)]
=begin kwid

= DESCRIPTION
bla bla

foo
=end kwid
>>>> kwid[P(= DESCRIPTION bla bla)|P(foo)]
=begin more-discussion-needed

XXX: chop(@array) should return an array of chopped strings?
XXX: chop(%has)   should return a  hash  of chopped strings?

=end more-discussion-needed
>>>> more-discussion-needed[P(XXX: chop(@array) should return an array of chopped strings? XXX: chop(%has) should return a hash of chopped strings?)]
END-OF-SAMPLES

# roast/S26-documentation/02-paragraph.t
law 'paragraph blocks, alone and among the others', samples(Q:to/END-OF-SAMPLES/), -> $text, $want { becomes($text, $want) };
=for Foo
>>>> Foo[]
=for Foo
some text
>>>> Foo[P(some text)]
=for Foo
some
spaced   text
>>>> Foo[P(some spaced text)]
=begin pod

=for Got
Inside Got

    =for Bidden
    Inside Bidden

Outside blocks
=end pod
>>>> pod[Got[P(Inside Got)]|Bidden[P(Inside Bidden)]|P(Outside blocks)]
=begin pod
=begin One
One, delimited block
=end One
=for Two
Two, paragraph block
=for Three
Three, still a parablock

=begin Four
Four, another delimited one
=end Four
=end pod
>>>> pod[One[P(One, delimited block)]|Two[P(Two, paragraph block)]|Three[P(Three, still a parablock)]|Four[P(Four, another delimited one)]]
=begin Foo
and so,  all  of  the  villages chased
Albi,   The   Racist  Dragon, into the
very   cold   and  very  scary    cave

and it was so cold and so scary in
there,  that  Albi  began  to  cry

    =for Bar
    Dragon Tears!

Which, as we all know...

    =for Bar
    Turn into Jelly Beans!
=end Foo
>>>> Foo[P(and so, all of the villages chased Albi, The Racist Dragon, into the very cold and very scary cave)|P(and it was so cold and so scary in there, that Albi began to cry)|Bar[P(Dragon Tears!)]|P(Which, as we all know...)|Bar[P(Turn into Jelly Beans!)]]
END-OF-SAMPLES

# roast/S26-documentation/03-abbreviated.t
law 'abbreviated blocks, alone and among the others', samples(Q:to/END-OF-SAMPLES/), -> $text, $want { becomes($text, $want) };
=foo
>>>> foo[]
=foo some text
>>>> foo[P(some text)]
=foo some text
and some more
>>>> foo[P(some text and some more)]
=begin pod

=got Inside
got

=bidden Inside
bidden

Outside blocks
=end pod
>>>> pod[got[P(Inside got)]|bidden[P(Inside bidden)]|P(Outside blocks)]
=begin pod
    =begin one
    one, delimited block
    =end one
    =two two,
    paragraph block
    =for three
    three, still a parablock

    =begin four
    four, another delimited one
    =end four
    =head1 And just for the sake of having a working =head1 :)
=end pod
>>>> pod[one[P(one, delimited block)]|two[P(two, paragraph block)]|three[P(three, still a parablock)]|four[P(four, another delimited one)]|head1[P(And just for the sake of having a working =head1 :))]]
=begin foo
and so,  all  of  the  villages chased
Albi,   The   Racist  Dragon, into the
very   cold   and  very  scary    cave

and it was so cold and so scary in
there,  that  Albi  began  to  cry

    =bold Dragon Tears!

Which, as we all know...

    =bold Turn
          into
          Jelly
          Beans!
=end foo
>>>> foo[P(and so, all of the villages chased Albi, The Racist Dragon, into the very cold and very scary cave)|P(and it was so cold and so scary in there, that Albi began to cry)|bold[P(Dragon Tears!)]|P(Which, as we all know...)|bold[P(Turn into Jelly Beans!)]]
=table_not
    Constants 1
    Variables 10
    Subroutines 33
    Everything else 57
>>>> table_not[P(Constants 1 Variables 10 Subroutines 33 Everything else 57)]
=head3
Heading level 3
>>>> head3[P(Heading level 3)]
END-OF-SAMPLES

# roast/S26-documentation/04-code.t
law 'indented paragraphs are code blocks, between and after other blocks', samples(Q:to/END-OF-SAMPLES/), -> $text, $want { becomes($text, $want) };
=begin pod
This ordinary paragraph introduces a code block:

    $this = 1 * code('block');
    $which.is_specified(:by<indenting>);

    $which.spans(:newlines);

=end pod
>>>> pod[P(This ordinary paragraph introduces a code block:)|C($this = 1 * code('block');⏎$which.is_specified(:by<indenting>);⏎⏎$which.spans(:newlines);)]
=begin pod
This is an ordinary paragraph

    While this is not
    This is a code block

    =head1 Mumble mumble

    Unsurprisingly, this is also a code block
        (with fancy indentation too)

But this is just a text. Again

=end pod
>>>> pod[P(This is an ordinary paragraph)|C(While this is not⏎This is a code block)|head1[P(Mumble mumble)]|C(Unsurprisingly, this is also a code block⏎    (with fancy indentation too))|P(But this is just a text. Again)]
=begin pod

Tests for the feed operators

    ==> and <==

=end pod
>>>> pod[P(Tests for the feed operators)|C(==> and <==)]
=begin pod
Fun comes

    This is code
  Ha, what now?

 one more block of code
 just to make sure it works
  or better: maybe it'll break!
=end pod
>>>> pod[P(Fun comes)|C(This is code)|C(Ha, what now?)|C(one more block of code⏎just to make sure it works⏎ or better: maybe it'll break!)]
=begin pod

=head1 A heading

This is Pod too. Specifically, this is a simple C<para> block

    $this = pod('also');  # Specifically, a code block

=end pod
>>>> pod[head1[P(A heading)]|P(This is Pod too. Specifically, this is a simple |C<para>| block)|C($this = pod('also');  # Specifically, a code block)]
=begin pod
    this is code

    =for Podcast
        this is not
=end pod
>>>> pod[C(this is code)|Podcast[P(this is not)]]
    =begin item
        and this is!
    =end item
>>>> item1[C(and this is!)]
END-OF-SAMPLES

# roast/S26-documentation/04-code.t
law 'also after a =for block at the same indentation', samples(Q:to/END-OF-SAMPLES/), -> $text, $want { becomes($text, $want) };
=begin pod
    this is code

    =for Podcast
        this is not

    this is also code
=end pod
>>>> pod[C(this is code)|Podcast[P(this is not)]|C(this is also code)]
END-OF-SAMPLES

# roast/S26-documentation/04-code.t
law 'text further in than the block it is in is no code where the block has a name of its own', samples(Q:to/END-OF-SAMPLES/), -> $text, $want { becomes($text, $want) };
    =begin Itemization
        this is not
    =end Itemization
>>>> Itemization[P(this is not)]
    =begin Quitem
        and this is not
    =end Quitem
>>>> Quitem[P(and this is not)]
END-OF-SAMPLES

# roast/S26-documentation/05-comment.t
law 'comments keep their text in one string', samples(Q:to/END-OF-SAMPLES/), -> $text, $want { becomes($text, $want) };
=begin pod
=for comment
foo foo
bla bla    bla

This isn't a comment
=end pod
>>>> pod[#(foo foo⏎bla bla    bla⏎)|P(This isn't a comment)]
=comment
This file is deliberately specified in Raku Pod format
>>>> #(This file is deliberately specified in Raku Pod format⏎)
=begin comment
foo foo
=begin invalid pod
=as many invalid pod as we want
===yay!
=end comment
>>>> #(foo foo⏎=begin invalid pod⏎=as many invalid pod as we want⏎===yay!⏎)
END-OF-SAMPLES

# roast/S26-documentation/06-lists.t
law 'items with their levels, between paragraphs and with paragraphs in them', samples(Q:to/END-OF-SAMPLES/), -> $text, $want { becomes($text, $want) };
=begin pod
The seven suspects are:

=item  Happy
=item  Dopey
=item  Sleepy
=item  Bashful
=item  Sneezy
=item  Grumpy
=item  Keyser Soze
=end pod
>>>> pod[P(The seven suspects are:)|item1[P(Happy)]|item1[P(Dopey)]|item1[P(Sleepy)]|item1[P(Bashful)]|item1[P(Sneezy)]|item1[P(Grumpy)]|item1[P(Keyser Soze)]]
=begin pod
=item1  Animal
=item2     Vertebrate
=item2     Invertebrate

=item1  Phase
=item2     Solid
=item2     Liquid
=item2     Gas
=item2     Chocolate
=end pod
>>>> pod[item1[P(Animal)]|item2[P(Vertebrate)]|item2[P(Invertebrate)]|item1[P(Phase)]|item2[P(Solid)]|item2[P(Liquid)]|item2[P(Gas)]|item2[P(Chocolate)]]
=begin pod
=comment CORRECT...
=begin item1
The choices are:
=end item1
=item2 Liberty
=item2 Death
=item2 Beer
=end pod
>>>> pod[#(CORRECT...⏎)|item1[P(The choices are:)]|item2[P(Liberty)]|item2[P(Death)]|item2[P(Beer)]]
=begin pod
Let's consider two common proverbs:

=begin item
I<The rain in Spain falls mainly on the plain.>

This is a common myth and an unconscionable slur on the Spanish
people, the majority of whom are extremely attractive.
=end item

=begin item
I<The early bird gets the worm.>

In deciding whether to become an early riser, it is worth
considering whether you would actually enjoy annelids
for breakfast.
=end item

As you can see, folk wisdom is often of dubious value.
=end pod
>>>> pod[P(Let's consider two common proverbs:)|item1[P(I<The rain in Spain falls mainly on the plain.>)|P(This is a common myth and an unconscionable slur on the Spanish people, the majority of whom are extremely attractive.)]|item1[P(I<The early bird gets the worm.>)|P(In deciding whether to become an early riser, it is worth considering whether you would actually enjoy annelids for breakfast.)]|P(As you can see, folk wisdom is often of dubious value.)]
END-OF-SAMPLES

# roast/S26-documentation/07-tables.t
law 'tables with every kind of separator, with headers and without', samples(Q:to/END-OF-SAMPLES/), -> $text, $want { becomes($text, $want) };
=begin table
        The Shoveller   Eddie Stevens     King Arthur's singing shovel
        Blue Raja       Geoffrey Smith    Master of cutlery
        Mr Furious      Roy Orson         Ticking time bomb of fury
        The Bowler      Carol Pinnsler    Haunted bowling ball
=end table
>>>> T[The Shoveller ¦ Eddie Stevens ¦ King Arthur's singing shovel ¦¦ Blue Raja ¦ Geoffrey Smith ¦ Master of cutlery ¦¦ Mr Furious ¦ Roy Orson ¦ Ticking time bomb of fury ¦¦ The Bowler ¦ Carol Pinnsler ¦ Haunted bowling ball]
=table
    Constants           1
    Variables           10
    Subroutines         33
    Everything else     57
>>>> T[Constants ¦ 1 ¦¦ Variables ¦ 10 ¦¦ Subroutines ¦ 33 ¦¦ Everything else ¦ 57]
=for table
    mouse    | mice
    horse    | horses
    elephant | elephants
>>>> T[mouse ¦ mice ¦¦ horse ¦ horses ¦¦ elephant ¦ elephants]
=table
    Animal | Legs |    Eats
    =======================
    Zebra  +   4  + Cookies
    Human  +   2  +   Pizza
    Shark  +   0  +    Fish
>>>> T[Animal ¦ Legs ¦ Eats === Zebra ¦ 4 ¦ Cookies ¦¦ Human ¦ 2 ¦ Pizza ¦¦ Shark ¦ 0 ¦ Fish]
=table
        Superhero     | Secret          |
                      | Identity        | Superpower
        ==============|=================|================================
        The Shoveller | Eddie Stevens   | King Arthur's singing shovel
>>>> T[Superhero ¦ Secret Identity ¦ Superpower === The Shoveller ¦ Eddie Stevens ¦ King Arthur's singing shovel]
=begin table

                        Secret
        Superhero       Identity          Superpower
        =============   ===============   ===================
        The Shoveller   Eddie Stevens     King Arthur's
                                          singing shovel

        Blue Raja       Geoffrey Smith    Master of cutlery

        Mr Furious      Roy Orson         Ticking time bomb
                                          of fury

        The Bowler      Carol Pinnsler    Haunted bowling ball

=end table
>>>> T[Superhero ¦ Secret Identity ¦ Superpower === The Shoveller ¦ Eddie Stevens ¦ King Arthur's singing shovel ¦¦ Blue Raja ¦ Geoffrey Smith ¦ Master of cutlery ¦¦ Mr Furious ¦ Roy Orson ¦ Ticking time bomb of fury ¦¦ The Bowler ¦ Carol Pinnsler ¦ Haunted bowling ball]
=table
    X | O |
   ---+---+---
      | X | O
   ---+---+---
      |   | X
>>>> T[X ¦ O ¦  ¦¦  ¦ X ¦ O ¦¦  ¦  ¦ X]
=begin table :caption<foo> :bar(0)
=            :baz(2.3)

foo
bar

=end table
>>>> T[foo ¦¦ bar]{:bar(Int 0) :baz(Rat 2.3) :caption('foo')}
END-OF-SAMPLES

# roast/S26-documentation/07a-tables.t
law 'tables with uneven rows, empty cells, borders, comments and escaped separators', samples(Q:to/END-OF-SAMPLES/), -> $text, $want { becomes($text, $want) };
=table
+-----+----+---+
|   a | b  | c |
+-----+----+---+
| foo | 52 | Y |
| bar | 17 | N |
|  dz | 9  | Y |
+-----+----+---+
>>>> T[a ¦ b ¦ c === foo ¦ 52 ¦ Y ¦¦ bar ¦ 17 ¦ N ¦¦ dz ¦ 9 ¦ Y]
=begin table
-r0c0  r0c1
=end table
>>>> T[-r0c0 ¦ r0c1]
=begin table
-Col 1 | -Col 2 | _Col 3 | =Col 4
=======+========+========+=======
r0Col 1  | -r0Col 2 | _r0Col 3 | =r0Col 4
-------|--------|--------|-------
r1Col 1  | -r1Col 2 | _r1Col 3 | =r1Col 4
r1       |  r1Col 2 | _r1Col 3 | =r1Col 4
-------|--------|--------|-------
r2Col  1 | r2Col 2  |  r2Col 3 |  r2Col 4
=end table
>>>> T[-Col 1 ¦ -Col 2 ¦ _Col 3 ¦ =Col 4 === r0Col 1 ¦ -r0Col 2 ¦ _r0Col 3 ¦ =r0Col 4 ¦¦ r1Col 1 r1 ¦ -r1Col 2 r1Col 2 ¦ _r1Col 3 _r1Col 3 ¦ =r1Col 4 =r1Col 4 ¦¦ r2Col 1 ¦ r2Col 2 ¦ r2Col 3 ¦ r2Col 4]
=begin table
a | b | c
l | m | n
x | y
=end table
>>>> T[a ¦ b ¦ c ¦¦ l ¦ m ¦ n ¦¦ x ¦ y ¦ ]
=table
    X   O
   ===========
        X   O
   ===========
            X
>>>> T[X ¦ O ¦  ¦¦  ¦ X ¦ O ¦¦  ¦  ¦ X]
=begin table
a | b | c
l | m | n
x | y      Z<a comment> Z<another comment>
=end table
>>>> T[a ¦ b ¦ c ¦¦ l ¦ m ¦ n ¦¦ x ¦ y ¦ ]
=begin table
a
=end table
>>>> T[a]
=begin table
b
-
a
=end table
>>>> T[b === a]
=begin table

    Operator  |  Meaning
    ==========+=========
     \+       |  set union
     \|       |  set union
     &        |  set intersection
     -        |  set difference (first minus second)
     ^        |  symmetric set intersection / XOR

=end table
>>>> T[Operator ¦ Meaning === + ¦ set union ¦¦ | ¦ set union ¦¦ & ¦ set intersection ¦¦ - ¦ set difference (first minus second) ¦¦ ^ ¦ symmetric set intersection / XOR]
=begin table

    Operator  |  Meaning
    ==========+=========
    \+       |  set union
    \|       |  set union
    &       |  set intersection
    -       |  set difference (first minus second)
    ^       |  symmetric set intersection / XOR

=end table
>>>> T[Operator ¦ Meaning === + ¦ set union ¦¦ | ¦ set union ¦¦ & ¦ set intersection ¦¦ - ¦ set difference (first minus second) ¦¦ ^ ¦ symmetric set intersection / XOR]
=begin table

    Type    | Comments
    ========+================================================
    Complex |
    Num     |
    FatRat  |
    MidRat  | Special infectiousness. See prose that follows.
    Rat     |
    Int     |

=end table
>>>> T[Type ¦ Comments === Complex ¦  ¦¦ Num ¦  ¦¦ FatRat ¦  ¦¦ MidRat ¦ Special infectiousness. See prose that follows. ¦¦ Rat ¦  ¦¦ Int ¦ ]
=begin table

    Type    | Comments
    ========+================================================
    Num     +
    MidRat  | Special infectiousness. See prose that follows.
    Rat     |
    Int     +

=end table
>>>> T[Type ¦ Comments === Num ¦  ¦¦ MidRat ¦ Special infectiousness. See prose that follows. ¦¦ Rat ¦  ¦¦ Int ¦ ]
END-OF-SAMPLES

# roast/S26-documentation/07a-tables.t
law 'a + alone in a cell that is not escaped divides the row, and gives every row one more cell', samples(Q:to/END-OF-SAMPLES/), -> $text, $want { becomes($text, $want) };
=begin table

    Operator  |  Meaning
    ==========+=========
     +        |  set union
     &        |  set intersection
     -        |  set difference (first minus second)
     ^        |  symmetric set intersection / XOR

=end table
>>>> T[Operator ¦ Meaning ¦  ===  ¦  ¦ set union ¦¦ & ¦ set intersection ¦  ¦¦ - ¦ set difference (first minus second) ¦  ¦¦ ^ ¦ symmetric set intersection / XOR ¦ ]
END-OF-SAMPLES

# roast/S26-documentation/07a-tables.t
law 'so does a | alone in a cell', samples(Q:to/END-OF-SAMPLES/), -> $text, $want { becomes($text, $want) };
=begin table

    Operator  |  Meaning
    ==========+=========
     |        |  set union
     &        |  set intersection
     -        |  set difference (first minus second)
     ^        |  symmetric set intersection / XOR

=end table
>>>> T[Operator ¦ Meaning ¦  ===  ¦  ¦ set union ¦¦ & ¦ set intersection ¦  ¦¦ - ¦ set difference (first minus second) ¦  ¦¦ ^ ¦ symmetric set intersection / XOR ¦ ]
END-OF-SAMPLES

# roast/S26-documentation/08-formattingcodes.t
law 'formatting codes, alone, in text, in links and in one another', samples(Q:to/END-OF-SAMPLES/), -> $text, $want { becomes($text, $want) };
=pod
B<I am a formatting code>
>>>> pod[P(B<I am a formatting code>)]
=pod
The basic C<ln> command is: C<ln> B<R<source_file> R<target_file>>
>>>> pod[P(The basic |C<ln>| command is: |C<ln>| |B<R<source_file>| |R<target_file>>)]
=pod
L<C<b>|a>
L<C<b>|a>
>>>> pod[P(L<C<b>;a>| |L<C<b>;a>)]
=begin pod

=head1 A heading

This is Pod too. Specifically, this is a simple C<para> block

    $this = pod('also');  # Specifically, a code block

=end pod
>>>> pod[head1[P(A heading)]|P(This is Pod too. Specifically, this is a simple |C<para>| block)|C($this = pod('also');  # Specifically, a code block)]
=pod V<C<boo> B<bar> asd>
>>>> pod[P(C<boo> B<bar> asd)]
=pod E<65>
>>>> pod[P(E<A;65>)]
=pod E<0x41>
>>>> pod[P(E<A;0x41>)]
=pod E<LATIN CAPITAL LETTER A>
>>>> pod[P(E<A;LATIN CAPITAL LETTER A>)]
=pod E<amp>
>>>> pod[P(E<&;amp>)]
=pod E<Assign>
>>>> pod[P(E<≔;Assign>)]
=pod E<sup2>
>>>> pod[P(E<²;sup2>)]
END-OF-SAMPLES

# roast/S26-documentation/08-formattingcodes.t
law 'the space around the text of C<> is kept', samples(Q:to/END-OF-SAMPLES/), -> $text, $want { becomes($text, $want) };
=pod C< infix:<+> >
>>>> pod[P(C< infix:<+> >)]
=pod C<< infix:<+> >>
>>>> pod[P(C< infix:<+> >)]
END-OF-SAMPLES

# roast/S26-documentation/09-configuration.t
law 'the options of blocks, with the types of their values', samples(Q:to/END-OF-SAMPLES/), -> $text, $want { becomes($text, $want) };
=begin pod
    =config head2  :like<head1> :formatted<I>
=end pod
>>>> pod[config head2{:formatted('I') :like('head1')}]
=begin pod
=for DESCRIPTION :title<presentation template>
=                :author<John Brown> :pubdate(2011)
=end pod
>>>> pod[DESCRIPTION[]{:author('John', 'Brown') :pubdate(Int 2011) :title('presentation', 'template')}]
=begin pod
=for table :caption<Table of contents>
    foo bar
=end pod
>>>> pod[T[foo bar]{:caption('Table', 'of', 'contents')}]
=begin table :k1<str> :k2('str') :k3("str") :k4["str"] :k5(Q[str])
foo
=end table
>>>> T[foo]{:k1('str') :k2('str') :k3('str') :k4('str') :k5('str')}
=begin table :k1<1> :k2(2) :k3[2] :k4[+2000000000] :k5[-2000000000] :k6[+99999999999999999] :k7[-99999999999999999]
foo
=end table
>>>> T[foo]{:k1(IntStr 1) :k2(Int 2) :k3(Int 2) :k4(Int 2000000000) :k5(Int -2000000000) :k6(Int 99999999999999999) :k7(Int -99999999999999999)}
=begin table :k1(2.3) :k2[-2.3] :k3[+1e4] :k4(3.1e+04) :k5[-3.1E-04]
foo
=end table
>>>> T[foo]{:k1(Rat 2.3) :k2(Rat -2.3) :k3(Num 10000) :k4(Num 31000) :k5(Num -0.00031)}
=begin table :k1 :!k2 :k3(True) :k4[True] :k5(False) :k6[False]
foo
=end table
>>>> T[foo]{:k1(True) :k2(False) :k3(True) :k4(True) :k5(False) :k6(False)}
=begin table :k1(1, 'b c', 2.3, True, False) :k2[1, 'b c', 2.3, True, False]
foo
=end table
>>>> T[foo]{:k1(Int 1, 'b c', Rat 2.3, True, False) :k2(Int 1, 'b c', Rat 2.3, True, False)}
=begin table :k6[+999999999999999999999999999999] :k7[-999999999999999999999999999999]
foo
=end table
>>>> T[foo]{:k6(Int 999999999999999999999999999999) :k7(Int -999999999999999999999999999999)}
=for info :034foo
:034foo
>>>> info[P(:034foo)]{:foo(Int 34)}
=for info :0foo
:0foo
>>>> info[P(:0foo)]{:foo(Int 0)}
=for info :1foo
:0foo
>>>> info[P(:0foo)]{:foo(Int 1)}
END-OF-SAMPLES

# roast/S26-documentation/09-configuration.t
law 'words in angles that look like numbers are numbers as well', samples(Q:to/END-OF-SAMPLES/), -> $text, $want { becomes($text, $want) };
=begin pod
    =for pod :number(42) :zebras :!sheep :feist<1 2 3 4>
=end pod
>>>> pod[pod[]{:feist(IntStr 1, IntStr 2, IntStr 3, IntStr 4) :number(Int 42) :sheep(False) :zebras(True)}]
END-OF-SAMPLES

# roast/S26-documentation/14-defn.t
law 'definitions: the term, the options and the paragraphs', samples(Q:to/END-OF-SAMPLES/), -> $text, $want { becomes($text, $want) };
=begin defn :numbered
B<term 1>
B<def 1>
=end defn
>>>> defn <B<term 1>>[P(B<def 1>)]{:numbered(True)}
=defn term 2
def 2 line1
def 2 line2
>>>> defn <term 2>[P(def 2 line1 def 2 line2)]
=defn # term 3
def 3 line1
def 3 line2
>>>> defn <term 3>[P(def 3 line1 def 3 line2)]{:numbered(True)}
=for defn
term 4
def 4 line1
def 4 line2
>>>> defn <term 4>[P(def 4 line1 def 4 line2)]
=for defn :numbered(0)
term 5
def 5 line1
def 5 line2
>>>> defn <term 5>[P(def 5 line1 def 5 line2)]{:numbered(Int 0)}
=begin defn :numbered
term 6
def 6 line 1

def 6 line 2 after blank line
=end defn
>>>> defn <term 6>[P(def 6 line 1)|P(def 6 line 2 after blank line)]{:numbered(True)}
END-OF-SAMPLES

# roast/S26-documentation/15-numbered-alias.t
law '# as the first word of an abbreviated block is the option :numbered, and not text', samples(Q:to/END-OF-SAMPLES/), -> $text, $want { becomes($text, $want) };
=para # foo
info
>>>> para[P(foo info)]{:numbered(True)}
=defn # foo
info
>>>> defn <foo>[P(info)]{:numbered(True)}
=line # foo
info
>>>> line[P(foo info)]{:numbered(True)}
=head # foo
info
>>>> head1[P(foo info)]{:numbered(True)}
=table # foo
info
>>>> T[foo ¦¦ info]{:numbered(True)}
=Foo # foo
info
>>>> Foo[P(foo info)]{:numbered(True)}
END-OF-SAMPLES

# roast/S26-documentation/15-numbered-alias.t
law 'so it is in code, input and output', samples(Q:to/END-OF-SAMPLES/), -> $text, $want { becomes($text, $want) };
=code # foo
info
>>>> C(foo⏎info⏎){:numbered(True)}
=input # foo
info
>>>> I(foo⏎info⏎){:numbered(True)}
=output # foo
info
>>>> O(foo⏎info⏎){:numbered(True)}
END-OF-SAMPLES

law 'a block at the end of the text needs no line end', ("=begin pod\nSome documentation\n=end pod", "=pod Some documentation", "=for pod\nSome documentation"), -> $t { same-str((EVAL "\$=pod\n\n$t").map(&tree).join(' '), 'pod[P(Some documentation)]') };
law 'a blank after the last separator of a row makes no other cell', ('', ' ', '   '), -> $end { my $t = "=table\n    X | O |$end\n   ---+---+---\n      | X | O\n   ---+---+---\n      |   | X\n"; becomes($t, 'T[X ¦ O ¦  ¦¦  ¦ X ¦ O ¦¦  ¦  ¦ X]') };

# roast/S26-documentation/12-non-breaking-space.t
my @breaking = 0x0009, 0x0020, 0x1680, 0x180E, 0x2000, 0x2001, 0x2002, 0x2003, 0x2004, 0x2005, 0x2006, 0x2007, 0x2008, 0x2009, 0x200A, 0x205F, 0x3000;
law 'a run of all the breaking spaces is one space in a cell, a non-breaking one stays what it is, also between two others', (0x00A0, 0x202F, 0x2060, 0xFEFF), -> $c { my $n = $c.chr; my $s = @breaking.chrs;
    my $r = pod-of("=begin table\nRaku{$n}Language{$s}is the best! | Raku $n Language{$s}is the best!\n=end table\n")[0].contents[0]; ('first' => alike($r[0].ords.List, "Raku{$n}Language is the best!".ords.List), 'second' => alike($r[1].ords.List, "Raku $n Language is the best!".ords.List)) };

# roast/S26-documentation/08-formattingcodes.t and 09-configuration.t
law 'a code stands between the angles that balance around it', ('foo', 'a b', 'x'), -> $w { my $b = pod-of("=pod B< < B<$w> > >\n")[0].contents[0].contents[0]; my @at = $b.contents.grep(Pod::FormattingCode, :k); ('outer' => same-str($b.type, 'B'), 'second part' => alike(@at.List, (1,)), 'inner' => same-str($b.contents[1].contents[0], $w), 'before it' => same-str($b.contents[0].trim, '<')) };
law 'and what is after it stays, with its angle', ('foo', 'a b', 'x'), -> $w { same-str(pod-of("=pod B< < B<$w> > >\n")[0].contents[0].contents[0].contents.skip(2).join.trim, '>') };
law 'an allowed formatting code in an indented code block is the second of its parts', (<B C I> X ('importance', 'two words')).List, -> ($c, $w) { my $b = pod-of("=begin pod\n    =begin code :allow<$c>\n    These words have some $c\<$w>.\n    =end code\n=end pod\n")[0].contents[0]; ('Code' => $b ~~ Pod::Block::Code, 'parts' => equal($b.contents.grep(Pod::FormattingCode, :k).head, 1), 'code' => same-str(tree($b.contents[1]), "$c\<$w>")) };
law 'a code block with a line like =begin code in it is a code block', ('    foo foo', 'foo', ''), -> $t { my $p = pod-of("=begin code\n$t\n    =begin code\n    =end code\n=end code\n"); $p[0] ~~ Pod::Block::Code };
law 'a code block without text has its options', (<B C I> X ('', "\n")).List, -> ($c, $blank) { my $b = pod-of("=begin pod\n    =begin code :allow<$c>\n$blank    =end code\n=end pod\n")[0].contents[0]; ('Code' => $b ~~ Pod::Block::Code, 'allow' => alike($b.config<allow>, $c), 'no text' => same-str(lines-of($b).trim.subst('⏎', '', :g), '')) };

law 'a non-breaking space typed in a string is there', (0x00A0, 0x202F, 0x2060, 0xFEFF), -> $c { alike((EVAL "'Raku{$c.chr}Language'").ords.List, (|'Raku'.ords, $c, |'Language'.ords)) };

# roast/S26-documentation/wacky.t
law 'the line after a =for or an abbreviated block belongs to it and is not code', (<pod comment table code> X ('for ', '')).List, -> ($block, $for) { my $ok = 1; EVAL "=$for$block\n\$ok = 0"; equal($ok, 1) };

done-laws;
