# Laws behind roast/S02-types/WHICH.t, over the whole lists of types that it names.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

my @normal = <
    Any array Allomorph Array Attribute Backtrace Backtrace::Frame Bag BagHash Blob Block Bool Buf CallFrame Capture Code CompUnit CompUnit::RepositoryRegistry CompUnit::Repository::FileSystem CompUnit::Repository::Installation
    CompUnit::Repository::NQP CompUnit::Repository::Perl5 Compiler Complex ComplexStr Cool Date DateTime Deprecation Distribution Distro Duration Exception Failure FatRat Grammar Hash Hashray HyperConfiguration HyperSeq
    HyperWhatever IO::ArgFiles IO::CatHandle IO::Handle IO::Notification IO::Path IO::Path::Cygwin IO::Path::QNX IO::Path::Unix IO::Path::Win32 IO::Pipe IO::Socket::INET IO::Spec IO::Spec::Cygwin IO::Spec::QNX IO::Spec::Unix
    IO::Spec::Win32 IO::Special Instant Int IntAttrRef IntLexRef IntPosRef IntStr IterationBuffer Junction Kernel Label List Lock Macro Map Match Metamodel::Primitives Method Mix MixHash Mu Num NumAttrRef NumLexRef NumPosRef NumStr
    ObjAt Operator OperatorProperties Pair ParallelSequence Parameter Perl Pod::Block Pod::Block::Code Pod::Block::Comment Pod::Block::Declarator Pod::Block::Named Pod::Block::Para Pod::Block::Table Pod::Config Pod::Defn
    Pod::FormattingCode Pod::Heading Pod::Item Pod::Raw PseudoStash Raku Range Rat RatStr Regex Routine Scalar ScalarVAR Seq Set SetHash Signature SignedBlob Slang Slip Stash Str StrAttrRef StrDistance StrLexRef StrPosRef Sub
    Submethod UInt UIntAttrRef UIntLexRef UIntPosRef Unicode UnsignedBlob VM Variable Version Whatever WhateverCode byte int int16 int32 int64 int8 num num32 num64 str uint uint16 uint32 uint64 uint8 utf16 utf32 utf8 >;
my @exception = <
    X::AdHoc X::Adverb X::Anon::Augment X::Anon::Multi X::Assignment::RO X::Assignment::RO::Comp X::Attribute::NoPackage X::Attribute::Package X::Attribute::Regex X::Attribute::Required X::Attribute::Undeclared
    X::Augment::NoSuchType X::Backslash::NonVariableDollar X::Backslash::UnrecognizedSequence X::Bind X::Bind::NativeType X::Bind::Slice X::Bind::ZenSlice X::Buf::AsStr X::Buf::Pack X::Buf::Pack::NonASCII X::Caller::NotDynamic
    X::Cannot::Empty X::Cannot::Lazy X::Cannot::New X::Comp::AdHoc X::Comp::BeginTime X::Comp::Group X::Comp::NYI X::Comp::Trait::NotOnNative X::Comp::Trait::Scope X::Comp::Trait::Unknown X::Composition::NotComposable
    X::Constructor::Positional X::ControlFlow X::ControlFlow::Return X::DateTime::InvalidDeltaUnit X::DateTime::TimezoneClash X::Declaration::OurScopeInRole X::Declaration::Scope X::Declaration::Scope::Multi X::Does::TypeObject
    X::Dynamic::NotFound X::Dynamic::Package X::Dynamic::Postdeclaration X::Eval::NoSuchLang X::Export::NameClash X::EXPORTHOW::Conflict X::EXPORTHOW::InvalidDirective X::EXPORTHOW::NothingToSupersede X::Hash::Store::OddNumber
    X::HyperOp::Infinite X::HyperOp::NonDWIM X::HyperWhatever::Multiple X::IllegalOnFixedDimensionArray X::IO::Chdir X::IO::Chmod X::IO::Copy X::IO::Cwd X::IO::Dir X::IO::Directory X::IO::DoesNotExist X::IO::Link X::IO::Mkdir
    X::IO::NotAFile X::IO::Rename X::IO::Rmdir X::IO::Symlink X::IO::Unlink X::Immutable X::Import::MissingSymbols X::Import::NoSuchTag X::Import::OnlystarProto X::Import::Positional X::Import::Redeclaration
    X::Inheritance::NotComposed X::Inheritance::SelfInherit X::Inheritance::UnknownParent X::Inheritance::Unsupported X::InvalidType X::InvalidTypeSmiley X::Item X::Localizer::NoContainer X::Match::Bool X::Method::InvalidQualifier
    X::Method::NotFound X::Method::Private::Permission X::Method::Private::Unqualified X::Mixin::NotComposable X::Multi::Ambiguous X::Multi::NoMatch X::NQP::NotFound X::NYI X::NYI::Available X::NYI::BigInt X::NoDispatcher
    X::NoSuchSymbol X::NotEnoughDimensions X::NotParametric X::Numeric::DivideByZero X::Numeric::Real X::Obsolete X::OutOfRange X::Package::Stubbed X::Package::UseLib X::Pairup::OddNumber X::Parameter::AfterDefault
    X::Parameter::BadType X::Parameter::Default X::Parameter::Default::TypeCheck X::Parameter::InvalidType X::Parameter::MultipleTypeConstraints X::Parameter::Placeholder X::Parameter::RW X::Parameter::Twigil
    X::Parameter::WrongOrder X::Phaser::Multiple X::Phaser::PrePost X::PhaserExceptions X::Placeholder::Attribute X::Placeholder::Block X::Placeholder::Mainline X::Placeholder::NonPlaceholder X::PoisonedAlias
    X::Pragma::CannotPrecomp X::Pragma::CannotWhat X::Pragma::MustOneOf X::Pragma::NoArgs X::Pragma::OnlyOne X::Pragma::UnknownArg X::PseudoPackage::InDeclaration X::Range::InvalidArg X::Redeclaration X::Redeclaration::Outer
    X::Role::Initialization X::Role::Parametric::NoSuchCandidate X::Routine::Unwrap X::Seq::Consumed X::Seq::NotIndexable X::Sequence::Deduction X::Set::Coerce X::Signature::NameClash X::Signature::Placeholder X::Str::Match::x
    X::Str::Numeric X::Str::Trans::IllegalKey X::Str::Trans::InvalidArg X::StubCode X::Subscript::Negative X::Syntax::AddCategorical::TooFewParts X::Syntax::AddCategorical::TooManyParts X::Syntax::Adverb
    X::Syntax::Argument::MOPMacro X::Syntax::Augment::Illegal X::Syntax::Augment::WithoutMonkeyTyping X::Syntax::BlockGobbled X::Syntax::CannotMeta X::Syntax::Comment::Embedded X::Syntax::ConditionalOperator::PrecedenceTooLoose
    X::Syntax::ConditionalOperator::SecondPartGobbled X::Syntax::ConditionalOperator::SecondPartInvalid X::Syntax::Confused X::Syntax::DuplicatedPrefix X::Syntax::Extension::Category X::Syntax::Extension::Null
    X::Syntax::Extension::SpecialForm X::Syntax::Extension::TooComplex X::Syntax::InfixInTermPosition X::Syntax::KeywordAsFunction X::Syntax::Malformed X::Syntax::Malformed::Elsif X::Syntax::Missing X::Syntax::Name::Null
    X::Syntax::NegatedPair X::Syntax::NoSelf X::Syntax::NonAssociative X::Syntax::Number::IllegalDecimal X::Syntax::Number::RadixOutOfRange X::Syntax::P5 X::Syntax::Perl5Var X::Syntax::Pod::BeginWithoutEnd
    X::Syntax::Pod::BeginWithoutIdentifier X::Syntax::Regex::Adverb X::Syntax::Regex::MalformedRange X::Syntax::Regex::NullRegex X::Syntax::Regex::SolitaryBacktrackControl X::Syntax::Regex::SolitaryQuantifier
    X::Syntax::Regex::SpacesInBareRange X::Syntax::Regex::UnrecognizedMetachar X::Syntax::Regex::UnrecognizedModifier X::Syntax::Regex::Unspace X::Syntax::Regex::Unterminated X::Syntax::Reserved X::Syntax::Self::WithoutObject
    X::Syntax::Signature::InvocantMarker X::Syntax::Term::MissingInitializer X::Syntax::UnlessElse X::Syntax::Variable::BadType X::Syntax::Variable::ConflictingTypes X::Syntax::Variable::IndirectDeclaration
    X::Syntax::Variable::Initializer X::Syntax::Variable::Match X::Syntax::Variable::MissingInitializer X::Syntax::Variable::Numeric X::Syntax::Variable::Twigil X::Syntax::VirtualCall X::Temporal::InvalidFormat X::TooLateForREPR
    X::Trait::NotOnNative X::Trait::Scope X::Trait::Unknown X::TypeCheck X::TypeCheck::Argument X::TypeCheck::Assignment X::TypeCheck::Binding X::TypeCheck::Return X::Undeclared X::Undeclared::Symbols X::UnitScope::Invalid
    X::UnitScope::TooLate X::Value::Dynamic X::Worry X::Worry::P5 X::Worry::P5::BackReference X::Worry::P5::LeadingZero X::Worry::P5::Reference >;
my @concurrent = <
    Cancellation Channel CurrentThreadScheduler IO::Socket::Async Promise Semaphore Supplier Tap Thread ThreadPoolScheduler X::Channel::ReceiveOnClosed X::Channel::SendOnClosed X::Lock::ConditionVariable::New
    X::Promise::CauseOnlyValidOnBroken X::Promise::Combinator X::Promise::Vowed X::Supply::Migrate::Needs >;
my @moar = <
    NFC NFD NFKC NFKD Uni Proc::Async X::Proc::Async::AlreadyStarted X::Proc::Async::CharsOrBytes X::Proc::Async::MustBeStarted X::Proc::Async::OpenForWriting X::Proc::Async::TapBeforeSpawn >;
my @names = (|@normal, |@exception, |@concurrent, |@moar).List;
# How often each WHICH occurs among the types and Nil.
my %times; %times{Nil.WHICH.Str}++; for @names -> $n { try %times{::($n).WHICH.Str}++ };

law 'a type has a WHICH of its own, an ObjAt, and is shown by its name', @names, -> $name { my Mu $T := ::($name); my $short = $name.split('::')[* - 1]; ('its own' => equal(%times{$T.WHICH.Str}, 1), 'ObjAt' => same($T.WHICH.isa(ObjAt), True), 'again' => same($T.WHICH eqv $T.WHICH, True), 'raku' => same-str($T.raku, $name), 'gist' => same-str($T.gist, "($short)")) };
law 'Nil: its WHICH, raku and gist', [1], -> $ { equal(%times{Nil.WHICH.Str}, 1) && same(Nil.WHICH.isa(ObjAt), True) && same-str(Nil.raku, 'Nil') && same-str(Nil.gist, 'Nil') };
law 'an instance has another WHICH than any type, an ObjAt', ('Blob.new(<1 2 3>)', 'Blob.new(1, 2)', 'Buf.new(1, 2, 3)', '"abc"', '42', '[1]', 'now'), -> $code { my $x = EVAL $code; same(%times{$x.WHICH.Str}:exists, False) && same($x.WHICH.isa(ObjAt), True) };
my @objects = ("rt", 128944, <128944>, rx/^/, NaN, ∞, τ+i, .5, class {}, 'a'|42, sub {}, -> {}, method {}, *, *+5, start {}, supply {});
law 'the raku of a WHICH reads back as that WHICH, and differs from object to object', (^17).List, -> $i { my Mu $x := @objects.AT-POS($i); my $w = $x.WHICH; my $r = $w.raku; my $n = 0; for ^17 -> $j { my Mu $y := @objects.AT-POS($j); $n++ if $y.WHICH.raku eq $r }; same($w.isa(ObjAt), True) && alike(EVAL($r), $w) && equal($n, 1) };
law 'a role mixed into a type object of code leaves it a WHICH', <Method Submethod Sub Block Code Whatever Routine>, -> $name { my $T := ::($name); same(($T but True).WHICH.isa(ObjAt), True) };
law 'a clone of a bag has a WHICH', ('Bag.new', '<a b a>.Bag', 'BagHash.new'), -> $code { my $b = EVAL $code; same($b.clone.WHICH.defined, True) && same($b.clone.WHICH.isa(ObjAt), True) };
done-laws;
