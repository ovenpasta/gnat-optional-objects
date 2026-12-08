--  Fuzzer finding (seeds 15, 16, 18 of the first sweep, reduced by hand).
--  gigi crash on an extended return whose initial value is a qualified
--  conditional expression of an optional type. Also with -gnatp.
--  PRE-EXISTING upstream bug: stock GNAT 16.1 (pristine gnat1) crashes the
--  same way for a record with a controlled component, see
--  crash_trans_7240_pristine_also.adb (gcc -B.../pristine/ -c ...). The
--  optional wrapper is controlled, so optionals inherit it.
--
--  Command:  gcc -c -gnatX0 crash_trans_7240_ext_return_qualified_if.adb
--  Actual:   GNAT BUG DETECTED ... in gnat_to_gnu, at ada/gcc-interface/trans.cc:7240
--  Expected: compiles. Without the qualification, or with a simple return,
--            it compiles.

procedure Crash_Trans_7240_Ext_Return_Qualified_If is
   type Leaf is record
      K : Integer := 0;
   end record;
   subtype OLeaf is null or Leaf;
   GL : OLeaf;
   function F return OLeaf is
   begin
      return R : OLeaf := OLeaf'(if GL /= null then GL else null) do
         null;
      end return;
   end F;
begin
   GL := F;
end Crash_Trans_7240_Ext_Return_Qualified_If;
