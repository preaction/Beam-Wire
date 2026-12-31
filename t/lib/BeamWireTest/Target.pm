package BeamWireTest::Target;
sub new { my ( $class, %args ) = @_; return bless { %args }, $class }
sub when { return $_[0]{when} }
1;
